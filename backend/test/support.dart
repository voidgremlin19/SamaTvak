import 'dart:convert';

import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:shelf/shelf.dart';

class ApiResult {
  const ApiResult({
    required this.status,
    required this.headers,
    required this.text,
    required this.data,
  });

  final int status;
  final Map<String, String> headers;
  final String text;
  final Object? data;

  Map<String, dynamic> get json => Map<String, dynamic>.from(data as Map);

  String? header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) return entry.value;
    }
    return null;
  }

  Map<String, dynamic> get error =>
      Map<String, dynamic>.from(json['error'] as Map);
}

class ApiClient {
  ApiClient(this.app);

  final BackendApp app;
  static int _emailCounter = 0;

  static String uniqueEmail([String prefix = 'user']) {
    _emailCounter++;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_emailCounter@example.com';
  }

  Future<ApiResult> request(
    String method,
    String path, {
    Object? body,
    String? rawBody,
    String? token,
    Map<String, String>? headers,
  }) async {
    final requestHeaders = <String, String>{
      if (body != null || rawBody != null) 'content-type': 'application/json',
      ...?headers,
    };
    if (token != null) {
      requestHeaders['authorization'] = 'Bearer $token';
    }
    final request = Request(
      method,
      Uri.parse('http://localhost$path'),
      headers: requestHeaders,
      body: rawBody ?? (body == null ? null : jsonEncode(body)),
    );
    final response = await app.handler(request);
    final text = await response.readAsString();
    Object? data;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }
    return ApiResult(
      status: response.statusCode,
      headers: Map<String, String>.from(response.headers),
      text: text,
      data: data,
    );
  }

  Future<ApiResult> get(String path, {String? token}) =>
      request('GET', path, token: token);

  Future<ApiResult> post(String path,
          {Object? body, String? token, String? rawBody}) =>
      request('POST', path, body: body, rawBody: rawBody, token: token);

  Future<ApiResult> patch(String path, {Object? body, String? token}) =>
      request('PATCH', path, body: body, token: token);

  Future<ApiResult> delete(String path, {String? token}) =>
      request('DELETE', path, token: token);

  Future<ApiResult> register({
    String? email,
    String password = 'correct-horse-battery',
    Map<String, dynamic> extra = const {},
  }) {
    return post('/v1/auth/register', body: {
      'email': email ?? uniqueEmail(),
      'password': password,
      'name': 'Test User',
      ...extra,
    });
  }

  Future<({String token, Map<String, dynamic> user, String email})>
      registerUser({
    String? email,
    String password = 'correct-horse-battery',
    Map<String, dynamic> extra = const {},
  }) async {
    final actualEmail = email ?? uniqueEmail();
    final response =
        await register(email: actualEmail, password: password, extra: extra);
    if (response.status != 201) {
      throw StateError(
          'Registration failed: ${response.status} ${response.text}');
    }
    final json = response.json;
    return (
      token: json['token'] as String,
      user: Map<String, dynamic>.from(json['user'] as Map),
      email: actualEmail,
    );
  }

  Future<ApiResult> login(String email, String password) {
    return post('/v1/auth/login', body: {
      'email': email,
      'password': password,
    });
  }

  Future<ApiResult> createProduct(
    String token,
    Map<String, dynamic> body,
  ) =>
      post('/v1/products', token: token, body: body);

  Future<ApiResult> createScan(
    String token,
    Map<String, dynamic> body,
  ) =>
      post('/v1/scans', token: token, body: body);
}

Map<String, dynamic> colorStats({
  double meanL = 62,
  double meanA = 12,
  double meanB = 14,
  double scleraL = 70,
  double scleraA = 4,
  double scleraB = 8,
}) =>
    {
      'meanL': meanL,
      'meanA': meanA,
      'meanB': meanB,
      'scleraL': scleraL,
      'scleraA': scleraA,
      'scleraB': scleraB,
    };

Map<String, dynamic> qualityPayload({
  bool faceCentered = true,
  double poseDegrees = 1,
  bool lightingOk = true,
  double sharpness = 0.9,
  bool makeupWorn = false,
  double? colorCastDelta = 2,
  Map<String, dynamic>? stats,
}) =>
    {
      'faceCentered': faceCentered,
      'poseDegrees': poseDegrees,
      'lightingOk': lightingOk,
      'sharpness': sharpness,
      'makeupWorn': makeupWorn,
      'colorCastDelta': colorCastDelta,
      'colorStats': stats ?? colorStats(),
    };

Map<String, dynamic> scanBody({
  required String takenAt,
  String? takenOn,
  double redness = 10,
  double shine = 0.2,
  double? leftRedness,
  double? rightRedness,
  double? leftShine,
  double? rightShine,
  Map<String, dynamic>? quality,
  String? note,
}) =>
    {
      'takenAt': takenAt,
      if (takenOn != null) 'takenOn': takenOn,
      'zones': {
        'tZone': {
          'rednessAStarMean': redness,
          'shineFraction': shine,
        },
        'leftCheek': {
          'rednessAStarMean': leftRedness ?? redness,
          'shineFraction': leftShine ?? shine,
        },
        'rightCheek': {
          'rednessAStarMean': rightRedness ?? redness,
          'shineFraction': rightShine ?? shine,
        },
      },
      'quality': quality ?? qualityPayload(),
      if (note != null) 'note': note,
    };

String isoAt(DateTime date, {int hour = 8, int minute = 0, int second = 0}) {
  final utc = DateTime.utc(
    date.year,
    date.month,
    date.day,
    hour,
    minute,
    second,
  );
  return utc.toIso8601String();
}
