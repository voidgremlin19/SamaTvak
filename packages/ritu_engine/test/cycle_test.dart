import 'package:ritu_engine/ritu_engine.dart';
import 'package:test/test.dart';

void main() {
  group('averageCycleLength', () {
    test('returns null for <2 starts', () {
      expect(averageCycleLength([]), null);
      expect(averageCycleLength([DateTime(2026, 1, 1)]), null);
    });
    test('averages last 3 diffs', () {
      final starts = [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 29), // 28
        DateTime(2026, 2, 28), // 30
        DateTime(2026, 3, 28), // 28
      ];
      expect(averageCycleLength(starts), 29); // (28+30+28)/3=28.66 -> 29
    });
  });

  group('cycleConfidence', () {
    test('low when <3 starts', () {
      expect(cycleConfidence([DateTime(2026, 1, 1), DateTime(2026, 1, 29)]),
          CycleConfidence.low);
    });
    test('high when spread <=3', () {
      final starts = [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 29),
        DateTime(2026, 2, 26),
        DateTime(2026, 3, 26),
      ];
      expect(cycleConfidence(starts), CycleConfidence.high);
    });
    test('low when spread >7', () {
      final starts = [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 25),
        DateTime(2026, 3, 5), // 39 days
        DateTime(2026, 3, 30),
      ];
      expect(cycleConfidence(starts), CycleConfidence.low);
    });
  });

  group('phaseForDay', () {
    test('L=28 gives ovulation ~day 15', () {
      expect(phaseForDay(day: 1, cycleLength: 28), CyclePhase.menstrual);
      expect(phaseForDay(day: 10, cycleLength: 28), CyclePhase.follicular);
      expect(phaseForDay(day: 15, cycleLength: 28), CyclePhase.ovulatory);
      expect(phaseForDay(day: 20, cycleLength: 28), CyclePhase.luteal);
    });
    test('L=32 gives ovulation ~day 19 (not 14)', () {
      expect(phaseForDay(day: 14, cycleLength: 32), CyclePhase.follicular);
      expect(phaseForDay(day: 17, cycleLength: 32), CyclePhase.follicular);
      expect(phaseForDay(day: 18, cycleLength: 32), CyclePhase.ovulatory);
      expect(phaseForDay(day: 19, cycleLength: 32), CyclePhase.ovulatory);
      expect(phaseForDay(day: 20, cycleLength: 32), CyclePhase.ovulatory);
      expect(phaseForDay(day: 21, cycleLength: 32), CyclePhase.luteal);
    });
    test('phase windows follow the Ritu plan', () {
      expect(phaseForDay(day: 5, cycleLength: 28), CyclePhase.menstrual);
      expect(phaseForDay(day: 6, cycleLength: 28), CyclePhase.follicular);
      expect(phaseForDay(day: 13, cycleLength: 28), CyclePhase.follicular);
      expect(phaseForDay(day: 14, cycleLength: 28), CyclePhase.ovulatory);
      expect(phaseForDay(day: 16, cycleLength: 28), CyclePhase.ovulatory);
      expect(phaseForDay(day: 17, cycleLength: 28), CyclePhase.luteal);
      expect(phaseForDay(day: 35, cycleLength: 28), CyclePhase.luteal);
    });
  });

  group('computeCycleStatus', () {
    test('hormonal contraception => scan-only mode', () {
      final s = computeCycleStatus(
        config: CycleConfig(
            periodStarts: [DateTime(2026, 1, 1)], hormonalContraception: true),
        onDate: DateTime(2026, 1, 10),
      );
      expect(s.phase, CyclePhase.unknown);
      expect(s.cycleDay, null);
    });

    test('no cycle day before the first logged start', () {
      final s = computeCycleStatus(
        config: CycleConfig(periodStarts: [DateTime(2026, 3, 1)]),
        onDate: DateTime(2026, 2, 28),
      );
      expect(s.cycleDay, null);
      expect(s.phase, CyclePhase.unknown);
      expect(s.confidence, CycleConfidence.low);
      expect(s.daysUntilPredictedPeriod, null);
    });

    test('marks a period late after 7 days past predicted length', () {
      final starts = [DateTime(2026, 1, 1), DateTime(2026, 1, 29)];
      final onTime = computeCycleStatus(
        config: CycleConfig(periodStarts: starts),
        onDate: DateTime(2026, 2, 25), // day 28 of 28
      );
      expect(onTime.daysUntilPredictedPeriod, 0);
      expect(onTime.isLate, isFalse);

      final late = computeCycleStatus(
        config: CycleConfig(periodStarts: starts),
        onDate: DateTime(2026, 3, 9), // day 40 of 28
      );
      expect(late.cycleDay, 40);
      expect(late.daysUntilPredictedPeriod, -12);
      expect(late.isLate, isTrue);
      expect(late.confidence, CycleConfidence.low);
    });

    test('computes day and phase', () {
      final s = computeCycleStatus(
        config: CycleConfig(periodStarts: [
          DateTime(2026, 1, 1),
          DateTime(2026, 1, 29),
          DateTime(2026, 2, 26),
        ]),
        onDate: DateTime(2026, 3, 5), // 7 days after Feb 26 start = day 8? wait
      );
      // last start on/before Mar 5 is Feb 26. day = Mar5-Feb26 = 7 days diff +1 = 8
      expect(s.cycleDay, 8);
      expect(s.phase, CyclePhase.follicular);
      expect(s.cycleLength, isNotNull);
      expect(s.label, contains('(follicular, high confidence)'));
    });

    test('interpolates the menstrual phase name in the status label', () {
      final s = computeCycleStatus(
        config: CycleConfig(periodStarts: [DateTime(2026, 2, 26)]),
        onDate: DateTime(2026, 3, 2),
      );
      expect(s.cycleDay, 5);
      expect(s.phase, CyclePhase.menstrual);
      expect(s.label, contains('(period, low confidence)'));
    });
  });
}
