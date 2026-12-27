import 'package:ritu_engine/ritu_engine.dart';
import 'package:test/test.dart';

void main() {
  group('rgbToLab', () {
    test('white is near L=100,a=0,b=0', () {
      final lab = rgbToLab(255, 255, 255);
      expect(lab[0], closeTo(100, 1));
      expect(lab[1], closeTo(0, 1));
      expect(lab[2], closeTo(0, 1));
    });
    test('red has positive a*', () {
      final lab = rgbToLab(220, 40, 40);
      expect(lab[1], greaterThan(20));
    });
  });

  group('isShinyPixel', () {
    test('bright grey is shiny', () {
      expect(isShinyPixel(240, 240, 240), isTrue);
    });
    test('dark skin pixel not shiny by default', () {
      expect(isShinyPixel(120, 80, 70), isFalse);
    });
  });

  group('baseline and z-scores', () {
    test('z-score relative to own baseline, not population', () {
      final baselineScans = List.generate(10, (i) {
        return ScanMetrics(
          tZone: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.05),
          leftCheek:
              const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
          rightCheek:
              const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
          takenAt: DateTime(2026, 1, i + 1),
        );
      });
      final base = computeBaseline(baselineScans);
      // same as baseline => ~0
      final calm = ScanMetrics(
        tZone: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.05),
        leftCheek: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
        rightCheek: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
        takenAt: DateTime(2026, 1, 20),
      );
      final zCalm = computeZScores(calm, base);
      expect(zCalm.rednessZ.abs(), lessThan(0.5));

      // higher redness relative to self
      final flared = ScanMetrics(
        tZone: const ZoneMetric(rednessAStarMean: 14, shineFraction: 0.05),
        leftCheek: const ZoneMetric(rednessAStarMean: 14, shineFraction: 0.02),
        rightCheek: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
        takenAt: DateTime(2026, 1, 21),
      );
      // with flat baseline MAD falls back; give it a real baseline
      final variedBase = [
        ...baselineScans,
        ScanMetrics(
          tZone: const ZoneMetric(rednessAStarMean: 11, shineFraction: 0.06),
          leftCheek: const ZoneMetric(rednessAStarMean: 9, shineFraction: 0.02),
          rightCheek:
              const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
          takenAt: DateTime(2026, 1, 11),
        ),
      ];
      final base2 = computeBaseline(variedBase);
      final zFlared = computeZScores(flared, base2);
      expect(zFlared.rednessZ, greaterThan(0));
    });
  });

  group('robustZ floors', () {
    test('uses a floor when MAD is flat instead of returning a sign only', () {
      expect(robustZ(3, 1, 0, floor: 1), closeTo(2, 1e-9));
      expect(robustZ(1, 1, 0, floor: 1), 0);
      expect(robustZ(0.5, 1, 0, floor: 1), closeTo(-0.5, 1e-9));
    });

    test('baseline and z-scores use metric-specific floors', () {
      final base = computeBaseline(List.generate(
        7,
        (i) => ScanMetrics(
          tZone: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.05),
          leftCheek:
              const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
          rightCheek:
              const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
          takenAt: DateTime(2026, 1, i + 1),
        ),
      ));
      final flared = ScanMetrics(
        tZone: const ZoneMetric(rednessAStarMean: 11, shineFraction: 0.06),
        leftCheek: const ZoneMetric(rednessAStarMean: 12, shineFraction: 0.02),
        rightCheek: const ZoneMetric(rednessAStarMean: 10, shineFraction: 0.02),
        takenAt: DateTime(2026, 1, 9),
      );
      final z = computeZScores(flared, base);
      expect(z.rednessZByZone['t_zone'], closeTo(1.0, 1e-9));
      expect(z.rednessZByZone['left_cheek'], closeTo(2.0, 1e-9));
      expect(z.rednessZ, closeTo(2.0, 1e-9));
      expect(z.shineZ, closeTo(1.0, 1e-9));
      expect(z.zonesAboveRedness, 2);
    });
  });
}
