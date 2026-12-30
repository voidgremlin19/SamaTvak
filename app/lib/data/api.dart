import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const String _apiBaseUrlOverride = String.fromEnvironment('RITU_API_URL');
const String kDefaultApiBaseUrl = 'http://localhost:8080';

/// Uses `RITU_API_URL` when provided, otherwise the Android emulator host
/// alias on Android and localhost on other platforms.
String defaultApiBaseUrl() {
  if (_apiBaseUrlOverride.isNotEmpty) return _apiBaseUrlOverride;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return kDefaultApiBaseUrl;
}

class RituApiException implements Exception {
  const RituApiException(this.statusCode, this.code, this.message);

  final int statusCode;
  final String code;
  final String message;

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkError => code == 'network_error';

  @override
  String toString() => message;
}

abstract class RituBackend {
  void setToken(String? token);

  Future<AuthSessionData> register({
    required String email,
    required String password,
    String? name,
  });
  Future<AuthSessionData> login({
    required String email,
    required String password,
  });
  Future<void> logout();
  Future<UserProfile> fetchProfile();
  Future<UserProfile> updateProfile(Map<String, Object?> fields);
  Future<Map<String, dynamic>> exportData();
  Future<void> deleteAccount();
  Future<AuthSessionData> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<TodayData> fetchToday();
  Future<CurveData> fetchCurve();
  Future<PeriodsData> fetchPeriods();
  Future<CalendarData> fetchCalendar(int year, int month);
  Future<AddPeriodResult> addPeriod(String startedOn);
  Future<void> deletePeriod(String id);

  Future<List<Product>> fetchProducts();
  Future<Product> addProduct({
    required String name,
    required String productClass,
    required String actives,
    required bool isActive,
    String? startedOn,
  });
  Future<Product> updateProduct(String id, Map<String, Object?> fields);
  Future<void> deleteProduct(String id);

  Future<ScanRecord> submitScan(ScanMetricsPayload payload);
  Future<LogSaveResult> saveLog({
    required String kind,
    String? note,
    String? loggedOn,
  });
  Future<List<DailyLog>> fetchLogs({int limit = 10});
}

abstract class SessionStore {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> clearToken();
}

class PrefsSessionStore implements SessionStore {
  static const _tokenKey = 'ritu_auth_token';

  @override
  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  @override
  Future<void> writeToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  @override
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}

class MemorySessionStore implements SessionStore {
  MemorySessionStore([this._token]);

  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearToken() async {
    _token = null;
  }
}

