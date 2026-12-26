import 'dart:convert';

import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

List<int> hex(String value) {
  final bytes = <int>[];
  for (var i = 0; i < value.length; i += 2) {
    bytes.add(int.parse(value.substring(i, i + 2), radix: 16));
  }
  return bytes;
}

String toHex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('PBKDF2-HMAC-SHA256', () {
    test('matches published test vectors', () {
      final password = utf8.encode('password');
      final salt = utf8.encode('salt');
      expect(
        toHex(pbkdf2HmacSha256(
          password: password,
          salt: salt,
          iterations: 1,
          keyLength: 32,
        )),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        toHex(pbkdf2HmacSha256(
          password: password,
          salt: salt,
          iterations: 2,
          keyLength: 32,
        )),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
      expect(
        toHex(pbkdf2HmacSha256(
          password: password,
          salt: salt,
          iterations: 4096,
          keyLength: 32,
        )),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
    });

    test('rejects non-positive parameters', () {
      expect(
        () => pbkdf2HmacSha256(
          password: const [1],
          salt: const [2],
          iterations: 0,
          keyLength: 32,
        ),
        throwsArgumentError,
      );
      expect(
        () => pbkdf2HmacSha256(
          password: const [1],
          salt: const [2],
          iterations: 1,
          keyLength: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('PasswordHasher', () {
    test('hashes and verifies without storing plaintext', () {
      const hasher = PasswordHasher(iterations: 1000);
      final result = hasher.hash('correct-horse-battery');
      expect(result.hash, isNot(contains('correct-horse-battery')));
      expect(result.salt, isNot(equals(result.hash)));
      expect(
        hasher.verify(
          'correct-horse-battery',
          salt: result.salt,
          hash: result.hash,
        ),
        isTrue,
      );
      expect(
        hasher.verify('wrong-password', salt: result.salt, hash: result.hash),
        isFalse,
      );
      expect(
        hasher.verify('correct-horse-battery', salt: '***', hash: result.hash),
        isFalse,
      );
    });
  });

  group('JwtService', () {
    test('issues and verifies a signed token', () {
      final jwt =
          JwtService(secret: 'unit-secret', ttl: const Duration(hours: 1));
      final issuedAt = DateTime.utc(2026, 1, 2, 3, 4, 5);
      final token = jwt.issue(
        userId: 'u-1',
        email: 'a@example.com',
        version: 3,
        now: issuedAt,
      );
      final payload =
          jwt.verify(token, now: issuedAt.add(const Duration(minutes: 5)));
      expect(payload.userId, 'u-1');
      expect(payload.email, 'a@example.com');
      expect(payload.version, 3);
      expect(payload.issuedAt, issuedAt);
      expect(payload.expiresAt, issuedAt.add(const Duration(hours: 1)));
    });

    test('rejects expired tokens', () {
      final jwt =
          JwtService(secret: 'unit-secret', ttl: const Duration(seconds: 10));
      final now = DateTime.utc(2026, 1, 2);
      final token = jwt.issue(
        userId: 'u-1',
        email: 'a@example.com',
        version: 0,
        now: now,
      );
      expect(
        () => jwt.verify(token, now: now.add(const Duration(seconds: 10))),
        throwsA(isA<ApiException>()
            .having((error) => error.statusCode, 'status', 401)
            .having((error) => error.message, 'message', 'Token has expired.')),
      );
    });

    test('rejects tampered or malformed tokens and wrong issuer', () {
      final jwt = JwtService(secret: 'unit-secret');
      final now = DateTime.utc(2026, 1, 2);
      final token = jwt.issue(
        userId: 'u-1',
        email: 'a@example.com',
        version: 0,
        now: now,
      );
      final last = token.substring(token.length - 1);
      final tampered =
          '${token.substring(0, token.length - 1)}${last == 'A' ? 'B' : 'A'}';
      expect(
          () => jwt.verify(tampered, now: now), throwsA(isA<ApiException>()));
      expect(() => jwt.verify('not-a-token', now: now),
          throwsA(isA<ApiException>()));
      expect(
        () => JwtService(secret: 'other-secret').verify(token, now: now),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => JwtService(secret: 'unit-secret', issuer: 'someone-else')
            .verify(token, now: now),
        throwsA(isA<ApiException>()),
      );
      final parts = token.split('.');
      final badPayload = '${parts[0]}.${parts[1]}.';
      expect(
          () => jwt.verify(badPayload, now: now), throwsA(isA<ApiException>()));
    });
  });

  test('constantTimeEquals handles equal and different lengths', () {
    expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
    expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
    expect(constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
  });

  group('AppConfig.fromEnv', () {
    test('uses documented defaults', () {
      final config = AppConfig.fromEnv(const {});
      expect(config.databasePath, 'data/samatvak.db');
      expect(config.jwtSecret, 'dev-only-samatvak-secret-change-me');
      expect(config.port, 8080);
      expect(config.tokenTtl, const Duration(days: 30));
      expect(config.pbkdf2Iterations, 120000);
    });

    test('parses overrides and falls back for invalid values', () {
      final config = AppConfig.fromEnv(const {
        'DATABASE_PATH': '  /tmp/app.db  ',
        'JWT_SECRET': ' secret ',
        'PORT': '9090',
        'TOKEN_TTL_DAYS': '7',
        'PBKDF2_ITERATIONS': '5000',
      });
      expect(config.databasePath, '/tmp/app.db');
      expect(config.jwtSecret, 'secret');
      expect(config.port, 9090);
      expect(config.tokenTtl, const Duration(days: 7));
      expect(config.pbkdf2Iterations, 5000);

      final fallback = AppConfig.fromEnv(const {
        'PORT': '70000',
        'TOKEN_TTL_DAYS': '0',
        'PBKDF2_ITERATIONS': '10',
      });
      expect(fallback.port, 8080);
      expect(fallback.tokenTtl, const Duration(days: 30));
      expect(fallback.pbkdf2Iterations, 120000);
      expect(AppConfig.fromEnv(const {'PORT': 'nope'}).port, 8080);
      expect(AppConfig.fromEnv(const {'PORT': '0'}).port, 8080);
    });
  });

  group('validation', () {
    test('parses real dates only', () {
      expect(formatDateOnly(parseDateOnly('2026-02-28', 'date')), '2026-02-28');
      expect(() => parseDateOnly('2026-02-30', 'date'),
          throwsA(isA<ApiException>()));
      expect(() => parseDateOnly('2026-2-3', 'date'),
          throwsA(isA<ApiException>()));
      expect(() => parseDateOnly(123, 'date'), throwsA(isA<ApiException>()));
    });

    test('validates numbers, enums, email and passwords', () {
      expect(requireInt({'n': 2.0}, 'n'), 2);
      expect(() => requireInt({'n': 2.5}, 'n'), throwsA(isA<ApiException>()));
      expect(() => requireDouble({'n': double.nan}, 'n'),
          throwsA(isA<ApiException>()));
      expect(validateEmail('  USER@Example.COM '), 'user@example.com');
      expect(() => validateEmail('bad'), throwsA(isA<ApiException>()));
      expect(() => validatePassword('short'), throwsA(isA<ApiException>()));
      expect(normalizeSkinType('oily'), 'Oily');
      expect(() => normalizeSkinType('normal'), throwsA(isA<ApiException>()));
      expect(validateLogKind(' NEW_PRODUCT '), 'new_product');
      expect(() => validateLogKind('diet'), throwsA(isA<ApiException>()));
      expect(validateBreakoutWeek('Before_Period', fallback: 'none'),
          'before_period');
      expect(validateBreakoutWeek(null, fallback: 'none'), 'none');
      expect(validateCycleSource(null), 'user');
      expect(
          () => validateCycleSource('seedling'), throwsA(isA<ApiException>()));
    });
  });
}
