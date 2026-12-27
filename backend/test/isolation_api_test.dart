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

  test('users cannot read, modify or delete each other resources', () async {
    final owner = await api.registerUser(extra: {
      'periodStarts': [ymd(today.subtract(const Duration(days: 20)))],
    });
    final other = await api.registerUser();

    final period = await api.post('/v1/periods', token: owner.token, body: {
      'startedOn': ymd(today.subtract(const Duration(days: 50))),
    });
    final periodId = (period.json['period'] as Map)['id'] as String;
    final productResponse = await api.createProduct(owner.token, {
      'name': 'Owner Only',
      'productClass': 'retinoid',
      'isActive': true,
    });
    final productId = productResponse.json['id'] as String;
    final scanResponse =
        await api.createScan(owner.token, scanBody(takenAt: isoAt(today)));
    final scanId = scanResponse.json['id'] as String;
    await api.post('/v1/logs', token: owner.token, body: {
      'loggedOn': ymd(today),
      'kind': 'stress',
      'note': 'Owner log',
    });
    await api.get('/v1/today', token: owner.token);

    expect(
        (await api.get('/v1/products', token: other.token)).json['count'], 0);
    expect((await api.get('/v1/scans', token: other.token)).json['count'], 0);
    expect((await api.get('/v1/periods', token: other.token)).json['starts'],
        isEmpty);
    expect((await api.get('/v1/logs', token: other.token)).json['count'], 0);
    expect((await api.get('/v1/calls', token: other.token)).json['count'], 0);

    expect(
      (await api.get('/v1/products/$productId', token: other.token)).status,
      404,
    );
    expect(
      (await api.patch('/v1/products/$productId',
              token: other.token, body: {'name': 'Stolen'}))
          .status,
      404,
    );
    expect(
      (await api.delete('/v1/products/$productId', token: other.token)).status,
      404,
    );
    expect(
      (await api.get('/v1/scans/$scanId', token: other.token)).status,
      404,
    );
    expect(
      (await api.delete('/v1/scans/$scanId', token: other.token)).status,
      404,
    );
    expect(
      (await api.delete('/v1/periods/$periodId', token: other.token)).status,
      404,
    );
    expect(
      (await api.get('/v1/logs/${ymd(today)}', token: other.token)).status,
      404,
    );
    expect(
      (await api.delete('/v1/logs/${ymd(today)}', token: other.token)).status,
      404,
    );

    final otherToday = await api.get('/v1/today', token: other.token);
    expect(otherToday.status, 200);
    expect((otherToday.json['plan'] as List), isEmpty);
    expect(otherToday.json['scan'], isNull);
    expect(otherToday.json['log'], isNull);
    final otherExport = await api.get('/v1/profile/export', token: other.token);
    expect(otherExport.json['products'], isEmpty);
    expect(otherExport.json['scans'], isEmpty);
    expect(otherExport.json['logs'], isEmpty);
    expect(otherExport.json['periodStarts'], isEmpty);
    expect(otherExport.json['calls'], isEmpty);
    expect(otherExport.text, isNot(contains('Owner Only')));
    expect(otherExport.text, isNot(contains(owner.email)));
    expect((otherExport.json['profile'] as Map)['email'], other.email);

    final ownerProducts = await api.get('/v1/products', token: owner.token);
    expect(ownerProducts.json['count'], 1);
    expect(
        (ownerProducts.json['products'] as List).single['name'], 'Owner Only');
    expect(
        (await api.get('/v1/scans/$scanId', token: owner.token)).status, 200);
    expect((await api.get('/v1/periods', token: owner.token)).json['starts'],
        hasLength(2));
    expect((await api.get('/v1/logs', token: owner.token)).json['count'], 1);
    expect((await api.get('/v1/calls', token: owner.token)).json['count'], 1);
  });
}
