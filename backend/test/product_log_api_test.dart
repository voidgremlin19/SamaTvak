import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

import 'support.dart';

String ymd(DateTime value) => formatDateOnly(value);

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

  group('products', () {
    test('creates, lists, fetches, updates and deletes products', () async {
      final user = await api.registerUser();
      final startedOn = today.subtract(const Duration(days: 3));
      final created = await api.createProduct(user.token, {
        'name': '  BHA Toner  ',
        'productClass': 'BHA',
        'actives': 'Salicylic acid 2%',
        'isActive': true,
        'startedOn': ymd(startedOn),
      });
      expect(created.status, 201);
      final product = created.json;
      expect(product['id'], startsWith('p-'));
      expect(product['name'], 'BHA Toner');
      expect(product['productClass'], 'bha');
      expect(product['actives'], 'Salicylic acid 2%');
      expect(product['isActive'], isTrue);
      expect(product['startedOn'], ymd(startedOn));
      expect(product.containsKey('userId'), isFalse);
      final id = product['id'] as String;

      final list = await api.get('/v1/products', token: user.token);
      expect(list.status, 200);
      expect(list.json['count'], 1);
      expect((list.json['products'] as List).single, product);

      final fetched = await api.get('/v1/products/$id', token: user.token);
      expect(fetched.status, 200);
      expect(fetched.json['id'], id);

      final updated =
          await api.patch('/v1/products/$id', token: user.token, body: {
        'name': 'Gentle BHA',
        'isActive': false,
      });
      expect(updated.status, 200);
      expect(updated.json['name'], 'Gentle BHA');
      expect(updated.json['productClass'], 'bha');
      expect(updated.json['actives'], 'Salicylic acid 2%');
      expect(updated.json['isActive'], isFalse);
      expect(updated.json['startedOn'], ymd(startedOn));

      final cleared =
          await api.patch('/v1/products/$id', token: user.token, body: {
        'actives': null,
        'startedOn': null,
        'productClass': 'bha',
      });
      expect(cleared.status, 200);
      expect(cleared.json['actives'], '');
      expect(cleared.json['startedOn'], isNull);

      final rejectedPatch = await api.patch(
          '/v1/products/${cleared.json['id']}',
          token: user.token,
          body: {
            'name': 'Should Not Stick',
            'startedOn': ymd(today.add(const Duration(days: 1))),
          });
      expect(rejectedPatch.status, 400);
      expect(rejectedPatch.error['code'], 'validation_error');
      final unchanged = await api.get('/v1/products/${cleared.json['id']}',
          token: user.token);
      expect(unchanged.json['name'], isNot('Should Not Stick'));
      expect(unchanged.json['startedOn'], isNull);

      final deleted = await api.delete('/v1/products/$id', token: user.token);
      expect(deleted.status, 204);
      expect(
          (await api.get('/v1/products/$id', token: user.token)).status, 404);
      expect((await api.delete('/v1/products/$id', token: user.token)).status,
          404);
      final empty = await api.get('/v1/products', token: user.token);
      expect(empty.json['products'], isEmpty);
      expect(empty.json['count'], 0);
    });

    test('validates product fields and keeps updates atomic', () async {
      final user = await api.registerUser();
      final invalidCases = <Map<String, dynamic>>[
        {'productClass': 'bha'},
        {'name': '   ', 'productClass': 'bha'},
        {'name': 'x' * 81, 'productClass': 'bha'},
        {'name': 'Name'},
        {'name': 'Name', 'productClass': 'acid'},
        {'name': 'Name', 'productClass': 'bha', 'actives': 'x' * 201},
        {'name': 'Name', 'productClass': 'bha', 'isActive': 'yes'},
        {'name': 'Name', 'productClass': 'bha', 'startedOn': '2026-02-30'},
        {
          'name': 'Name',
          'productClass': 'bha',
          'startedOn': ymd(today.add(const Duration(days: 1))),
        },
        {'name': 'Name', 'productClass': 'bha', 'startedOn': '1899-12-31'},
      ];
      for (final body in invalidCases) {
        final response = await api.createProduct(user.token, body);
        expect(response.status, 400, reason: '$body -> ${response.text}');
        expect(response.error['code'], 'validation_error');
      }
      expect(
          (await api.get('/v1/products', token: user.token)).json['count'], 0);

      final created = await api.createProduct(user.token, {
        'name': 'Original',
        'productClass': 'retinoid',
        'actives': 'Retinal',
      });
      final id = created.json['id'] as String;
      final failed =
          await api.patch('/v1/products/$id', token: user.token, body: {
        'name': 'Changed',
        'productClass': 'not-real',
      });
      expect(failed.status, 400);
      final unchanged = await api.get('/v1/products/$id', token: user.token);
      expect(unchanged.json['name'], 'Original');
      expect(unchanged.json['productClass'], 'retinoid');

      expect(
        (await api.createProduct(user.token, {
          'name': 'Classless',
          'productClass': null,
        }))
            .status,
        400,
      );
      expect(
        (await api.patch('/v1/products/$id', token: user.token, body: {
          'name': null,
        }))
            .status,
        400,
      );
      expect(
        (await api.patch('/v1/products/$id', token: user.token, body: {
          'isActive': null,
        }))
            .status,
        400,
      );
      expect(
        (await api.patch('/v1/products/$id', token: user.token, body: {
          'actives': 12,
        }))
            .status,
        400,
      );
    });
  });

  group('daily logs', () {
    test('upserts one log per day, filters, fetches and deletes', () async {
      final user = await api.registerUser();
      final day = today.subtract(const Duration(days: 2));
      final created = await api.post('/v1/logs', token: user.token, body: {
        'loggedOn': ymd(day),
        'kind': 'NEW_PRODUCT',
        'note': 'Started vitamin C',
      });
      expect(created.status, 201);
      expect(created.json['created'], isTrue);
      final log = Map<String, dynamic>.from(created.json['log'] as Map);
      expect(log['id'], startsWith('log-'));
      expect(log['loggedOn'], ymd(day));
      expect(log['kind'], 'new_product');
      expect(log['note'], 'Started vitamin C');
      final id = log['id'] as String;

      final replaced = await api.post('/v1/logs', token: user.token, body: {
        'loggedOn': ymd(day),
        'kind': 'stress',
      });
      expect(replaced.status, 200);
      expect(replaced.json['created'], isFalse);
      final replacedLog =
          Map<String, dynamic>.from(replaced.json['log'] as Map);
      expect(replacedLog['id'], id);
      expect(replacedLog['kind'], 'stress');
      expect(replacedLog['note'], isNull);

      final secondDay = today.subtract(const Duration(days: 1));
      final second = await api.post('/v1/logs', token: user.token, body: {
        'loggedOn': ymd(secondDay),
        'kind': 'nothing',
      });
      expect(second.status, 201);

      final list = await api.get('/v1/logs', token: user.token);
      expect(list.status, 200);
      expect(list.json['count'], 2);
      expect(
        (list.json['logs'] as List).map((entry) => (entry as Map)['loggedOn']),
        [ymd(secondDay), ymd(day)],
      );

      final filtered = await api.get(
        '/v1/logs?from=${ymd(day)}&to=${ymd(day)}',
        token: user.token,
      );
      expect(filtered.json['count'], 1);
      expect((filtered.json['logs'] as List).single['kind'], 'stress');

      final fetched = await api.get('/v1/logs/${ymd(day)}', token: user.token);
      expect(fetched.status, 200);
      expect(fetched.json['id'], id);
      expect((await api.get('/v1/logs/2020-01-01', token: user.token)).status,
          404);

      final deleted =
          await api.delete('/v1/logs/${ymd(day)}', token: user.token);
      expect(deleted.status, 204);
      expect(
          (await api.delete('/v1/logs/${ymd(day)}', token: user.token)).status,
          404);
      expect(
          (await api.get('/v1/logs?from=2020-01-01', token: user.token))
              .json['count'],
          1);
    });

    test('defaults loggedOn to today and rejects bad log inputs', () async {
      final user = await api.registerUser();
      final created = await api.post('/v1/logs', token: user.token, body: {
        'kind': 'nothing',
      });
      expect(created.status, 201);
      expect(created.json['log']['loggedOn'], ymd(today));

      final cases = <Object?>[
        {'loggedOn': ymd(today), 'kind': 'diet'},
        {'loggedOn': ymd(today), 'kind': null},
        {'loggedOn': ymd(today), 'kind': 'nothing', 'note': 'x' * 281},
        {
          'loggedOn': ymd(today.add(const Duration(days: 1))),
          'kind': 'nothing',
        },
        {'loggedOn': '1899-12-31', 'kind': 'nothing'},
        {'loggedOn': '2026-02-30', 'kind': 'nothing'},
      ];
      for (final body in cases) {
        final response =
            await api.post('/v1/logs', token: user.token, body: body);
        expect(response.status, 400, reason: '$body -> ${response.text}');
        expect(response.error['code'], 'validation_error');
      }
      final badDate = await api.get('/v1/logs?from=bad', token: user.token);
      expect(badDate.status, 400);
      expect(
          (await api.post('/v1/logs', body: {'kind': 'nothing'})).status, 401);
    });
  });

  group('resource scan query validation', () {
    test('validates list limit/offset and date filters', () async {
      final user = await api.registerUser();
      for (final path in [
        '/v1/scans?limit=0',
        '/v1/scans?limit=501',
        '/v1/scans?offset=-1',
        '/v1/scans?limit=abc',
        '/v1/scans?from=bad',
        '/v1/scans?accepted=maybe',
        '/v1/logs?limit=0',
        '/v1/logs?limit=501',
        '/v1/logs?limit=abc',
        '/v1/logs?to=bad',
        '/v1/calls?limit=0',
        '/v1/calls?limit=1001',
        '/v1/calls?limit=nope',
        '/v1/calls?from=bad',
      ]) {
        final response = await api.get(path, token: user.token);
        expect(response.status, 400, reason: path);
        expect(response.error['code'], 'validation_error');
      }

      for (final path in [
        '/v1/scans?limit=1&offset=0',
        '/v1/scans?accepted=true',
        '/v1/scans?accepted=false&from=2025-01-01&to=2025-01-02',
        '/v1/logs?limit=500',
        '/v1/calls?limit=1000',
        '/v1/products',
      ]) {
        final response = await api.get(path, token: user.token);
        expect(response.status, 200, reason: path);
      }
      expect((await api.get('/v1/products')).status, 401);
      expect((await api.get('/v1/logs')).status, 401);
      expect((await api.get('/v1/calls')).status, 401);
    });
  });
}
