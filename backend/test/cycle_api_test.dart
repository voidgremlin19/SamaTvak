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

  group('cycle status', () {
    test('reports learning state without a logged period', () async {
      final user = await api.registerUser();
      final response = await api.get('/v1/cycle', token: user.token);
      expect(response.status, 200);
      final json = response.json;
      expect(json['cycleDay'], isNull);
      expect(json['cycleLength'], isNull);
      expect(json['phase'], 'unknown');
      expect(json['confidence'], 'low');
      expect(json['daysUntilPredictedPeriod'], isNull);
      expect(json['isLate'], isFalse);
      expect(json['isLearning'], isTrue);
      expect(json['label'], contains('Log your last period'));
      expect(json['effectiveCycleLength'], 28);
      expect(json['nextPredictedStart'], isNull);
      expect(json['nextPredictedEnd'], isNull);
      expect(json['loggedPeriodStarts'], isEmpty);
    });

    test('places a day on a seeded cycle and reports high confidence',
        () async {
      final starts = [
        today.subtract(const Duration(days: 60)),
        today.subtract(const Duration(days: 32)),
        today.subtract(const Duration(days: 4)),
      ];
      final user = await api.registerUser(extra: {
        'periodStarts': starts.map(ymd).toList(),
      });
      final response = await api.get('/v1/cycle', token: user.token);
      final json = response.json;
      expect(json['cycleDay'], 5);
      expect(json['cycleLength'], 28);
      expect(json['phase'], 'menstrual');
      expect(json['confidence'], 'high');
      expect(json['daysUntilPredictedPeriod'], 23);
      expect(json['isLate'], isFalse);
      expect(json['isLearning'], isFalse);
      expect(json['effectiveCycleLength'], 28);
      expect(
        json['nextPredictedStart'],
        ymd(starts.last.add(const Duration(days: 28))),
      );
      expect(
        json['nextPredictedEnd'],
        ymd(starts.last.add(const Duration(days: 32))),
      );
      expect(json['loggedPeriodStarts'], starts.map(ymd).toList());
      expect(json['label'], 'Day 5 of ~28 (period, high confidence)');
    });

    test('uses the average of the last three observed cycle lengths', () async {
      final starts = [
        today.subtract(const Duration(days: 100)),
        today.subtract(const Duration(days: 70)),
        today.subtract(const Duration(days: 40)),
        today.subtract(const Duration(days: 12)),
      ];
      final user = await api.registerUser(extra: {
        'cycleLength': 28,
        'periodLength': 5,
        'periodStarts': starts.map(ymd).toList(),
      });
      final response = await api.get('/v1/cycle', token: user.token);
      final json = response.json;
      expect(json['cycleLength'], 29);
      expect(json['cycleDay'], 13);
      expect(json['confidence'], 'high');
      expect(json['phase'], 'follicular');
      expect(json['daysUntilPredictedPeriod'], 16);
      expect(json['effectiveCycleLength'], 29);
      expect(
        json['nextPredictedStart'],
        ymd(starts.last.add(const Duration(days: 29))),
      );
    });

    test('marks cycles late after seven days and downgrades confidence',
        () async {
      final user = await api.registerUser(extra: {
        'periodStarts': [ymd(today.subtract(const Duration(days: 40)))],
      });
      final response = await api.get('/v1/cycle', token: user.token);
      final json = response.json;
      expect(json['cycleDay'], 41);
      expect(json['cycleLength'], 28);
      expect(json['daysUntilPredictedPeriod'], -13);
      expect(json['isLate'], isTrue);
      expect(json['confidence'], 'low');
      expect(json['phase'], 'luteal');
      expect(json['label'], contains(', period late'));
    });

    test('returns unknown before the first logged start on a historical date',
        () async {
      final user = await api.registerUser(extra: {
        'periodStarts': [ymd(today.subtract(const Duration(days: 5)))],
      });
      final historical = today.subtract(const Duration(days: 10));
      final response =
          await api.get('/v1/cycle?date=${ymd(historical)}', token: user.token);
      expect(response.status, 200);
      final json = response.json;
      expect(json['cycleDay'], isNull);
      expect(json['cycleLength'], isNull);
      expect(json['phase'], 'unknown');
      expect(json['confidence'], 'low');
      expect(json['daysUntilPredictedPeriod'], isNull);
      expect(json['isLate'], isFalse);
      expect(json['isLearning'], isTrue);
    });

    test('hormonal contraception switches to scan-only mode', () async {
      final user = await api.registerUser(extra: {
        'hormonalContraception': true,
        'periodStarts': [ymd(today.subtract(const Duration(days: 10)))],
      });
      final cycle = await api.get('/v1/cycle', token: user.token);
      expect(cycle.json['cycleDay'], isNull);
      expect(cycle.json['cycleLength'], isNull);
      expect(cycle.json['phase'], 'unknown');
      expect(cycle.json['daysUntilPredictedPeriod'], isNull);
      expect(cycle.json['isLate'], isFalse);
      expect(cycle.json['effectiveCycleLength'], isNull);
      expect(cycle.json['nextPredictedStart'], isNull);
      expect(cycle.json['label'], contains('Scan-only mode'));

      final periods = await api.get('/v1/periods', token: user.token);
      expect(periods.json['predictedStarts'], isEmpty);
      expect(periods.json['effectiveCycleLength'], isNull);
      expect(periods.json['hormonalContraception'], isTrue);
    });

    test('rejects malformed date query and invalid calendar month', () async {
      final user = await api.registerUser();
      final badDate =
          await api.get('/v1/cycle?date=2026-02-30', token: user.token);
      expect(badDate.status, 400);
      expect(badDate.error['code'], 'validation_error');

      final badMonth =
          await api.get('/v1/calendar?year=2026&month=13', token: user.token);
      expect(badMonth.status, 400);
      final badYear =
          await api.get('/v1/calendar?year=1800&month=1', token: user.token);
      expect(badYear.status, 400);
      final nonNumeric =
          await api.get('/v1/calendar?year=abc&month=1', token: user.token);
      expect(nonNumeric.status, 400);
    });
  });

  group('period starts and predictions', () {
    test('predicts future starts every effective cycle length', () async {
      final user = await api.registerUser(extra: {
        'periodStarts': [
          ymd(today.subtract(const Duration(days: 30))),
          ymd(today.subtract(const Duration(days: 2))),
        ],
      });
      final response = await api.get('/v1/periods', token: user.token);
      expect(response.status, 200);
      final json = response.json;
      expect(json['effectiveCycleLength'], 28);
      expect(json['periodLength'], 5);
      expect(json['hormonalContraception'], isFalse);
      final predicted = (json['predictedStarts'] as List).cast<String>();
      expect(predicted, isNotEmpty);
      expect(predicted.first, ymd(today.add(const Duration(days: 26))));
      expect(predicted.length, greaterThan(1));
      expect(
        predicted.last.compareTo(ymd(today.add(const Duration(days: 400)))),
        lessThanOrEqualTo(0),
      );
      for (var i = 1; i < predicted.length; i++) {
        final previous = parseDateOnly(predicted[i - 1], 'previous');
        final current = parseDateOnly(predicted[i], 'current');
        expect(current.difference(previous).inDays, 28);
      }
    });

    test('adds, deduplicates, validates and deletes period starts', () async {
      final user = await api.registerUser();
      final startedOn = today.subtract(const Duration(days: 7));
      final created = await api.post('/v1/periods', token: user.token, body: {
        'startedOn': ymd(startedOn),
        'source': 'seed',
      });
      expect(created.status, 201);
      expect(created.json['created'], isTrue);
      final period = Map<String, dynamic>.from(created.json['period'] as Map);
      expect(period['startedOn'], ymd(startedOn));
      expect(period['source'], 'seed');
      expect(period['id'], startsWith('ps-'));

      final repeated = await api.post('/v1/periods', token: user.token, body: {
        'startedOn': ymd(startedOn),
        'source': 'user',
      });
      expect(repeated.status, 200);
      expect(repeated.json['created'], isFalse);
      final repeatedPeriod = repeated.json['period'] as Map;
      expect(repeatedPeriod['id'], period['id']);
      expect(repeatedPeriod['source'], 'seed');

      final invalidBodies = <Object?>[
        {'startedOn': ymd(today.add(const Duration(days: 1)))},
        {'startedOn': '2026-02-30'},
        {'startedOn': 'not-a-date'},
        {'startedOn': '1899-12-31'},
        {'startedOn': ymd(startedOn), 'source': 'manual'},
        {'source': 'user'},
      ];
      for (final body in invalidBodies) {
        final response =
            await api.post('/v1/periods', token: user.token, body: body);
        expect(response.status, 400, reason: '$body -> ${response.text}');
        expect(response.error['code'], 'validation_error');
      }

      final list = await api.get('/v1/periods', token: user.token);
      expect((list.json['starts'] as List), hasLength(1));

      final deleted =
          await api.delete('/v1/periods/${period['id']}', token: user.token);
      expect(deleted.status, 204);
      final secondDelete =
          await api.delete('/v1/periods/${period['id']}', token: user.token);
      expect(secondDelete.status, 404);
      final missing = await api.get('/v1/periods', token: user.token);
      expect(missing.json['starts'], isEmpty);
    });
  });

  group('calendar', () {
    test('marks logged period days and cycle phase windows', () async {
      final start = DateTime(today.year, today.month, 1);
      final user = await api.registerUser(extra: {
        'periodLength': 5,
        'periodStarts': [
          ymd(start.subtract(const Duration(days: 56))),
          ymd(start.subtract(const Duration(days: 28))),
          ymd(start),
        ],
      });
      final response = await api.get(
        '/v1/calendar?year=${start.year}&month=${start.month}',
        token: user.token,
      );
      expect(response.status, 200);
      final json = response.json;
      expect(json['year'], start.year);
      expect(json['month'], start.month);
      expect(json['effectiveCycleLength'], 28);
      expect(json['periodLength'], 5);
      expect(json['loggedStarts'], [
        ymd(start.subtract(const Duration(days: 56))),
        ymd(start.subtract(const Duration(days: 28))),
        ymd(start),
      ]);
      final days = (json['days'] as List).cast<Map>();
      expect(days, hasLength(DateTime(start.year, start.month + 1, 0).day));

      Map<String, dynamic> day(int number) =>
          Map<String, dynamic>.from(days[number - 1]);

      for (var number = 1; number <= 5; number++) {
        expect(day(number)['isLoggedPeriod'], isTrue);
        expect(day(number)['cycleDay'], number);
        expect(day(number)['phase'], 'menstrual');
      }
      expect(day(6)['isLoggedPeriod'], isFalse);
      expect(day(6)['cycleDay'], 6);
      expect(day(6)['phase'], 'follicular');
      expect(day(13)['phase'], 'follicular');
      expect(day(14)['phase'], 'ovulatory');
      expect(day(15)['phase'], 'ovulatory');
      expect(day(16)['phase'], 'ovulatory');
      expect(day(17)['phase'], 'luteal');
      expect(day(1)['isToday'], start == today);
      expect(day(DateTime.now().day)['isToday'], isTrue);

      final periods = await api.get('/v1/periods', token: user.token);
      final predicted =
          (periods.json['predictedStarts'] as List).cast<String>();
      expect(predicted, isNotEmpty);
      for (var offset = 0; offset < 5; offset++) {
        final date = parseDateOnly(predicted.first, 'predicted')
            .add(Duration(days: offset));
        final calendar = await api.get(
          '/v1/calendar?year=${date.year}&month=${date.month}',
          token: user.token,
        );
        final matching = (calendar.json['days'] as List)
            .cast<Map>()
            .firstWhere((entry) => entry['date'] == ymd(date));
        expect(matching['isPredictedPeriod'], isTrue, reason: ymd(date));
      }
    });

    test('calendar hides hormonal predictions and uses null cycle fields',
        () async {
      final start = DateTime(today.year, today.month, 1);
      final user = await api.registerUser(extra: {
        'hormonalContraception': true,
        'periodStarts': [ymd(start)],
      });
      final response = await api.get(
        '/v1/calendar?year=${start.year}&month=${start.month}',
        token: user.token,
      );
      expect(response.status, 200);
      final days = (response.json['days'] as List).cast<Map>();
      expect(days.every((day) => day['cycleDay'] == null), isTrue);
      expect(days.every((day) => day['phase'] == 'unknown'), isTrue);
      expect(
        days.every((day) => day['isPredictedPeriod'] == false),
        isTrue,
      );
      expect(days.first['isLoggedPeriod'], isTrue);
      expect(days[1]['isLoggedPeriod'], isTrue);
    });
  });
}
