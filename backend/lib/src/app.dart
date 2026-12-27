import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'auth_service.dart';
import 'config.dart';
import 'cycle_service.dart';
import 'database.dart';
import 'errors.dart';
import 'log_service.dart';
import 'models.dart';
import 'phrase_service.dart';
import 'product_service.dart';
import 'scan_service.dart';
import 'security.dart';
import 'store.dart';
import 'today_service.dart';
import 'validation.dart';

const kMaxRequestBodyBytes = 64 * 1024;

class BackendApp {
  BackendApp._(this.config, this.db);

  final AppConfig config;
  final AppDatabase db;

  late final Store store;
  late final AuthService authService;
  late final ProductService productService;
  late final CycleService cycleService;
  late final ScanService scanService;
  late final LogService logService;
  late final PhraseService phraseService;
  late final TodayService todayService;
  late final Handler _handler;

  Handler get handler => _handler;

  static BackendApp _create(AppConfig config, AppDatabase db) {
    final app = BackendApp._(config, db);
    app.store = Store(db);
    app.authService = AuthService(
      store: app.store,
      config: config,
      passwordHasher: PasswordHasher(iterations: config.pbkdf2Iterations),
      jwt: JwtService(secret: config.jwtSecret, ttl: config.tokenTtl),
    );
    app.productService = ProductService(app.store);
    app.cycleService = CycleService(app.store);
    app.scanService = ScanService(app.store, app.cycleService);
    app.logService = LogService(app.store);
    app.phraseService = PhraseService();
    app.todayService = TodayService(
      store: app.store,
      cycleService: app.cycleService,
      phraseService: app.phraseService,
    );
    app._handler = app._buildHandler();
    return app;
  }

  factory BackendApp.open({AppConfig? config}) {
    final cfg = config ?? AppConfig.fromEnv(Platform.environment);
    return _create(cfg, AppDatabase.open(path: cfg.databasePath));
  }

  factory BackendApp.inMemory({AppConfig? config}) {
    final cfg = config ??
        const AppConfig(
          databasePath: ':memory:',
          jwtSecret: 'in-memory-test-secret',
          pbkdf2Iterations: 1000,
        );
    return _create(cfg, AppDatabase.openInMemory());
  }

  void close() => db.close();

