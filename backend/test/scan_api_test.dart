import 'dart:math' as math;

import 'package:ritu_engine/ritu_engine.dart' as engine;
import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

import 'support.dart';

String ymd(DateTime value) => formatDateOnly(value);

engine.ScanMetrics metricsFromBody(Map<String, dynamic> body) {
  final zones = body['zones'] as Map<String, dynamic>;
  Map<String, dynamic> zone(String key) =>
      Map<String, dynamic>.from(zones[key] as Map);
  final tZone = zone('tZone');
  final left = zone('leftCheek');
  final right = zone('rightCheek');
  return engine.ScanMetrics(
    tZone: engine.ZoneMetric(
      rednessAStarMean: (tZone['rednessAStarMean'] as num).toDouble(),
      shineFraction: (tZone['shineFraction'] as num).toDouble(),
    ),
    leftCheek: engine.ZoneMetric(
      rednessAStarMean: (left['rednessAStarMean'] as num).toDouble(),
      shineFraction: (left['shineFraction'] as num).toDouble(),
    ),
    rightCheek: engine.ZoneMetric(
      rednessAStarMean: (right['rednessAStarMean'] as num).toDouble(),
      shineFraction: (right['shineFraction'] as num).toDouble(),
    ),
    takenAt: DateTime.parse(body['takenAt'] as String),
  );
}

