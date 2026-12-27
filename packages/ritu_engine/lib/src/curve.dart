import 'dart:math' as math;

class CycleScanPoint {
  final int cycleIndex;
  final int cycleDay;
  final int cycleLength;
  final double rednessZ;
  final double shineZ;
  final double? zonesMeanRednessZ;
  const CycleScanPoint({
    required this.cycleIndex,
    required this.cycleDay,
    required this.cycleLength,
    required this.rednessZ,
    required this.shineZ,
    this.zonesMeanRednessZ,
  });

  int get daysUntilPeriod => cycleLength - cycleDay;

  double get combinedScore => (zonesMeanRednessZ ?? rednessZ) + shineZ;
}

class DayAggregate {
  final int dayOffset;
  final double meanRednessZ;
  final double meanShineZ;
  final int samples;
  const DayAggregate({
    required this.dayOffset,
    required this.meanRednessZ,
    required this.meanShineZ,
    required this.samples,
  });

  double get combinedMeanScore => meanRednessZ + meanShineZ;
}

class PersonalCurve {
  final List<DayAggregate> byDaysUntilPeriod;
  final bool ready;
  final String status;
  final int? flareOffset;
  final List<int?> cycleFlareOffsets;
  final int? cycleKcSpread;
  final String? flareConfidence;
  const PersonalCurve({
    required this.byDaysUntilPeriod,
    required this.ready,
    required this.status,
    this.flareOffset,
    this.cycleFlareOffsets = const [],
    this.cycleKcSpread,
    this.flareConfidence,
  });
}

class FlareWarning {
  final int? warnDaysBeforePeriod;
  final String reason;
  final int? windowEndDaysBeforePeriod;
  final int? flareStartDaysBeforePeriod;
  final String confidence;
  final int? cycleKcSpread;
  const FlareWarning({
    required this.warnDaysBeforePeriod,
    required this.reason,
    this.windowEndDaysBeforePeriod,
    this.flareStartDaysBeforePeriod,
    this.confidence = 'low',
    this.cycleKcSpread,
  });

  (int, int)? get window {
    final start = warnDaysBeforePeriod;
    final end = windowEndDaysBeforePeriod;
    if (start == null || end == null) return null;
    return (start, end);
  }
}

const kMinCycles = 2;
const kMinScansPerCycle = 10;
const kFlareZ = 1.0;
const kWarnLeadDays = 2;
const kCurveScoreFloor = 1e-9;
const kLowConfidenceSpread = 4;

PersonalCurve buildPersonalCurve(List<CycleScanPoint> points) {
  if (points.isEmpty) {
    return const PersonalCurve(
      byDaysUntilPeriod: [],
      ready: false,
      status: 'No scans yet.',
    );
  }
  final byCycle = <int, List<CycleScanPoint>>{};
  for (final p in points) {
    byCycle.putIfAbsent(p.cycleIndex, () => []).add(p);
  }
  final cyclesWithEnough =
      byCycle.entries.where((e) => e.value.length >= kMinScansPerCycle).length;
  if (cyclesWithEnough < kMinCycles) {
    return PersonalCurve(
      byDaysUntilPeriod: const [],
      ready: false,
      status:
          'Learning: need $kMinCycles cycles with >=$kMinScansPerCycle accepted scans each (have $cyclesWithEnough).',
    );
  }

  final bucket = <int, List<CycleScanPoint>>{};
  for (final p in points) {
    final off = p.daysUntilPeriod;
    if (off < 0 || off > 35) continue;
    bucket.putIfAbsent(off, () => []).add(p);
  }
  final aggs = <DayAggregate>[];
  for (final e in bucket.entries) {
    final n = e.value.length;
    final meanR = e.value.map((p) => p.rednessZ).reduce((a, b) => a + b) / n;
    final meanS = e.value.map((p) => p.shineZ).reduce((a, b) => a + b) / n;
    aggs.add(DayAggregate(
      dayOffset: e.key,
      meanRednessZ: meanR,
      meanShineZ: meanS,
      samples: n,
    ));
  }
  aggs.sort((a, b) => b.dayOffset.compareTo(a.dayOffset));

  final eligibleCycles = byCycle.entries
      .where((e) => e.value.length >= kMinScansPerCycle)
      .map((e) => e.key)
      .toList()
    ..sort((a, b) => b.compareTo(a));
  final calibrationCycles =
      eligibleCycles.take(kMinCycles).map((index) => byCycle[index]!).toList();

  final kcByCycle = <int?>[];
  for (final cyclePoints in calibrationCycles) {
    kcByCycle.add(_cycleFlareOffset(cyclePoints));
  }
  final kcValues = kcByCycle.whereType<int>().toList();
  if (kcValues.length < calibrationCycles.length) {
    return PersonalCurve(
      byDaysUntilPeriod: aggs,
      ready: true,
      status: 'No repeatable flare found yet.',
      cycleFlareOffsets: kcByCycle,
    );
  }
  final flareOffset = kcValues.reduce(math.max);
  final spread = kcValues.reduce(math.max) - kcValues.reduce(math.min);
  final confidence = spread <= 2
      ? 'high'
      : spread <= kLowConfidenceSpread
          ? 'medium'
          : 'low';
  return PersonalCurve(
    byDaysUntilPeriod: aggs,
    ready: true,
    status: 'Personal curve ready.',
    flareOffset: flareOffset,
    cycleFlareOffsets: kcByCycle,
    cycleKcSpread: spread,
    flareConfidence: confidence,
  );
}