  Handler _buildHandler() {
    final router = Router();
    Future<Response> phraseHandler(Request request) async {
      _requireUser(request);
      final body = await _readJson(request);
      return _jsonResponse(phraseService.generate(body));
    }

    router.get('/health', (Request request) {
      return _jsonResponse({
        'ok': true,
        'service': 'samatvak-backend',
        'schemaVersion': kSchemaVersion,
      });
    });

    router.post('/v1/auth/register', (Request request) async {
      final body = await _readJson(request);
      return _jsonResponse(authService.register(body).toJson(),
          statusCode: 201);
    });
    router.post('/v1/auth/login', (Request request) async {
      final body = await _readJson(request);
      return _jsonResponse(authService.login(body).toJson());
    });
    router.post('/v1/auth/logout', (Request request) {
      final user = _requireUser(request);
      authService.logout(user);
      return _emptyResponse(204);
    });
    router.get('/v1/auth/me', (Request request) {
      return _jsonResponse(_requireUser(request).toJson());
    });

    router.get('/v1/profile', (Request request) {
      return _jsonResponse(_requireUser(request).toJson());
    });
    router.patch('/v1/profile', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      return _jsonResponse(authService.updateProfile(user, body).toJson());
    });
    router.post('/v1/profile/password', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      return _jsonResponse(authService.changePassword(user, body).toJson());
    });
    router.get('/v1/profile/export', (Request request) {
      final user = _requireUser(request);
      return _jsonResponse(authService.exportData(user));
    });
    router.delete('/v1/profile', (Request request) {
      final user = _requireUser(request);
      authService.deleteAccount(user);
      return _emptyResponse(204);
    });

    router.get('/v1/cycle', (Request request) {
      final user = _requireUser(request);
      final date = _queryDate(request, 'date');
      return _jsonResponse(cycleService.snapshot(user, onDate: date));
    });
    router.get('/v1/periods', (Request request) {
      final user = _requireUser(request);
      return _jsonResponse(cycleService.periods(user));
    });
    router.post('/v1/periods', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      final result = cycleService.addPeriodStart(user, body);
      return _jsonResponse(
        {'created': result.created, 'period': result.period.toJson()},
        statusCode: result.created ? 201 : 200,
      );
    });
    router.delete('/v1/periods/<id>', (Request request) {
      final user = _requireUser(request);
      cycleService.deletePeriodStart(user, request.params['id']!);
      return _emptyResponse(204);
    });
    router.get('/v1/calendar', (Request request) {
      final user = _requireUser(request);
      final now = DateTime.now();
      final year = _queryInt(request, 'year') ?? now.year;
      final month = _queryInt(request, 'month') ?? now.month;
      return _jsonResponse(cycleService.calendarMonth(user, year, month));
    });

    router.get('/v1/products', (Request request) {
      final user = _requireUser(request);
      final products = productService.listProducts(user.id);
      return _jsonResponse({
        'products': products.map((product) => product.toJson()).toList(),
        'count': products.length,
      });
    });
    router.post('/v1/products', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      final product = productService.createProduct(user.id, body);
      return _jsonResponse(product.toJson(), statusCode: 201);
    });
    router.get('/v1/products/<id>', (Request request) {
      final user = _requireUser(request);
      return _jsonResponse(
        productService.getProduct(user.id, request.params['id']!).toJson(),
      );
    });
    router.patch('/v1/products/<id>', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      return _jsonResponse(
        productService
            .updateProduct(user.id, request.params['id']!, body)
            .toJson(),
      );
    });
    router.delete('/v1/products/<id>', (Request request) {
      final user = _requireUser(request);
      productService.deleteProduct(user.id, request.params['id']!);
      return _emptyResponse(204);
    });

    router.post('/v1/scans', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      return _jsonResponse(scanService.createScan(user, body).toJson(),
          statusCode: 201);
    });
    router.get('/v1/scans', (Request request) {
      final user = _requireUser(request);
      final from = _queryDate(request, 'from');
      final to = _queryDate(request, 'to');
      final accepted = _queryBool(request, 'accepted');
      final limit = _parseLimit(request, defaultValue: 100, max: 500);
      final offset = _queryInt(request, 'offset') ?? 0;
      if (offset < 0) {
        throw ApiException.badRequest('offset must be >= 0.',
            code: 'validation_error');
      }
      final scans = store.listScans(
        user.id,
        from: from,
        to: to,
        accepted: accepted,
        limit: limit,
        offset: offset,
      );
      return _jsonResponse({
        'scans': scans.map((scan) => scan.toJson()).toList(),
        'count': scans.length,
      });
    });
    router.get('/v1/scans/<id>', (Request request) {
      final user = _requireUser(request);
      final scan = store.findScan(user.id, request.params['id']!);
      if (scan == null) throw ApiException.notFound('Scan not found.');
      return _jsonResponse(scan.toJson());
    });
    router.delete('/v1/scans/<id>', (Request request) {
      final user = _requireUser(request);
      final deleted = store.deleteScan(user.id, request.params['id']!);
      if (!deleted) throw ApiException.notFound('Scan not found.');
      return _emptyResponse(204);
    });

    router.get('/v1/logs', (Request request) {
      final user = _requireUser(request);
      final from = _queryDate(request, 'from');
      final to = _queryDate(request, 'to');
      final limit = _parseLimit(request, defaultValue: 100, max: 500);
      final logs =
          logService.listLogs(user.id, from: from, to: to, limit: limit);
      return _jsonResponse({
        'logs': logs.map((log) => log.toJson()).toList(),
        'count': logs.length,
      });
    });
    router.post('/v1/logs', (Request request) async {
      final user = _requireUser(request);
      final body = await _readJson(request);
      final result = logService.upsertLog(user, body);
      return _jsonResponse(
        {'created': result.created, 'log': result.log.toJson()},
        statusCode: result.created ? 201 : 200,
      );
    });
    router.get('/v1/logs/<date>', (Request request) {
      final user = _requireUser(request);
      final date = parseDateOnly(request.params['date'], 'date');
      final log = store.findLogForDate(user.id, date);
      if (log == null) throw ApiException.notFound('Log not found.');
      return _jsonResponse(log.toJson());
    });
    router.delete('/v1/logs/<date>', (Request request) {
      final user = _requireUser(request);
      final date = parseDateOnly(request.params['date'], 'date');
      logService.deleteLogOn(user, date);
      return _emptyResponse(204);
    });

    router.get('/v1/today', (Request request) {
      final user = _requireUser(request);
      final date = _queryDate(request, 'date');
      return _jsonResponse(todayService.today(user, onDate: date));
    });
    router.get('/v1/curve', (Request request) {
      final user = _requireUser(request);
      final date = _queryDate(request, 'date');
      return _jsonResponse(todayService.curve(user, onDate: date));
    });
    router.get('/v1/calls', (Request request) {
      final user = _requireUser(request);
      final from = _queryDate(request, 'from');
      final to = _queryDate(request, 'to');
      final limit = _parseLimit(request, defaultValue: 500, max: 1000);
      final calls = store.listCalls(user.id, from: from, to: to, limit: limit);
      return _jsonResponse({
        'calls': calls.map((call) => call.toJson()).toList(),
        'count': calls.length,
      });
    });

    router.post('/v1/phrase', phraseHandler);
    router.post('/phrase', phraseHandler);

    router.all('/<anything|.*>', (Request request) {
      throw ApiException.notFound('Route not found.');
    });

    return const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addMiddleware(_errorMiddleware())
        .addHandler(router.call);
  }

  Middleware _corsMiddleware() {
    return (Handler inner) {
      return (Request request) async {
        if (request.method == 'OPTIONS') {
          return Response(204, headers: _corsHeaders());
        }
        final response = await inner(request);
        return response.change(headers: _corsHeaders());
      };
    };
  }

  Map<String, String> _corsHeaders() => const {
        'access-control-allow-origin': '*',
        'access-control-allow-methods': 'GET, POST, PATCH, DELETE, OPTIONS',
        'access-control-allow-headers': 'Authorization, Content-Type',
        'access-control-max-age': '86400',
      };

  Middleware _errorMiddleware() {
    return (Handler inner) {
      return (Request request) async {
        try {
          return await inner(request);
        } on ApiException catch (error) {
          return _jsonResponse(error.toJson(), statusCode: error.statusCode);
        } catch (error, stackTrace) {
          stderr.writeln('Unhandled request error: $error\n$stackTrace');
          return _jsonResponse(
            const {
              'error': {
                'code': 'internal_error',
                'message': 'Something went wrong.',
              },
            },
            statusCode: 500,
          );
        }
      };
    };
  }

  Response _jsonResponse(Object? data, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: jsonEncode(data),
      headers: {
        'content-type': 'application/json; charset=utf-8',
        'cache-control': 'no-store',
      },
    );
  }

  Response _emptyResponse(int statusCode) {
    return Response(statusCode, headers: const {'cache-control': 'no-store'});
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final declaredLength = request.contentLength;
    if (declaredLength != null && declaredLength > kMaxRequestBodyBytes) {
      throw _payloadTooLarge();
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in request.read()) {
      if (bytes.length + chunk.length > kMaxRequestBodyBytes) {
        throw _payloadTooLarge();
      }
      bytes.add(chunk);
    }
    final String text;
    try {
      text = utf8.decode(bytes.takeBytes());
    } on FormatException {
      throw ApiException.badRequest(
        'Request body must be valid UTF-8.',
        code: 'invalid_json',
      );
    }
    if (text.trim().isEmpty) {
      throw ApiException.badRequest(
        'Request body must be a JSON object.',
        code: 'validation_error',
      );
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      throw ApiException.badRequest(
        'Request body must be valid JSON.',
        code: 'invalid_json',
      );
    }
    if (decoded is! Map) {
      throw ApiException.badRequest(
        'Request body must be a JSON object.',
        code: 'validation_error',
      );
    }
    try {
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      throw ApiException.badRequest(
        'Request body must be an object with string keys.',
        code: 'validation_error',
      );
    }
  }

  ApiException _payloadTooLarge() => ApiException(
        413,
        'payload_too_large',
        'Request body must be at most $kMaxRequestBodyBytes bytes.',
      );

  User _requireUser(Request request) {
    final header = _header(request, 'authorization');
    if (header == null || header.trim().isEmpty) {
      throw ApiException.unauthorized();
    }
    final match = RegExp(r'^Bearer\s+(.+)$', caseSensitive: false)
        .firstMatch(header.trim());
    if (match == null) {
      throw ApiException.unauthorized('Use a Bearer token.');
    }
    final payload = authService.verifyToken(match.group(1)!);
    final user = store.findUserById(payload.userId);
    if (user == null || user.tokenVersion != payload.version) {
      throw ApiException.unauthorized('Token is no longer valid.');
    }
    return user;
  }

  String? _header(Request request, String name) {
    for (final entry in request.headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value;
    }
    return null;
  }

  String? _query(Request request, String name) {
    final value = request.url.queryParameters[name];
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  DateTime? _queryDate(Request request, String name) {
    final raw = _query(request, name);
    if (raw == null) return null;
    return parseDateOnly(raw, name);
  }

  int? _queryInt(Request request, String name) {
    final raw = _query(request, name);
    if (raw == null) return null;
    final parsed = int.tryParse(raw);
    if (parsed == null) {
      throw ApiException.badRequest('$name must be an integer.',
          code: 'validation_error');
    }
    return parsed;
  }

  bool? _queryBool(Request request, String name) {
    final raw = _query(request, name)?.toLowerCase();
    if (raw == null) return null;
    if (raw == 'true' || raw == '1') return true;
    if (raw == 'false' || raw == '0') return false;
    throw ApiException.badRequest(
      '$name must be true or false.',
      code: 'validation_error',
    );
  }

  int _parseLimit(Request request,
      {required int defaultValue, required int max}) {
    final limit = _queryInt(request, 'limit') ?? defaultValue;
    if (limit < 1 || limit > max) {
      throw ApiException.badRequest(
        'limit must be between 1 and $max.',
        code: 'validation_error',
      );
    }
    return limit;
  }
}
