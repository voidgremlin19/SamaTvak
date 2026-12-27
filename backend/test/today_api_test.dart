import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:test/test.dart';

import 'support.dart';

String ymd(DateTime value) => formatDateOnly(value);

Map<String, dynamic> planByName(Map<String, dynamic> today) {
  final plan = (today['plan'] as List).cast<Map>();
  return {
    for (final item in plan)
      item['productName'] as String: Map<String, dynamic>.from(item),
  };
}

Future<void> addScans(
  ApiClient api,
  String token,
  List<Map<String, dynamic>> bodies,
) async {
  for (final body in bodies) {
    final response = await api.createScan(token, body);
    if (response.status != 201) {
      throw StateError('scan failed: ${response.status} ${response.text}');
    }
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

  test('breakout week maps to the documented manual day offsets', () {
    expect(breakoutDayOffset('before_period'), 5);
    expect(breakoutDayOffset('during'), 0);
    expect(breakoutDayOffset('ovulation'), 13);
    expect(breakoutDayOffset('none'), isNull);
  });

  group('today plan', () {
    test('returns cycle, log, plan and persisted calls without scans',
        () async {
      final starts = [
        today.subtract(const Duration(days: 60)),
        today.subtract(const Duration(days: 32)),
        today.subtract(const Duration(days: 4)),
      ];
      final user = await api.registerUser(extra: {
        'periodStarts': starts.map(ymd).toList(),
        'products': [
          {
            'name': 'Tretinoin',
            'productClass': 'retinoid',
            'actives': 'Tretinoin 0.05%',
            'isActive': true,
            'startedOn': ymd(today.subtract(const Duration(days: 30))),
          },
          {
            'name': 'Moisturizer',
            'productClass': 'moisturizer',
          },
        ],
      });
      final logged = await api.post('/v1/logs', token: user.token, body: {
        'loggedOn': ymd(today),
        'kind': 'stress',
        'note': 'Busy day',
      });
      expect(logged.status, 201);

      final response = await api.get('/v1/today', token: user.token);
      expect(response.status, 200);
      final json = response.json;
      expect(json['date'], ymd(today));
      final cycle = json['cycle'] as Map;
      expect(cycle['cycleDay'], 5);
      expect(cycle['cycleLength'], 28);
      expect(cycle['phase'], 'menstrual');
      expect(cycle['confidence'], 'high');
      expect(cycle['daysUntilPredictedPeriod'], 23);
      expect(json['scan'], isNull);
      expect(json['scanIsToday'], isFalse);
      expect(json['scores'], isNull);
      expect(json['phraseSource'], 'fallback');
      expect((json['log'] as Map)['kind'], 'stress');
      expect((json['log'] as Map)['note'], 'Busy day');
      expect(json['inFlareWindow'], isFalse);
      expect(json['warnToday'], isFalse);
      final warning = json['flareWarning'] as Map;
      expect(warning['shouldWarn'], isFalse);
      expect(warning['warnToday'], isFalse);
      expect(warning['warnDaysBeforePeriod'], isNull);
      expect(warning['inWindow'], isFalse);
      final curve = json['curve'] as Map;
      expect(curve['ready'], isFalse);
      expect(curve['status'], 'No scans yet.');
      expect(curve['flareOffset'], isNull);
      expect(curve['scoredScans'], 0);
      expect(curve['manualBreakoutDayOffset'], isNull);
      expect(curve['breakoutWeek'], 'none');
      expect(curve['window'], isNull);
      expect((curve['cycles'] as List), hasLength(3));
      final safety = json['safety'] as Map;
      expect(safety['persistentHighRedness14Days'], isFalse);
      expect(safety['seeDoctor'], isFalse);
      expect(safety['message'], isNull);

      final byName = planByName(json);
      expect(byName.keys, containsAll(['Tretinoin', 'Moisturizer']));
      expect(byName['Tretinoin']!['action'], 'use');
      expect(byName['Tretinoin']!['reasonCode'], 'default');
      expect(
        byName['Tretinoin']!['line'],
        'Tretinoin: no strong signal today; follow your normal routine.',
      );
      expect(byName['Tretinoin']!['actives'], 'Tretinoin 0.05%');
      expect(byName['Moisturizer']!['action'], 'use');

      final calls = await api.get('/v1/calls', token: user.token);
      expect(calls.status, 200);
      expect(calls.json['count'], 2);
      for (final raw in calls.json['calls'] as List) {
        final call = raw as Map;
        expect(call['day'], ymd(today));
        expect(call['call'], 'use');
        expect((call['numbers'] as Map)['cycleDay'], 5);
        expect((call['numbers'] as Map)['phase'], 'menstrual');
      }

      final again = await api.get('/v1/today', token: user.token);
      expect(again.status, 200);
      final callsAgain = await api.get('/v1/calls', token: user.token);
      expect(callsAgain.json['count'], 2);

      final badDate =
          await api.get('/v1/today?date=2026-02-30', token: user.token);
      expect(badDate.status, 400);
      expect((await api.get('/v1/today')).status, 401);
    });

    test('uses the manual breakout week as a low-confidence seed warning',
        () async {
      final starts = [
        today.subtract(const Duration(days: 86)),
        today.subtract(const Duration(days: 58)),
        today.subtract(const Duration(days: 30)),
      ];
      final user = await api.registerUser(extra: {
        'breakoutWeek': 'before_period',
        'periodStarts': starts.map(ymd).toList(),
      });
      final queryDate = starts.last.add(const Duration(days: 20));
      expect(queryDate, today.subtract(const Duration(days: 10)));

      final response = await api.get(
        '/v1/today?date=${ymd(queryDate)}',
        token: user.token,
      );
      expect(response.status, 200);
      final json = response.json;
      expect(json['date'], ymd(queryDate));
      expect((json['cycle'] as Map)['cycleDay'], 21);
      expect((json['cycle'] as Map)['daysUntilPredictedPeriod'], 7);
      expect(json['inFlareWindow'], isTrue);
      expect(json['warnToday'], isTrue);
      final warning = json['flareWarning'] as Map;
      expect(warning['shouldWarn'], isTrue);
      expect(warning['warnToday'], isTrue);
      expect(warning['warnDaysBeforePeriod'], 7);
      expect(warning['flareStartDaysBeforePeriod'], 5);
      expect(warning['windowEndDaysBeforePeriod'], 3);
      expect(warning['confidence'], 'low');
      expect(warning['reason'], contains('reported breakout timing'));
      final curve = json['curve'] as Map;
      expect(curve['ready'], isFalse);
      expect(curve['manualBreakoutDayOffset'], 5);
      expect(curve['breakoutWeek'], 'before_period');
      expect(curve['window'], {
        'startDaysBeforePeriod': 7,
        'endDaysBeforePeriod': 3,
      });

      final outside = await api.get(
        '/v1/today?date=${ymd(queryDate.subtract(const Duration(days: 1)))}',
        token: user.token,
      );
      expect(outside.json['inFlareWindow'], isFalse);
      expect(outside.json['warnToday'], isFalse);
    });

    test('high redness pauses every active and keeps barrier care steady',
        () async {
      final starts = [
        today.subtract(const Duration(days: 76)),
        today.subtract(const Duration(days: 48)),
        today.subtract(const Duration(days: 20)),
      ];
      final user = await api.registerUser(extra: {
        'periodStarts': starts.map(ymd).toList(),
        'products': [
          {
            'name': 'Retinoid',
            'productClass': 'retinoid',
            'actives': 'Tretinoin',
            'isActive': true,
            'startedOn': ymd(today.subtract(const Duration(days: 30))),
          },
          {
            'name': 'BHA',
            'productClass': 'bha',
            'actives': 'Salicylic acid',
            'isActive': true,
            'startedOn': ymd(today.subtract(const Duration(days: 30))),
          },
          {
            'name': 'New Active',
            'productClass': 'retinoid',
            'isActive': true,
            'startedOn': ymd(today.subtract(const Duration(days: 5))),
          },
          {
            'name': 'Barrier Cream',
            'productClass': 'moisturizer',
            'isActive': false,
          },
        ],
      });
      final bodies = <Map<String, dynamic>>[];
      for (var i = 0; i < 7; i++) {
        bodies.add(scanBody(
          takenAt: isoAt(
            today.subtract(Duration(days: 7 - i)),
            hour: 9,
            minute: i,
          ),
          redness: 10,
          shine: 0.2,
        ));
      }
      bodies.add(scanBody(
        takenAt: isoAt(today, hour: 9, minute: 10),
        redness: 13,
        shine: 0.2,
      ));
      await addScans(api, user.token, bodies);

      final response = await api.get('/v1/today', token: user.token);
      expect(response.status, 200);
      final json = response.json;
      expect(json['scanIsToday'], isTrue);
      expect((json['scan'] as Map)['accepted'], isTrue);
      final scores = json['scores'] as Map;
      expect(scores['available'], isTrue);
      expect((scores['rednessZ'] as num).toDouble(), greaterThanOrEqualTo(1.5));
      expect((scores['shineZ'] as num).toDouble(), closeTo(0, 1e-6));
      expect((scores['zonesAboveRedness'] as int), greaterThanOrEqualTo(2));
      expect(json['inFlareWindow'], isFalse);

      final byName = planByName(json);
      for (final active in ['Retinoid', 'BHA', 'New Active']) {
        expect(byName[active]!['action'], 'pause', reason: active);
        expect(byName[active]!['reasonCode'], 'high_redness', reason: active);
        expect(byName[active]!['line'], contains('$active: pause tonight'));
      }
      expect(byName['Barrier Cream']!['action'], 'use');
      expect(byName['Barrier Cream']!['reasonCode'], 'high_redness_barrier');
      expect(
        byName['Barrier Cream']!['line'],
        contains('Barrier Cream: keep barrier care steady'),
      );

      final calls = await api.get('/v1/calls', token: user.token);
      expect(calls.json['count'], 4);
      final callsByProduct = {
        for (final raw in calls.json['calls'] as List)
          (raw as Map)['productName'] as String: raw,
      };
      expect(callsByProduct['Retinoid']!['call'], 'pause');
      expect(callsByProduct['Retinoid']!['reasonCode'], 'high_redness');
      expect(callsByProduct['Barrier Cream']!['call'], 'use');
    });

    test('calm follicular scores allow actives', () async {
      final starts = [
        today.subtract(const Duration(days: 62)),
        today.subtract(const Duration(days: 34)),
        today.subtract(const Duration(days: 6)),
      ];
      final user = await api.registerUser(extra: {
        'periodStarts': starts.map(ymd).toList(),
        'products': [
          {
            'name': 'Retinoid',
            'productClass': 'retinoid',
            'isActive': true,
            'startedOn': ymd(today.subtract(const Duration(days: 30))),
          },
          {
            'name': 'Cleanser',
            'productClass': 'cleanser',
          },
        ],
      });
      final bodies = <Map<String, dynamic>>[];
      for (var i = 0; i < 7; i++) {
        bodies.add(scanBody(
          takenAt: isoAt(today.subtract(Duration(days: 6 - i)), minute: i),
          redness: 10,
          shine: 0.2,
        ));
      }
      await addScans(api, user.token, bodies);

      final response = await api.get('/v1/today', token: user.token);
      expect(response.status, 200);
      expect((response.json['cycle'] as Map)['phase'], 'follicular');
      final scores = response.json['scores'] as Map;
      expect((scores['rednessZ'] as num).toDouble(), closeTo(0, 1e-6));
      expect((scores['shineZ'] as num).toDouble(), closeTo(0, 1e-6));
      final byName = planByName(response.json);
      expect(byName['Retinoid']!['action'], 'use');
      expect(byName['Retinoid']!['reasonCode'], 'follicular_allowed');
      expect(
        byName['Retinoid']!['line'],
        contains('use if your skin feels calm'),
      );
      expect(byName['Cleanser']!['action'], 'use');
      expect(byName['Cleanser']!['reasonCode'], 'default');
    });

    test('flare window reacts to shine with BHA and heavy moisturizer',
        () async {
      final starts = [
        today.subtract(const Duration(days: 76)),
        today.subtract(const Duration(days: 48)),
        today.subtract(const Duration(days: 20)),
      ];
      final user = await api.registerUser(extra: {
        'breakoutWeek': 'before_period',
        'periodStarts': starts.map(ymd).toList(),
        'products': [
          {
            'name': 'BHA',
            'productClass': 'bha',
            'isActive': true,
            'startedOn': ymd(today.subtract(const Duration(days: 30))),
          },
          {
            'name': 'Heavy Cream',
            'productClass': 'heavy_moisturizer',
          },
        ],
      });
      final bodies = <Map<String, dynamic>>[];
      for (var i = 0; i < 7; i++) {
        bodies.add(scanBody(
          takenAt: isoAt(
            today.subtract(Duration(days: 7 - i)),
            hour: 9,
            minute: i,
          ),
          redness: 10,
          shine: 0.2,
        ));
      }
      bodies.add(scanBody(
        takenAt: isoAt(today, hour: 9, minute: 10),
        redness: 10,
        shine: 0.25,
      ));
      await addScans(api, user.token, bodies);

      final response = await api.get('/v1/today', token: user.token);
      expect(response.status, 200);
      final json = response.json;
      expect(json['inFlareWindow'], isTrue);
      expect(json['warnToday'], isTrue);
      final scores = json['scores'] as Map;
      expect((scores['rednessZ'] as num).toDouble(), closeTo(0, 1e-6));
      expect((scores['shineZ'] as num).toDouble(), greaterThanOrEqualTo(1));
      final byName = planByName(json);
      expect(byName['BHA']!['action'], 'use');
      expect(byName['BHA']!['reasonCode'], 'flare_window_bha');
      expect(
        byName['BHA']!['line'],
        contains(
            'use tonight - shine is up and you are in your usual pre-flare window'),
      );
      expect(byName['Heavy Cream']!['action'], 'swap');
      expect(byName['Heavy Cream']!['reasonCode'], 'flare_window_swap_gel');
      expect(
        byName['Heavy Cream']!['line'],
        contains('swap for a lighter gel'),
      );
    });
  });

  group('phrase endpoint', () {
    test('requires auth and returns sanitized fallback lines on both paths',
        () async {
      final body = {
        'cycle': {
          'cycleDay': 21,
          'cycleLength': 28,
          'phase': 'luteal',
          'confidence': 'high',
        },
        'flare': {
          'inWindow': true,
          'warnToday': false,
          'flareOffset': 9,
          'confidence': 'high',
        },
        'calls': [
          {
            'productId': 'p-1',
            'productName': '<b>Retinoid\n</b>',
            'action': 'pause',
            'reasonCode': 'high_redness',
            'numbers': {'rednessZ': 2.1, 'zonesAboveRedness': 2},
          },
        ],
      };
      expect((await api.post('/v1/phrase', body: body)).status, 401);
      final user = await api.registerUser();
      final response =
          await api.post('/v1/phrase', token: user.token, body: body);
      expect(response.status, 200);
      expect(response.json['source'], 'fallback');
      final line = (response.json['lines'] as List).single as Map;
      expect(line['productId'], 'p-1');
      expect(line['action'], 'pause');
      expect(line['reasonCode'], 'high_redness');
      final text = line['text'] as String;
      expect(text, startsWith('bRetinoid /b: pause tonight'));
      expect(text.length, lessThanOrEqualTo(140));
      expect(text, isNot(contains('<')));
      expect(text, isNot(contains('\n')));

      final alias = await api.post('/phrase', token: user.token, body: {
        'calls': [
          {
            'productId': 'p-2',
            'productName': 'X' * 120,
            'action': 'use_',
            'reasonCode': 'default',
          },
        ],
      });
      expect(alias.status, 200);
      final aliasText = ((alias.json['lines'] as List).single as Map)['text'];
      expect((aliasText as String).length, lessThanOrEqualTo(140));
      expect(aliasText, startsWith('${'X' * 40}:'));
      expect(
        ((alias.json['lines'] as List).single as Map)['action'],
        'use',
      );
    });

    test('validates phrase payloads', () async {
      final user = await api.registerUser();
      final invalid = <Map<String, dynamic>>[
        {},
        {'calls': 'nope'},
        {
          'calls': [
            {
              'productId': 'p-1',
              'productName': 'X',
              'action': 'drop',
              'reasonCode': 'default',
            }
          ]
        },
        {
          'calls': [
            {
              'productId': 'p-1',
              'productName': 'X',
              'action': 'use',
              'reasonCode': 'has spaces',
            }
          ]
        },
        {
          'calls': [
            {
              'productId': 'p-1',
              'productName': 'X',
              'action': 'use',
              'reasonCode': 'default',
              'numbers': {
                'nested': {'not': 'allowed'}
              },
            }
          ]
        },
        {
          'cycle': {'phase': 'invalid'},
          'calls': const [],
        },
      ];
      for (final body in invalid) {
        final response =
            await api.post('/v1/phrase', token: user.token, body: body);
        expect(response.status, 400, reason: '$body -> ${response.text}');
        expect(response.error['code'], 'validation_error');
      }
      final empty = await api.post('/v1/phrase', token: user.token, body: {
        'calls': const [],
      });
      expect(empty.status, 200);
      expect(empty.json['lines'], isEmpty);
    });
  });
}
