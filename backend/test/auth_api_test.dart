import 'dart:convert';
import 'dart:typed_data';

import 'package:shelf/shelf.dart' as shelf;
import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

import 'support.dart';

String dateString(DateTime value) => formatDateOnly(value);

void main() {
  late BackendApp app;
  late ApiClient api;
  final today = dateOnly(DateTime.now());

  setUp(() {
    app = BackendApp.inMemory();
    api = ApiClient(app);
  });

  tearDown(() {
    app.close();
  });

  int countRows(String table) {
    return app.db.raw.select('SELECT COUNT(*) AS c FROM $table;').first['c']
        as int;
  }

  group('protocol and auth lifecycle', () {
    test('health, CORS preflight, registration defaults and conflicts',
        () async {
      final health = await api.get('/health');
      expect(health.status, 200);
      expect(health.json['ok'], isTrue);
      expect(health.json['schemaVersion'], 2);
      expect(health.header('content-type'), contains('application/json'));
      expect(health.header('access-control-allow-origin'), '*');
      expect(health.header('cache-control'), 'no-store');

      final preflight = await api.request('OPTIONS', '/v1/products');
      expect(preflight.status, 204);
      expect(preflight.header('access-control-allow-origin'), '*');
      expect(
        preflight.header('access-control-allow-methods'),
        contains('PATCH'),
      );
      expect(
        preflight.header('access-control-allow-headers'),
        contains('Authorization'),
      );

      final email = ApiClient.uniqueEmail('MixedCase');
      final registered = await api.register(
        email: '  ${email.toUpperCase()}  ',
      );
      expect(registered.status, 201);
      final json = registered.json;
      expect(json['tokenType'], 'Bearer');
      expect(json['expiresIn'], 30 * 24 * 60 * 60);
      final token = json['token'] as String;
      expect(token.split('.'), hasLength(3));
      final user = Map<String, dynamic>.from(json['user'] as Map);
      expect(user['id'], startsWith('u-'));
      expect(user['email'], email.toLowerCase());
      expect(user['name'], 'Test User');
      expect(user['skinType'], 'Combination');
      expect(user['cycleLength'], 28);
      expect(user['periodLength'], 5);
      expect(user['breakoutWeek'], 'none');
      expect(user['anchorStats'], isNull);
      expect(user['hormonalContraception'], isFalse);
      expect(user['remindersEnabled'], isTrue);
      expect(user['enableFunMemes'], isTrue);
      expect(user.containsKey('passwordHash'), isFalse);
      expect(user.containsKey('passwordSalt'), isFalse);
      expect(user.containsKey('tokenVersion'), isFalse);
      expect(registered.text, isNot(contains('correct-horse-battery')));

      final duplicate = await api.register(email: ' ${email.toUpperCase()} ');
      expect(duplicate.status, 409);
      expect(duplicate.error['code'], 'email_taken');

      final login =
          await api.login(' ${email.toUpperCase()} ', 'correct-horse-battery');
      expect(login.status, 200);
      expect(
        (login.json['user'] as Map)['email'],
        email.toLowerCase(),
      );
      expect(login.json['token'], isA<String>());

      final wrongPassword = await api.login(email, 'wrong-password');
      expect(wrongPassword.status, 401);
      expect(wrongPassword.error['message'], 'Invalid email or password.');
      final unknown =
          await api.login('missing-$email', 'correct-horse-battery');
      expect(unknown.status, 401);
      expect(unknown.error['message'], 'Invalid email or password.');
    });

    test('register validates every input field', () async {
      final cases = <Map<String, dynamic>>[
        {'email': 'not-an-email'},
        {'email': ApiClient.uniqueEmail(), 'password': 'short'},
        {'name': '   '},
        {'skinType': 'normal'},
        {'cycleLength': 14},
        {'cycleLength': 61},
        {'periodLength': 0},
        {'periodLength': 16},
        {'breakoutWeek': 'sometimes'},
        {'hormonalContraception': 'yes'},
        {'products': 'not-a-list'},
        {
          'products': [
            {'name': 'X', 'productClass': 'unknown'}
          ]
        },
        {
          'periodStarts': [dateString(today.add(const Duration(days: 1)))]
        },
        {
          'periodStarts': [
            {'startedOn': '2026-01-01', 'source': 'guess'}
          ]
        },
        {'lastPeriodStart': '2026-02-30'},
      ];
      for (final extra in cases) {
        final response = await api.register(extra: extra);
        expect(response.status, 400, reason: '$extra -> ${response.text}');
        expect(response.error['code'], 'validation_error');
      }
      expect(countRows('users'), 0);

      final missingEmail = await api.register(email: '');
      expect(missingEmail.status, 400);
      final badPeriod = await api.post('/v1/auth/register', body: {
        'email': ApiClient.uniqueEmail(),
        'password': 'correct-horse-battery',
        'periodStarts': 'nope',
      });
      expect(badPeriod.status, 400);
    });

    test('registers seeded periods and products, sorted and deduplicated',
        () async {
      final p1 = today.subtract(const Duration(days: 60));
      final p2 = today.subtract(const Duration(days: 32));
      final p3 = today.subtract(const Duration(days: 2));
      final registered = await api.register(extra: {
        'periodStarts': [
          dateString(p3),
          {'startedOn': dateString(p1), 'source': 'user'},
          {'periodStart': dateString(p2), 'source': 'seed'},
          dateString(p2),
        ],
        'lastPeriodStart': dateString(p1),
        'products': [
          {
            'name': '  Tretinoin  ',
            'productClass': 'RETINOID',
            'actives': 'Tretinoin 0.05%',
            'isActive': true,
            'startedOn': dateString(today.subtract(const Duration(days: 10))),
          },
          {
            'name': 'Moisturizer',
            'productClass': 'moisturizer',
          },
        ],
      });
      expect(registered.status, 201);
      final token = registered.json['token'] as String;

      final periods = await api.get('/v1/periods', token: token);
      expect(periods.status, 200);
      final starts = periods.json['starts'] as List;
      expect(starts, hasLength(3));
      expect(
        starts.map((item) => (item as Map)['startedOn']).toList(),
        [dateString(p1), dateString(p2), dateString(p3)],
      );
      expect(
        starts.map((item) => (item as Map)['source']).toList(),
        ['user', 'user', 'user'],
      );

      final products = await api.get('/v1/products', token: token);
      expect(products.status, 200);
      expect(products.json['count'], 2);
      final first = (products.json['products'] as List).first as Map;
      final second = (products.json['products'] as List).last as Map;
      expect(first['name'], 'Tretinoin');
      expect(first['productClass'], 'retinoid');
      expect(first['actives'], 'Tretinoin 0.05%');
      expect(first['isActive'], isTrue);
      expect(first['startedOn'],
          dateString(today.subtract(const Duration(days: 10))));
      expect(second['name'], 'Moisturizer');
      expect(second['actives'], '');
      expect(second['isActive'], isFalse);
      expect(second['startedOn'], isNull);
    });

    test('logout invalidates every existing token until next login', () async {
      final user = await api.registerUser();
      final secondLogin = await api.login(user.email, 'correct-horse-battery');
      final secondToken = secondLogin.json['token'] as String;

      expect((await api.get('/v1/auth/me', token: user.token)).status, 200);
      expect((await api.get('/v1/auth/me')).status, 401);
      expect(
        (await api.request('GET', '/v1/auth/me',
                headers: {'authorization': 'Token nope'}))
            .status,
        401,
      );

      final logout = await api.post('/v1/auth/logout', token: user.token);
      expect(logout.status, 204);
      expect(logout.text, isEmpty);
      expect((await api.get('/v1/auth/me', token: user.token)).status, 401);
      expect((await api.get('/v1/auth/me', token: secondToken)).status, 401);
      expect((await api.post('/v1/auth/logout')).status, 401);

      final freshLogin = await api.login(user.email, 'correct-horse-battery');
      expect(freshLogin.status, 200);
      final freshToken = freshLogin.json['token'] as String;
      expect((await api.get('/v1/auth/me', token: freshToken)).status, 200);
    });

    test('token signed with another secret is rejected', () async {
      final user = await api.registerUser();
      final forged = JwtService(secret: 'different-secret').issue(
        userId: user.user['id'] as String,
        email: user.email,
        version: 0,
      );
      final response = await api.get('/v1/auth/me', token: forged);
      expect(response.status, 401);
      expect(response.error['code'], 'unauthorized');
    });
  });

  group('profile and password', () {
    test('updates profile fields including snake_case breakout week', () async {
      final user = await api.registerUser();
      final updated = await api.patch('/v1/profile', token: user.token, body: {
        'name': '  Asha  ',
        'skinType': 'dry',
        'cycleLength': 30,
        'periodLength': 6,
        'hormonalContraception': true,
        'breakout_week': 'ovulation',
        'remindersEnabled': false,
        'enableFunMemes': false,
      });
      expect(updated.status, 200);
      final profile = updated.json;
      expect(profile['name'], 'Asha');
      expect(profile['skinType'], 'Dry');
      expect(profile['cycleLength'], 30);
      expect(profile['periodLength'], 6);
      expect(profile['hormonalContraception'], isTrue);
      expect(profile['breakoutWeek'], 'ovulation');
      expect(profile['remindersEnabled'], isFalse);
      expect(profile['enableFunMemes'], isFalse);
      expect(profile['email'], user.email.toLowerCase());

      final fetched = await api.get('/v1/profile', token: user.token);
      expect(fetched.json['breakoutWeek'], 'ovulation');
      expect(fetched.json['skinType'], 'Dry');

      final reset = await api.patch('/v1/profile', token: user.token, body: {
        'breakoutWeek': 'none',
        'skinType': 'SENSITIVE',
        'enableFunMemes': true,
      });
      expect(reset.json['breakoutWeek'], 'none');
      expect(reset.json['skinType'], 'Sensitive');
      expect(reset.json['enableFunMemes'], isTrue);
    });

    test('invalid profile update is atomic and rejects bad types', () async {
      final user = await api.registerUser();
      final failure = await api.patch('/v1/profile', token: user.token, body: {
        'name': 'Changed',
        'cycleLength': 10,
      });
      expect(failure.status, 400);
      expect(failure.error['code'], 'validation_error');
      final unchanged = await api.get('/v1/profile', token: user.token);
      expect(unchanged.json['name'], 'Test User');
      expect(unchanged.json['cycleLength'], 28);

      final invalidCases = <Map<String, dynamic>>[
        {'name': ''},
        {'name': 'x' * 81},
        {'skinType': 'normal'},
        {'cycleLength': 28.5},
        {'periodLength': null},
        {'breakoutWeek': 'never'},
        {'hormonalContraception': 1},
        {'enableFunMemes': 'false'},
      ];
      for (final body in invalidCases) {
        final response =
            await api.patch('/v1/profile', token: user.token, body: body);
        expect(response.status, 400, reason: '$body -> ${response.text}');
      }
      expect((await api.get('/v1/profile')).status, 401);
      expect((await api.patch('/v1/profile', body: {'name': 'x'})).status, 401);
    });

    test('password change rotates the token version', () async {
      final user = await api.registerUser();
      final wrong =
          await api.post('/v1/profile/password', token: user.token, body: {
        'currentPassword': 'wrong-password',
        'newPassword': 'new-correct-horse',
      });
      expect(wrong.status, 400);
      expect(wrong.error['code'], 'invalid_password');

      final short =
          await api.post('/v1/profile/password', token: user.token, body: {
        'currentPassword': 'correct-horse-battery',
        'newPassword': 'short',
      });
      expect(short.status, 400);
      expect(short.error['code'], 'validation_error');

      final changed =
          await api.post('/v1/profile/password', token: user.token, body: {
        'currentPassword': 'correct-horse-battery',
        'newPassword': 'new-correct-horse',
      });
      expect(changed.status, 200);
      final newToken = changed.json['token'] as String;
      expect(newToken, isNot(user.token));
      expect((await api.get('/v1/auth/me', token: user.token)).status, 401);
      expect((await api.get('/v1/auth/me', token: newToken)).status, 200);
      expect(
          (await api.login(user.email, 'correct-horse-battery')).status, 401);
      final newLogin = await api.login(user.email, 'new-correct-horse');
      expect(newLogin.status, 200);
      expect(
          (await api.get('/v1/auth/me',
                  token: newLogin.json['token'] as String))
              .status,
          200);
    });
  });

  group('privacy export and deletion', () {
    test('exports all user data without secrets', () async {
      final user = await api.registerUser(extra: {
        'periodStarts': [dateString(today.subtract(const Duration(days: 4)))],
        'breakoutWeek': 'before_period',
      });
      await api.patch('/v1/profile', token: user.token, body: {'name': 'Asha'});
      await api.post('/v1/periods', token: user.token, body: {
        'startedOn': dateString(today.subtract(const Duration(days: 30))),
        'source': 'user',
      });
      await api.createProduct(user.token, {
        'name': 'Gentle Cleanser',
        'productClass': 'cleanser',
      });
      await api.post('/v1/logs', token: user.token, body: {
        'loggedOn': dateString(today),
        'kind': 'stress',
        'note': 'Long day',
      });
      final scan = await api.createScan(
        user.token,
        scanBody(takenAt: isoAt(today), note: 'morning check'),
      );
      expect(scan.status, 201);
      final todayPlan = await api.get('/v1/today', token: user.token);
      expect(todayPlan.status, 200);

      final export = await api.get('/v1/profile/export', token: user.token);
      expect(export.status, 200);
      final data = export.json;
      expect(data['schemaVersion'], 2);
      expect(data['profile'], isA<Map>());
      expect(data['periodStarts'], hasLength(2));
      expect(data['products'], hasLength(1));
      expect(data['scans'], hasLength(1));
      expect(data['logs'], hasLength(1));
      expect(data['calls'], hasLength(1));
      expect(export.text, isNot(contains('passwordHash')));
      expect(export.text, isNot(contains('passwordSalt')));
      expect(export.text, isNot(contains('correct-horse-battery')));
      expect((data['profile'] as Map)['name'], 'Asha');
    });

    test('delete removes all rows, cascades, and frees the email', () async {
      final email = ApiClient.uniqueEmail('delete');
      final user = await api.registerUser(email: email, extra: {
        'periodStarts': [dateString(today.subtract(const Duration(days: 2)))],
        'products': [
          {'name': 'Cream', 'productClass': 'moisturizer'}
        ],
      });
      await api.post('/v1/logs', token: user.token, body: {'kind': 'nothing'});
      await api.createScan(user.token, scanBody(takenAt: isoAt(today)));
      await api.get('/v1/today', token: user.token);
      expect(countRows('users'), 1);
      expect(countRows('period_starts'), 1);
      expect(countRows('products'), 1);
      expect(countRows('scans'), 1);
      expect(countRows('daily_logs'), 1);
      expect(countRows('saved_calls'), 1);

      final deleted = await api.delete('/v1/profile', token: user.token);
      expect(deleted.status, 204);
      for (final table in [
        'users',
        'period_starts',
        'products',
        'scans',
        'daily_logs',
        'saved_calls',
      ]) {
        expect(countRows(table), 0, reason: table);
      }
      expect((await api.get('/v1/auth/me', token: user.token)).status, 401);
      expect((await api.login(email, 'correct-horse-battery')).status, 401);
      expect((await api.delete('/v1/profile')).status, 401);

      final recreated = await api.register(email: email);
      expect(recreated.status, 201);
    });
  });

  group('request errors', () {
    test('malformed, empty, array and oversized bodies are rejected', () async {
      final malformed = await api.post('/v1/auth/register', rawBody: '{bad');
      expect(malformed.status, 400);
      expect(malformed.error['code'], 'invalid_json');

      final empty = await api.request('POST', '/v1/auth/register', rawBody: '');
      expect(empty.status, 400);
      expect(empty.error['code'], 'validation_error');

      final array = await api.post('/v1/auth/register', rawBody: '[]');
      expect(array.status, 400);
      expect(array.error['code'], 'validation_error');

      final huge = await api.post(
        '/v1/auth/register',
        rawBody: '{"name":"${'a' * (kMaxRequestBodyBytes + 10)}"}',
      );
      expect(huge.status, 413);
      expect(huge.error['code'], 'payload_too_large');
    });

    test('rejects invalid UTF-8 and oversized streamed bodies', () async {
      final invalid = await app.handler(shelf.Request(
        'POST',
        Uri.parse('http://localhost/v1/auth/register'),
        headers: {'content-type': 'application/json'},
        body: Stream<List<int>>.value(Uint8List.fromList([0xff, 0xfe])),
      ));
      expect(invalid.statusCode, 400);
      final invalidBody = jsonDecode(await invalid.readAsString()) as Map;
      expect((invalidBody['error'] as Map)['code'], 'invalid_json');

      final huge = await app.handler(shelf.Request(
        'POST',
        Uri.parse('http://localhost/v1/auth/register'),
        headers: {'content-type': 'application/json'},
        body: Stream<List<int>>.value(
          Uint8List(kMaxRequestBodyBytes + 1),
        ),
      ));
      expect(huge.statusCode, 413);
      final hugeBody = jsonDecode(await huge.readAsString()) as Map;
      expect((hugeBody['error'] as Map)['code'], 'payload_too_large');
    });

    test('unknown routes return JSON 404 with CORS headers', () async {
      final response = await api.get('/v1/does-not-exist');
      expect(response.status, 404);
      expect(response.error['code'], 'not_found');
      expect(response.header('access-control-allow-origin'), '*');
      expect(response.header('cache-control'), 'no-store');

      final methodMismatch =
          await api.request('POST', '/health', rawBody: '{}');
      expect(methodMismatch.status, 404);
    });

    test('json response is always valid utf8', () async {
      final health = await api.get('/health');
      expect(jsonDecode(health.text), health.data);
      expect(health.header('content-type'), 'application/json; charset=utf-8');
    });
  });
}