class HttpRituBackend implements RituBackend {
  HttpRituBackend({
    String? baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : baseUri = Uri.parse(
         (baseUrl ?? defaultApiBaseUrl()).replaceFirst(RegExp(r'/+$'), ''),
       ),
       _client = client ?? http.Client();

  final Uri baseUri;
  final http.Client _client;
  final Duration timeout;
  String? _token;

  @override
  void setToken(String? token) {
    _token = token;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) async {
    final uri = baseUri.replace(
      path: '${baseUri.path}$path',
      queryParameters: query == null || query.isEmpty ? null : query,
    );
    final headers = <String, String>{'accept': 'application/json'};
    if (body != null) headers['content-type'] = 'application/json';
    if (auth && _token != null && _token!.isNotEmpty) {
      headers['authorization'] = 'Bearer $_token';
    }

    http.Response response;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: encoded)
              .timeout(timeout);
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: encoded)
              .timeout(timeout);
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(timeout);
        default:
          throw UnsupportedError('Unsupported method $method');
      }
    } on TimeoutException {
      throw const RituApiException(
        0,
        'network_error',
        'The server took too long to respond.',
      );
    } on http.ClientException {
      throw RituApiException(
        0,
        'network_error',
        'Could not reach Ritu at $baseUri. Is the backend running?',
      );
    }

    Map<String, dynamic> json = const {};
    final text = utf8.decode(response.bodyBytes);
    if (text.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map) {
          json = decoded.map((key, value) => MapEntry(key.toString(), value));
        }
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const RituApiException(
            0,
            'invalid_response',
            'The server returned an unexpected response.',
          );
        }
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final rawError = json['error'];
      final error = rawError is Map
          ? rawError.map((key, value) => MapEntry(key.toString(), value))
          : const <String, dynamic>{};
      throw RituApiException(
        response.statusCode,
        error['code'] is String ? error['code'] as String : 'request_failed',
        error['message'] is String
            ? error['message'] as String
            : 'Request failed (${response.statusCode}).',
      );
    }
    return json;
  }

  List<Map<String, dynamic>> _objects(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (item) => item.map((key, value) => MapEntry(key.toString(), value)),
        )
        .toList();
  }

  @override
  Future<AuthSessionData> register({
    required String email,
    required String password,
    String? name,
  }) async {
    final body = <String, dynamic>{'email': email.trim(), 'password': password};
    if (name != null && name.trim().isNotEmpty) body['name'] = name.trim();
    final json = await _request(
      'POST',
      '/v1/auth/register',
      body: body,
      auth: false,
    );
    return AuthSessionData.fromJson(json);
  }

  @override
  Future<AuthSessionData> login({
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/v1/auth/login',
      body: {'email': email.trim(), 'password': password},
      auth: false,
    );
    return AuthSessionData.fromJson(json);
  }

  @override
  Future<void> logout() async {
    await _request('POST', '/v1/auth/logout');
  }

  @override
  Future<UserProfile> fetchProfile() async {
    final json = await _request('GET', '/v1/profile');
    return UserProfile.fromJson(json);
  }

  @override
  Future<UserProfile> updateProfile(Map<String, Object?> fields) async {
    final json = await _request('PATCH', '/v1/profile', body: fields);
    return UserProfile.fromJson(json);
  }

  @override
  Future<Map<String, dynamic>> exportData() async {
    return _request('GET', '/v1/profile/export');
  }

  @override
  Future<void> deleteAccount() async {
    await _request('DELETE', '/v1/profile');
  }

  @override
  Future<AuthSessionData> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final json = await _request(
      'POST',
      '/v1/profile/password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
    return AuthSessionData.fromJson(json);
  }

  @override
  Future<TodayData> fetchToday() async {
    final json = await _request('GET', '/v1/today');
    return TodayData.fromJson(json);
  }

  @override
  Future<CurveData> fetchCurve() async {
    final json = await _request('GET', '/v1/curve');
    return CurveData.fromJson(json);
  }

  @override
  Future<PeriodsData> fetchPeriods() async {
    final json = await _request('GET', '/v1/periods');
    return PeriodsData.fromJson(json);
  }

  @override
  Future<CalendarData> fetchCalendar(int year, int month) async {
    final json = await _request(
      'GET',
      '/v1/calendar',
      query: {'year': '$year', 'month': '$month'},
    );
    return CalendarData.fromJson(json);
  }

  @override
  Future<AddPeriodResult> addPeriod(String startedOn) async {
    final json = await _request(
      'POST',
      '/v1/periods',
      body: {'startedOn': startedOn},
    );
    return AddPeriodResult.fromJson(json);
  }

  @override
  Future<void> deletePeriod(String id) async {
    await _request('DELETE', '/v1/periods/$id');
  }

  @override
  Future<List<Product>> fetchProducts() async {
    final json = await _request('GET', '/v1/products');
    return _objects(json['products']).map(Product.fromJson).toList();
  }

  @override
  Future<Product> addProduct({
    required String name,
    required String productClass,
    required String actives,
    required bool isActive,
    String? startedOn,
  }) async {
    final json = await _request(
      'POST',
      '/v1/products',
      body: {
        'name': name,
        'productClass': productClass,
        'actives': actives,
        'isActive': isActive,
        'startedOn': ?startedOn,
      },
    );
    return Product.fromJson(json);
  }

  @override
  Future<Product> updateProduct(String id, Map<String, Object?> fields) async {
    final json = await _request('PATCH', '/v1/products/$id', body: fields);
    return Product.fromJson(json);
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _request('DELETE', '/v1/products/$id');
  }

  @override
  Future<ScanRecord> submitScan(ScanMetricsPayload payload) async {
    final json = await _request('POST', '/v1/scans', body: payload.toJson());
    return ScanRecord.fromJson(json);
  }

  @override
  Future<LogSaveResult> saveLog({
    required String kind,
    String? note,
    String? loggedOn,
  }) async {
    final json = await _request(
      'POST',
      '/v1/logs',
      body: {
        'kind': kind,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        'loggedOn': ?loggedOn,
      },
    );
    return LogSaveResult.fromJson(json);
  }

  @override
  Future<List<DailyLog>> fetchLogs({int limit = 10}) async {
    final json = await _request('GET', '/v1/logs', query: {'limit': '$limit'});
    return _objects(json['logs']).map(DailyLog.fromJson).toList();
  }
}
