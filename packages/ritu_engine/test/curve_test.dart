import 'package:ritu_engine/ritu_engine.dart';
import 'package:test/test.dart';

void main() {
  group('personal curve', () {
    test('not ready until 2 cycles with enough scans', () {
      final points = List.generate(
          12,
          (i) => CycleScanPoint(
                cycleIndex: 0,
                cycleDay: i + 1,
                cycleLength: 28,
                rednessZ: 0,
                shineZ: 0,
              ));
      final curve = buildPersonalCurve(points);
      expect(curve.ready, isFalse);
    });

    test('finds flare warning day from own curve', () {
      final points = <CycleScanPoint>[];
      for (final cycle in [0, 1]) {
        for (var day = 15; day <= 28; day++) {
          final off = 28 - day;
          final flare = off <= 4 && off >= 2; // D-4..D-2
          points.add(CycleScanPoint(
            cycleIndex: cycle,
            cycleDay: day,
            cycleLength: 28,
            rednessZ: flare ? 1.4 : 0.1,
            shineZ: flare ? 1.2 : 0.1,
          ));
        }
      }
      final curve = buildPersonalCurve(points);
      expect(curve.ready, isTrue);
      final warning = computeFlareWarning(curve);
      expect(warning.warnDaysBeforePeriod, 6); // earliest flare D-4 => warn D-6
      expect(shouldWarnToday(daysUntilPredictedPeriod: 6, warning: warning),
          isTrue);
      expect(shouldWarnToday(daysUntilPredictedPeriod: 5, warning: warning),
          isFalse);
    });
  });
}