void expectClose(Object? actual, double expected) {
  expect(actual, isA<num>());
  expect((actual as num).toDouble(), closeTo(expected, 1e-6));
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

  group('scan creation and cycle mapping', () {
    test('persists a valid scan, attaches cycle fields and captures anchor',
        () async {
      final starts = [
        today.subtract(const Duration(days: 30)),
        today.subtract(const Duration(days: 2)),
      ];
      final user = await api.registerUser(extra: {
        'periodStarts': starts.map(ymd).toList(),
      });
      final scanDay = today.subtract(const Duration(days: 1));
      final body = scanBody(
        takenAt: isoAt(scanDay),
        note: '  Morning check  ',
      );
      final response = await api.createScan(user.token, body);
      expect(response.status, 201);
      final scan = response.json;
      expect(scan['id'], startsWith('sc-'));
      expect(scan['takenAt'], isoAt(scanDay));
      expect(scan['takenOn'], ymd(scanDay));
      expect(scan['cycleIndex'], 1);
      expect(scan['cycleDay'], 2);
      expect(scan['cycleLength'], 28);
      expect(scan['daysToNext'], 26);
      expect(scan['phase'], 'menstrual');
      expect(scan['confidence'], 'low');
      expect(scan['accepted'], isTrue);
      expect(scan['rejectionReasons'], isEmpty);
      expect(scan['note'], 'Morning check');
      expect(scan['baseline'], isNull);
      final scores = scan['scores'] as Map;
      expect(scores['available'], isFalse);
      expect(scores['rednessZ'], isNull);
      expect(scores['shineZ'], isNull);
      expect(scores['rednessZByZone'], isEmpty);
      expect(scores['zonesAboveRedness'], 0);
      final quality = scan['quality'] as Map;
      expect(quality['colorStats'], colorStats());
      expect(quality['anchorCheck'], isNull);
      expect(scan.containsKey('userId'), isFalse);

      final me = await api.get('/v1/auth/me', token: user.token);
      expect(me.json['anchorStats'], colorStats());

      final fetched =
          await api.get('/v1/scans/${scan['id']}', token: user.token);
      expect(fetched.status, 200);
      expect(fetched.json['id'], scan['id']);
      final listed = await api.get('/v1/scans', token: user.token);
      expect(listed.status, 200);
      expect(listed.json['count'], 1);
      expect((listed.json['scans'] as List).single['id'], scan['id']);
    });

    test('leaves cycle fields empty before the first period start', () async {
      final user = await api.registerUser(extra: {
        'periodStarts': [ymd(today.subtract(const Duration(days: 1)))],
      });
      final scanDay = today.subtract(const Duration(days: 5));
      final response = await api.createScan(
        user.token,
        scanBody(takenAt: isoAt(scanDay)),
      );
      expect(response.status, 201);
      expect(response.json['cycleIndex'], isNull);
      expect(response.json['cycleDay'], isNull);
      expect(response.json['cycleLength'], isNull);
      expect(response.json['daysToNext'], isNull);
      expect(response.json['phase'], 'unknown');
      expect(response.json['confidence'], 'low');
    });

    test('derives takenOn from ISO timestamps with and without timezone',
        () async {
      final user = await api.registerUser();
      final zoned = await api.createScan(
        user.token,
        scanBody(takenAt: '2026-01-05T23:30:00-05:00'),
      );
      expect(zoned.status, 201);
      expect(zoned.json['takenAt'], '2026-01-06T04:30:00.000Z');
      expect(zoned.json['takenOn'], '2026-01-06');

      final local = await api.createScan(
        user.token,
        scanBody(takenAt: '2026-01-05T23:30:00'),
      );
      expect(local.status, 201);
      final parsed = DateTime.parse('2026-01-05T23:30:00');
      expect(local.json['takenOn'], '2026-01-05');
      expect(local.json['takenAt'], parsed.toUtc().toIso8601String());
    });

    test('validates scan payload structure and numeric ranges', () async {
      final user = await api.registerUser();
      final good = scanBody(takenAt: isoAt(today));
      final invalidBodies = <Map<String, dynamic>>[
        {},
        {...good}..remove('zones'),
        {...good}..remove('quality'),
        {
          ...good,
          'zones': {
            ...(good['zones'] as Map<String, dynamic>),
            'leftCheek': {'shineFraction': 0.2},
          },
        },
        scanBody(takenAt: isoAt(today), redness: 101),
        scanBody(takenAt: isoAt(today), shine: -0.1),
        scanBody(takenAt: isoAt(today), leftShine: 1.1),
        scanBody(
          takenAt: isoAt(today),
          quality: qualityPayload(poseDegrees: 181),
        ),
        scanBody(
          takenAt: isoAt(today),
          quality: qualityPayload(sharpness: 1.2),
        ),
        scanBody(
          takenAt: isoAt(today),
          quality: qualityPayload(colorCastDelta: -1),
        ),
        scanBody(
          takenAt: isoAt(today),
          quality: {...qualityPayload()}..remove('colorStats'),
        ),
        scanBody(
          takenAt: isoAt(today),
          quality: {
            ...qualityPayload(),
            'colorStats': {...colorStats(), 'meanL': 101},
          },
        ),
        scanBody(takenAt: 'not-a-timestamp'),
        scanBody(takenAt: '2026-02-30T10:00:00Z'),
        scanBody(takenAt: isoAt(today), takenOn: '2026-02-30'),
        scanBody(takenAt: isoAt(today), takenOn: '1899-12-31'),
        scanBody(takenAt: isoAt(today), note: 'x' * 281),
        {
          ...good,
          'quality': {...good['quality'] as Map, 'faceCentered': 'yes'},
        },
      ];
      for (final body in invalidBodies) {
        final response = await api.createScan(user.token, body);
        expect(response.status, 400, reason: '$body -> ${response.text}');
        expect(response.error['code'], 'validation_error');
      }
      final list = await api.get('/v1/scans', token: user.token);
      expect(list.json['count'], 0);
      final me = await api.get('/v1/auth/me', token: user.token);
      expect(me.json['anchorStats'], isNull);
    });
  });

  group('quality gate and anchor band', () {
    test('records every rejection reason and does not set an anchor', () async {
      final user = await api.registerUser();
      final response = await api.createScan(
        user.token,
        scanBody(
          takenAt: isoAt(today),
          quality: qualityPayload(
            faceCentered: false,
            poseDegrees: -11,
            lightingOk: false,
            sharpness: 0.39,
            makeupWorn: true,
            colorCastDelta: 10.01,
          ),
        ),
      );
      expect(response.status, 201);
      expect(response.json['accepted'], isFalse);
      expect(response.json['rejectionReasons'], [
        'face_not_centered',
        'head_pose',
        'lighting',
        'sharpness',
        'makeup_worn',
        'color_cast',
      ]);
      final scores = response.json['scores'] as Map;
      expect(scores['rednessZ'], isNull);
      expect(scores['shineZ'], isNull);
      expect(response.json['baseline'], isNull);
      final me = await api.get('/v1/auth/me', token: user.token);
      expect(me.json['anchorStats'], isNull);

      final atLimits = await api.createScan(
        user.token,
        scanBody(
          takenAt: isoAt(today),
          quality: qualityPayload(
            poseDegrees: 10,
            sharpness: 0.4,
            colorCastDelta: 10,
          ),
        ),
      );
      expect(atLimits.json['accepted'], isTrue);
      expect(atLimits.json['rejectionReasons'], isEmpty);
      final after = await api.get('/v1/auth/me', token: user.token);
      expect(after.json['anchorStats'], colorStats());
    });

    test('rejects color band drift and excludes rejected scans from baseline',
        () async {
      final user = await api.registerUser();
      final firstBody = scanBody(
        takenAt: isoAt(today.subtract(const Duration(days: 20))),
      );
      final first = await api.createScan(user.token, firstBody);
      expect(first.status, 201);
      expect(first.json['accepted'], isTrue);

      final drifted = await api.createScan(
        user.token,
        scanBody(
          takenAt: isoAt(today.subtract(const Duration(days: 19))),
          quality: qualityPayload(stats: colorStats(meanA: 25)),
        ),
      );
      expect(drifted.status, 201);
      expect(drifted.json['accepted'], isFalse);
      expect(drifted.json['rejectionReasons'], ['color_band']);
      final quality = drifted.json['quality'] as Map;
      final anchorCheck = quality['anchorCheck'] as Map;
      expect(anchorCheck['compared'], isTrue);
      expect(anchorCheck['passed'], isFalse);
      expect(anchorCheck['maxAllowedDelta'], 8);
      expectClose((anchorCheck['deltas'] as Map)['meanA'], 13);
      expect((drifted.json['scores'] as Map)['rednessZ'], isNull);

      final acceptedBodies = <Map<String, dynamic>>[firstBody];
      for (var i = 1; i < 7; i++) {
        final body = scanBody(
          takenAt: isoAt(today.subtract(Duration(days: 20 - i))),
          redness: 10 + i * 0.1,
          quality: qualityPayload(stats: colorStats(meanA: 19.9)),
        );
        if (i == 1) {
          final third = await api.createScan(user.token, body);
          expect(third.json['accepted'], isTrue);
          expect(
              (third.json['quality'] as Map)['anchorCheck']['passed'], isTrue);
          expectClose(
            (((third.json['quality'] as Map)['anchorCheck'] as Map)['deltas']
                as Map)['meanA'],
            7.9,
          );
          acceptedBodies.add(body);
        } else {
          acceptedBodies.add(body);
        }
      }
      final metrics = acceptedBodies.map(metricsFromBody).toList();
      late Map<String, dynamic> seventh;
      for (final body in acceptedBodies.skip(2)) {
        final response = await api.createScan(user.token, body);
        expect(response.json['accepted'], isTrue);
        seventh = response.json;
      }
      expect(seventh['accepted'], isTrue);
      final expectedBaseline = engine.computeBaseline(metrics);
      final expectedScores =
          engine.computeZScores(metrics.last, expectedBaseline);
      expect((seventh['baseline'] as Map)['rednessMedian'],
          closeTo(expectedBaseline.rednessMedian, 1e-6));
      expect((seventh['scores'] as Map)['available'], isTrue);
      expectClose(
        (seventh['scores'] as Map)['rednessZ'],
        expectedScores.rednessZ,
      );
      final stored =
          await api.get('/v1/scans?accepted=false', token: user.token);
      expect(stored.json['count'], 1);
      expect((stored.json['scans'] as List).single['id'], drifted.json['id']);
    });
  });

  group('rolling baseline', () {
    test('scores only after seven accepted scans and keeps a 14-scan window',
        () async {
      final user = await api.registerUser();
      final scans = <Map<String, dynamic>>[];
      final metrics = <engine.ScanMetrics>[];
      for (var i = 0; i < 15; i++) {
        final day = today.subtract(Duration(days: 14 - i));
        final body = scanBody(
          takenAt: isoAt(day, hour: 9, minute: i),
          redness: 10 + i * 0.1,
          leftRedness: 10.5 + i * 0.05,
          rightRedness: 9.5 - i * 0.02,
          shine: 0.2 + i * 0.002,
          quality: qualityPayload(stats: colorStats(meanA: 12 + i * 0.1)),
        );
        scans.add(body);
        metrics.add(metricsFromBody(body));
      }

      for (var i = 0; i < scans.length; i++) {
        final response = await api.createScan(user.token, scans[i]);
        expect(response.status, 201);
        expect(response.json['accepted'], isTrue);
        final scores = response.json['scores'] as Map;
        final count = i + 1;
        final anchor = (response.json['quality'] as Map)['anchorCheck'];
        if (i == 0) {
          expect(anchor, isNull);
        } else {
          expect(anchor, isA<Map>());
          expect((anchor as Map)['compared'], isTrue);
          expect(anchor['passed'], isTrue);
          expectClose((anchor['deltas'] as Map)['meanA'], i * 0.1);
        }
        if (count < 7) {
          expect(scores['available'], isFalse, reason: 'scan ${i + 1}');
          expect(scores['rednessZ'], isNull);
          expect(response.json['baseline'], isNull);
        } else {
          final windowStart = math.max(0, count - 14);
          final window = metrics.sublist(windowStart, count);
          expect(window.length, math.min(count, 14));
          final baseline = engine.computeBaseline(window);
          final zScores = engine.computeZScores(window.last, baseline);
          final storedBaseline = response.json['baseline'] as Map;
          expect(
            storedBaseline['rednessMedian'],
            closeTo(baseline.rednessMedian, 1e-6),
            reason: 'redness median scan ${i + 1}',
          );
          expect(
            storedBaseline['rednessMad'],
            closeTo(baseline.rednessMad, 1e-6),
            reason: 'redness mad scan ${i + 1}',
          );
          expect(
            storedBaseline['shineMedian'],
            closeTo(baseline.shineMedian, 1e-6),
            reason: 'shine median scan ${i + 1}',
          );
          expect(
            storedBaseline['shineMad'],
            closeTo(baseline.shineMad, 1e-6),
            reason: 'shine mad scan ${i + 1}',
          );
          expect(scores['available'], isTrue);
          expectClose(scores['rednessZ'], zScores.rednessZ);
          expectClose(scores['shineZ'], zScores.shineZ);
          expect(
            scores['zonesAboveRedness'],
            zScores.zonesAboveRedness,
          );
          final byZone = scores['rednessZByZone'] as Map;
          for (final entry in zScores.rednessZByZone.entries) {
            expectClose(byZone[entry.key], entry.value);
          }
        }
      }
      final list = await api.get('/v1/scans?limit=20', token: user.token);
      expect(list.status, 200);
      expect(list.json['count'], 15);
      final firstListed = (list.json['scans'] as List).first as Map;
      expect(firstListed['takenAt'], isoAt(today, hour: 9, minute: 14));
    });

    test('lists with date, accepted, limit and offset filters', () async {
      final user = await api.registerUser();
      final dates = [
        today.subtract(const Duration(days: 3)),
        today.subtract(const Duration(days: 2)),
        today.subtract(const Duration(days: 1)),
      ];
      for (var i = 0; i < dates.length; i++) {
        final body = scanBody(
          takenAt: isoAt(dates[i]),
          quality: qualityPayload(
            lightingOk: i != 1,
          ),
        );
        final response = await api.createScan(user.token, body);
        expect(response.json['accepted'], i != 1);
      }
      final accepted =
          await api.get('/v1/scans?accepted=true', token: user.token);
      expect(accepted.json['count'], 2);
      expect(
        (accepted.json['scans'] as List)
            .map((scan) => (scan as Map)['accepted'])
            .every((value) => value == true),
        isTrue,
      );
      final rejected =
          await api.get('/v1/scans?accepted=false', token: user.token);
      expect(rejected.json['count'], 1);
      final ranged = await api.get(
        '/v1/scans?from=${ymd(dates[0])}&to=${ymd(dates[1])}',
        token: user.token,
      );
      expect(ranged.json['count'], 2);
      expect(
        (ranged.json['scans'] as List)
            .map((scan) => (scan as Map)['takenOn'])
            .toList(),
        [ymd(dates[1]), ymd(dates[0])],
      );
      final paged =
          await api.get('/v1/scans?limit=1&offset=1', token: user.token);
      expect(paged.json['count'], 1);
      expect(
        (paged.json['scans'] as List).single['takenOn'],
        ymd(dates[1]),
      );
      expect((await api.get('/v1/scans?offset=-1', token: user.token)).status,
          400);
    });
  });
}
