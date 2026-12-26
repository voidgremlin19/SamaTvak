import 'package:ritu_engine/ritu_engine.dart';
import 'package:test/test.dart';

void main() {
  group('evaluateRules', () {
    final today = DateTime(2026, 12, 14);
    final luteal = computeCycleStatus(
      config: CycleConfig(periodStarts: [
        DateTime(2026, 10, 1),
        DateTime(2026, 11, 2),
        DateTime(2026, 12, 4),
      ]),
      onDate: DateTime(2026, 12, 30), // day 27 of ~32
    );

    test('pauses actives when redness high in 2 zones', () {
      final recs = evaluateRules(RuleContext(
        cycle: luteal,
        scores: const ScanZScores(
          rednessZ: 1.8,
          shineZ: 0.2,
          rednessZByZone: {
            't_zone': 0.2,
            'left_cheek': 1.6,
            'right_cheek': 1.8
          },
          zonesAboveRedness: 2,
        ),
        products: const [
          Product(
              id: 'r',
              name: 'Retinoid',
              productClass: 'retinoid',
              isActive: true),
          Product(id: 'c', name: 'Cleanser', productClass: 'cleanser'),
        ],
        today: today,
        inFlareWindow: false,
      ));
      expect(recs.first.action, ActionKind.pause);
      expect(recs.first.reasonCode, 'high_redness');
      expect(recs.last.action, ActionKind.use_);
      expect(recs.last.reasonCode, 'high_redness_barrier');
    });

    test('one-change guard pauses other active', () {
      final recs = evaluateRules(RuleContext(
        cycle: luteal,
        scores: const ScanZScores(
          rednessZ: 0.1,
          shineZ: 0.1,
          rednessZByZone: {
            't_zone': 0.1,
            'left_cheek': 0.1,
            'right_cheek': 0.1
          },
          zonesAboveRedness: 0,
        ),
        products: [
          Product(
              id: 'r',
              name: 'Retinoid',
              productClass: 'retinoid',
              isActive: true,
              startedOn: DateTime(2026, 12, 10)),
          Product(
              id: 'b',
              name: 'BHA',
              productClass: 'bha',
              isActive: true,
              startedOn: DateTime(2026, 10, 1)),
        ],
        today: today,
        inFlareWindow: false,
      ));
      expect(recs[0].reasonCode, 'new_active_hold');
      expect(recs[1].action, ActionKind.pause);
      expect(recs[1].reasonCode, 'one_change_guard');
    });

    test('flare window + shine suggests BHA and swap heavy cream', () {
      final recs = evaluateRules(RuleContext(
        cycle: luteal,
        scores: const ScanZScores(
          rednessZ: 0.2,
          shineZ: 1.4,
          rednessZByZone: {
            't_zone': 0.2,
            'left_cheek': 0.2,
            'right_cheek': 0.2
          },
          zonesAboveRedness: 0,
        ),
        products: const [
          Product(id: 'bha', name: 'BHA', productClass: 'bha', isActive: true),
          Product(
              id: 'm', name: 'Heavy cream', productClass: 'heavy_moisturizer'),
        ],
        today: today,
        inFlareWindow: true,
      ));
      expect(recs[0].action, ActionKind.use_);
      expect(recs[0].reasonCode, 'flare_window_bha');
      expect(recs[1].action, ActionKind.swap);
    });
  });
}