int? _cycleFlareOffset(List<CycleScanPoint> points) {
  final byK = <int, List<double>>{};
  for (final p in points) {
    final k = p.daysUntilPeriod;
    if (k < 0 || k > 35) continue;
    byK.putIfAbsent(k, () => []).add(p.combinedScore);
  }
  if (byK.isEmpty) return null;
  final meanByK = byK.map(
      (k, list) => MapEntry(k, list.reduce((a, b) => a + b) / list.length));
  final offsets = meanByK.keys.toList()..sort((a, b) => b.compareTo(a));
  for (final k in offsets) {
    final values = <double>[];
    for (var offset = k; offset <= k + 2; offset++) {
      final value = meanByK[offset];
      if (value != null) values.add(value);
    }
    if (values.length < 3) continue;
    final mean = values.reduce((a, b) => a + b) / values.length;
    if (mean >= kFlareZ - kCurveScoreFloor) return k;
  }
  return null;
}

FlareWarning computeFlareWarning(PersonalCurve curve,
    {int? manualBreakoutDayOffset}) {
  if (!curve.ready) {
    if (manualBreakoutDayOffset != null) {
      final warnAt = manualBreakoutDayOffset + kWarnLeadDays;
      return FlareWarning(
        warnDaysBeforePeriod: warnAt,
        windowEndDaysBeforePeriod: manualBreakoutDayOffset - kWarnLeadDays,
        flareStartDaysBeforePeriod: manualBreakoutDayOffset,
        confidence: 'low',
        reason:
            'Using your reported breakout timing as a seed until your curve is ready.',
      );
    }
    return const FlareWarning(
      warnDaysBeforePeriod: null,
      reason: 'Curve not ready yet.',
    );
  }
  final flareOffset = curve.flareOffset;
  if (flareOffset == null) {
    return const FlareWarning(
      warnDaysBeforePeriod: null,
      reason: 'No repeatable flare crossing found yet.',
    );
  }
  final warnAt = flareOffset + kWarnLeadDays;
  final confidence = curve.flareConfidence ?? 'high';
  final spread = curve.cycleKcSpread;
  final spreadNote = spread == null || spread <= kLowConfidenceSpread
      ? ''
      : ' Cycle onsets differ by $spread days, so confidence is low.';
  return FlareWarning(
    warnDaysBeforePeriod: warnAt,
    windowEndDaysBeforePeriod: flareOffset - kWarnLeadDays,
    flareStartDaysBeforePeriod: flareOffset,
    confidence: confidence,
    cycleKcSpread: spread,
    reason:
        'Your usual flare starts around D-$flareOffset; predicted window D-$warnAt to D-${flareOffset - kWarnLeadDays}.$spreadNote',
  );
}

bool shouldWarnToday({
  required int? daysUntilPredictedPeriod,
  required FlareWarning warning,
}) {
  if (daysUntilPredictedPeriod == null ||
      warning.warnDaysBeforePeriod == null) {
    return false;
  }
  return daysUntilPredictedPeriod == warning.warnDaysBeforePeriod;
}

bool inFlareWindow({
  required int? daysUntilPredictedPeriod,
  required FlareWarning warning,
}) {
  final window = warning.window;
  if (window == null || daysUntilPredictedPeriod == null) return false;
  return daysUntilPredictedPeriod <= window.$1 &&
      daysUntilPredictedPeriod >= window.$2;
}
