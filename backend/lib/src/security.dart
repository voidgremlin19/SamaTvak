import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'errors.dart';

const _jwtHeader = '{"alg":"HS256","typ":"JWT"}';

Uint8List pbkdf2HmacSha256({
  required List<int> password,
  required List<int> salt,
  required int iterations,
  required int keyLength,
}) {
  if (iterations < 1) throw ArgumentError('iterations must be >= 1');
  if (keyLength < 1) throw ArgumentError('keyLength must be >= 1');
  final hmac = Hmac(sha256, password);
  final output = BytesBuilder();
  var blockIndex = 1;
  while (output.length < keyLength) {
    final blockSalt = <int>[
      ...salt,
      (blockIndex >> 24) & 0xff,
      (blockIndex >> 16) & 0xff,
      (blockIndex >> 8) & 0xff,
      blockIndex & 0xff,
    ];
    var u = hmac.convert(blockSalt).bytes;
    final t = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    output.add(t);
    blockIndex++;
  }
  return Uint8List.fromList(output.toBytes().sublist(0, keyLength));
}

bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

String generateOpaqueToken({int bytes = 16}) {
  final random = Random.secure();
  final data = List<int>.generate(bytes, (_) => random.nextInt(256));
  return base64Url.encode(data).replaceAll('=', '');
}

String generateId(String prefix) => '$prefix-${generateOpaqueToken(bytes: 12)}';

class PasswordHasher {
  const PasswordHasher({this.iterations = 120000});

  final int iterations;

  ({String salt, String hash}) hash(String password) {
    final salt = generateOpaqueToken(bytes: 16);
    final hash = _derive(password, base64Url.decode(_padBase64(salt)));
    return (salt: salt, hash: hash);
  }

  bool verify(String password, {required String salt, required String hash}) {
    try {
      final saltBytes = base64Url.decode(_padBase64(salt));
      final derived = _derive(password, saltBytes);
      return constantTimeEquals(base64Url.decode(_padBase64(hash)),
          base64Url.decode(_padBase64(derived)));
    } catch (_) {
      return false;
    }
  }

  String _derive(String password, List<int> salt) {
    final key = pbkdf2HmacSha256(
      password: utf8.encode(password),
      salt: salt,
      iterations: iterations,
      keyLength: 32,
    );
    return base64Url.encode(key).replaceAll('=', '');
  }

  String _padBase64(String value) {
    final remainder = value.length % 4;
    return remainder == 0 ? value : value + '=' * (4 - remainder);
  }
}

class JwtPayload {
  const JwtPayload({
    required this.userId,
    required this.email,
    required this.version,
    required this.issuedAt,
    required this.expiresAt,
  });

  final String userId;
  final String email;
  final int version;
  final DateTime issuedAt;
  final DateTime expiresAt;
}

class JwtService {
  JwtService({
    required this.secret,
    this.ttl = const Duration(days: 30),
    this.issuer = 'samatvak',
  });

  final String secret;
  final Duration ttl;
  final String issuer;

  String issue({
    required String userId,
    required String email,
    required int version,
    DateTime? now,
  }) {
    final issuedAt = (now ?? DateTime.now()).toUtc();
    final expiresAt = issuedAt.add(ttl);
    final header = _encodePart(_jwtHeader);
    final payload = _encodePart(jsonEncode({
      'sub': userId,
      'email': email,
      'ver': version,
      'iat': issuedAt.millisecondsSinceEpoch ~/ 1000,
      'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
      'iss': issuer,
    }));
    final signingInput = '$header.$payload';
    final signature = _sign(signingInput);
    return '$signingInput.$signature';
  }

  JwtPayload verify(String token, {DateTime? now}) {
    final parts = token.split('.');
    if (parts.length != 3) {
      throw ApiException.unauthorized('Invalid token.');
    }
    final headerPart = parts[0];
    final payloadPart = parts[1];
    final signaturePart = parts[2];
    final expectedSignature = _sign('$headerPart.$payloadPart');
    final actualBytes = _decodePart(signaturePart);
    final expectedBytes = _decodePart(expectedSignature);
    if (!constantTimeEquals(actualBytes, expectedBytes)) {
      throw ApiException.unauthorized('Invalid token signature.');
    }

    final Map<String, dynamic> header;
    final Map<String, dynamic> payload;
    try {
      header = jsonDecode(utf8.decode(_decodePart(headerPart)))
          as Map<String, dynamic>;
      payload = jsonDecode(utf8.decode(_decodePart(payloadPart)))
          as Map<String, dynamic>;
    } catch (_) {
      throw ApiException.unauthorized('Invalid token encoding.');
    }
    if (header['alg'] != 'HS256') {
      throw ApiException.unauthorized('Unsupported token algorithm.');
    }
    if (payload['iss'] != issuer) {
      throw ApiException.unauthorized('Invalid token issuer.');
    }
    final sub = payload['sub'];
    final email = payload['email'];
    final iat = payload['iat'];
    final exp = payload['exp'];
    final ver = payload['ver'];
    if (sub is! String ||
        sub.isEmpty ||
        email is! String ||
        iat is! num ||
        exp is! num ||
        ver is! num) {
      throw ApiException.unauthorized('Malformed token claims.');
    }
    final expiresAt =
        DateTime.fromMillisecondsSinceEpoch((exp * 1000).round(), isUtc: true);
    final current = (now ?? DateTime.now()).toUtc();
    if (!expiresAt.isAfter(current)) {
      throw ApiException.unauthorized('Token has expired.');
    }
    final issuedAt =
        DateTime.fromMillisecondsSinceEpoch((iat * 1000).round(), isUtc: true);
    return JwtPayload(
      userId: sub,
      email: email,
      version: ver.round(),
      issuedAt: issuedAt,
      expiresAt: expiresAt,
    );
  }

  String _sign(String input) {
    final digest =
        Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(input)).bytes;
    return base64Url.encode(digest).replaceAll('=', '');
  }

  String _encodePart(String value) =>
      base64Url.encode(utf8.encode(value)).replaceAll('=', '');

  Uint8List _decodePart(String value) {
    try {
      final padded =
          value.length % 4 == 0 ? value : value + '=' * (4 - value.length % 4);
      return base64Url.decode(padded);
    } catch (_) {
      throw ApiException.unauthorized('Invalid token encoding.');
    }
  }
}
