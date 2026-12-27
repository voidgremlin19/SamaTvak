import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

import 'support.dart';

String ymd(DateTime value) => formatDateOnly(value);

Future<void> addAcceptedScans(
  ApiClient api,
  String token,
  List<Map<String, dynamic>> bodies,
) async {
  for (final body in bodies) {
    final response = await api.createScan(token, body);
    expect(response.status, 201);
    expect(response.json['accepted'], isTrue);
  }
}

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

  test('ready personal curve flags the predicted flare window from own data',
      () async {
    final start0 = today.subtract(const Duration(days: 90));
    final start1 = start0.add(const Duration(days: 28));
    final start2 = start1.add(const Duration(days: 28));
    final queryDate = start2.add(const Duration(days: 16));
    expect(queryDate, today.subtract(const Duration(days: 18)));

    final user = await api.registerUser(extra: {
      'cycleLength': 28,
      'periodLength': 5,
      'periodStarts': [ymd(start0), ymd(start1), ymd(start2)],
      'products': [
        {'name': 'Retinoid', 'productClass': 'retinoid', 'isActive': true},
        {'name': 'Moisturizer', 'productClass': 'moisturizer'},
      ],
    });

    final bodies = <Map<String, dynamic>>[];
    var scanOrder = 0;
    Map<String, dynamic> bodyOn(
      DateTime cycleStart,
      int cycleDay, {
      required bool high,
    }) {
      final date = cycleStart.add(Duration(days: cycleDay - 1));
      final body = scanBody(
        takenAt: isoAt(date, hour: 9, minute: scanOrder),
        redness: high ? 11.5 : 10,
        shine: 0.2,
      );
      scanOrder++;
      return body;
    }

    for (var day = 1; day <= 6; day++) {
      bodies.add(bodyOn(start0, day, high: false));
    }
    for (var day = 13; day <= 22; day++) {
      bodies.add(bodyOn(start0, day, high: day == 18 || day == 19));
    }
    for (var day = 13; day <= 22; day++) {
      bodies.add(bodyOn(start1, day, high: day == 18 || day == 19));
    }
    await addAcceptedScans(api, user.token, bodies);

    final curveResponse =
        await api.get('/v1/curve?date=${ymd(queryDate)}', token: user.token);
    expect(curveResponse.status, 200);
    final curve = curveResponse.json;
    expect(curve['date'], ymd(queryDate));
    expect(curve['daysUntilPredictedPeriod'], 11);
    expect(curve['inFlareWindow'], isTrue);
    expect(curve['warnToday'], isTrue);
    expect(curve['ready'], isTrue);
    expect(curve['status'], 'Personal curve ready.');
    expect(curve['flareOffset'], 9);
    expect(curve['cycleFlareOffsets'], [9, 9]);
    expect(curve['cycleKcSpread'], 0);
    expect(curve['confidence'], 'high');
    expect(curve['manualBreakoutDayOffset'], isNull);
    expect(curve['breakoutWeek'], 'none');
    expect(curve['scoredScans'], 20);
    expect(curve['window'], {
      'startDaysBeforePeriod': 11,
      'endDaysBeforePeriod': 7,
    });
    final warning = curve['warning'] as Map;
    expect(warning['shouldWarn'], isTrue);
    expect(warning['warnToday'], isTrue);
    expect(warning['warnDaysBeforePeriod'], 11);
    expect(warning['windowEndDaysBeforePeriod'], 7);
    expect(warning['flareStartDaysBeforePeriod'], 9);
    expect(warning['confidence'], 'high');
    expect(warning['cycleKcSpread'], 0);
    expect(warning['inWindow'], isTrue);
    expect(
      warning['reason'],
      'Your usual flare starts around D-9; predicted window D-11 to D-7.',
    );

    final aggregates = (curve['byDaysUntilPeriod'] as List).cast<Map>();
    expect(aggregates, hasLength(10));
    final byOffset = {
      for (final aggregate in aggregates)
        aggregate['dayOffset'] as int: aggregate,
    };
    for (final highOffset in [10, 9]) {
      expect(byOffset[highOffset]!['samples'], 2);
      expect(
        (byOffset[highOffset]!['meanRednessZ'] as num).toDouble(),
        closeTo(1.5, 1e-6),
      );
      expect(
        (byOffset[highOffset]!['meanShineZ'] as num).toDouble(),
        closeTo(0, 1e-6),
      );
      expect(
        (byOffset[highOffset]!['combinedMeanScore'] as num).toDouble(),
        closeTo(1.5, 1e-6),
      );
    }
    expect(
      (byOffset[8]!['combinedMeanScore'] as num).toDouble(),
      closeTo(0, 1e-6),
    );

    final cycles = (curve['cycles'] as List).cast<Map>();
    expect(cycles, hasLength(3));
    expect(cycles[0]['cycleIndex'], 0);
    expect(cycles[0]['startedOn'], ymd(start0));
    expect(cycles[0]['nextStartedOn'], ymd(start1));
    expect(cycles[0]['cycleLength'], 28);
    expect(cycles[0]['acceptedScans'], 16);
    expect(cycles[0]['scoredScans'], 10);
    expect(cycles[0]['finished'], isTrue);
    expect(cycles[0]['eligible'], isTrue);
    expect(cycles[1]['acceptedScans'], 10);
    expect(cycles[1]['scoredScans'], 10);
    expect(cycles[1]['finished'], isTrue);
    expect(cycles[1]['eligible'], isTrue);
    expect(cycles[2]['startedOn'], ymd(start2));
    expect(cycles[2]['nextStartedOn'], isNull);
    expect(cycles[2]['cycleLength'], isNull);
    expect(cycles[2]['finished'], isFalse);
    expect(cycles[2]['eligible'], isFalse);

    final nextDay = queryDate.add(const Duration(days: 1));
    final stillWindow =
        await api.get('/v1/curve?date=${ymd(nextDay)}', token: user.token);
    expect(stillWindow.json['daysUntilPredictedPeriod'], 10);
    expect(stillWindow.json['warnToday'], isFalse);
    expect(stillWindow.json['inFlareWindow'], isTrue);
    expect((stillWindow.json['warning'] as Map)['shouldWarn'], isFalse);

    final afterWindow = start2.add(const Duration(days: 23));
    final outside =
        await api.get('/v1/curve?date=${ymd(afterWindow)}', token: user.token);
    expect(outside.json['inFlareWindow'], isFalse);
    expect(outside.json['warnToday'], isFalse);

    final todayResponse =
        await api.get('/v1/today?date=${ymd(queryDate)}', token: user.token);
    expect(todayResponse.status, 200);
    final todayJson = todayResponse.json;
    expect(todayJson['date'], ymd(queryDate));
    expect((todayJson['cycle'] as Map)['cycleDay'], 17);
    expect((todayJson['cycle'] as Map)['phase'], 'luteal');
    expect(todayJson['inFlareWindow'], isTrue);
    expect(todayJson['warnToday'], isTrue);
    expect((todayJson['flareWarning'] as Map)['shouldWarn'], isTrue);
    expect((todayJson['curve'] as Map)['ready'], isTrue);
    expect(todayJson['scanIsToday'], isFalse);
    expect((todayJson['scan'] as Map)['takenOn'],
        ymd(start1.add(const Duration(days: 21))));
    expect((todayJson['scores'] as Map)['available'], isTrue);
    expect(
      ((todayJson['scores'] as Map)['rednessZ'] as num).toDouble(),
      closeTo(0, 1e-6),
    );
    expect(todayJson['phraseSource'], 'fallback');
    final plan = (todayJson['plan'] as List).cast<Map>();
    expect(plan, hasLength(2));
    for (final item in plan) {
      expect(item['action'], 'use');
      expect(item['reasonCode'], 'default');
    }
    final calls = await api.get(
      '/v1/calls?from=${ymd(queryDate)}&to=${ymd(queryDate)}',
      token: user.token,
    );
    expect(calls.json['count'], 2);

    final laterScan = await api.createScan(
      user.token,
      scanBody(takenAt: isoAt(queryDate.add(const Duration(days: 1)), hour: 8)),
    );
    expect(laterScan.status, 201);
    final historical =
        await api.get('/v1/today?date=${ymd(queryDate)}', token: user.token);
    expect(historical.status, 200);
    final historicalCycles =
        ((historical.json['curve'] as Map)['cycles'] as List).cast<Map>();
    expect(historicalCycles[2]['acceptedScans'], 0);
    expect(historical.json['scanIsToday'], isFalse);
    expect((historical.json['scan'] as Map)['takenOn'],
        ymd(start1.add(const Duration(days: 21))));
  });

  test('safety escalates only when high redness covers 14 consecutive days',
      () async {
    final user = await api.registerUser();
    final firstDay = today.subtract(const Duration(days: 13));
    final baselineDay = firstDay.subtract(const Duration(days: 1));
    final bodies = <Map<String, dynamic>>[];
    for (var minute = 0; minute < 7; minute++) {
      bodies.add(scanBody(
        takenAt: isoAt(baselineDay, hour: 8, minute: minute * 5),
        redness: 10,
        shine: 0.2,
      ));
    }
    for (var dayIndex = 0; dayIndex < 14; dayIndex++) {
      final day = firstDay.add(Duration(days: dayIndex));
      bodies.add(scanBody(
        takenAt: isoAt(day, hour: 8, minute: 0),
        redness: 10,
        shine: 0.2,
      ));
      bodies.add(scanBody(
        takenAt: isoAt(day, hour: 8, minute: 5),
        redness: 10,
        shine: 0.2,
      ));
      bodies.add(scanBody(
        takenAt: isoAt(day, hour: 8, minute: 10),
        redness: 13,
        shine: 0.2,
      ));
    }
    await addAcceptedScans(api, user.token, bodies);

    final todayResponse = await api.get('/v1/today', token: user.token);
    expect(todayResponse.status, 200);
    final safety = todayResponse.json['safety'] as Map;
    expect(safety['persistentHighRedness14Days'], isTrue);
    expect(safety['seeDoctor'], isTrue);
    expect(safety['message'], contains('doctor'));
    expect(todayResponse.json['scanIsToday'], isTrue);
    expect(
      ((todayResponse.json['scores'] as Map)['rednessZ'] as num).toDouble(),
      greaterThanOrEqualTo(1.5),
    );
    expect(
      (todayResponse.json['scores'] as Map)['zonesAboveRedness'] as int,
      greaterThanOrEqualTo(2),
    );

    final yesterday = await api.get(
      '/v1/today?date=${ymd(today.subtract(const Duration(days: 1)))}',
      token: user.token,
    );
    final yesterdaySafety = yesterday.json['safety'] as Map;
    expect(yesterdaySafety['persistentHighRedness14Days'], isFalse);
    expect(yesterdaySafety['seeDoctor'], isFalse);
    expect(yesterdaySafety['message'], isNull);
  });
}
