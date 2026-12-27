enum CyclePhase { menstrual, follicular, ovulatory, luteal, unknown }

enum CycleConfidence { high, medium, low }

class CycleConfig {
  final List<DateTime> periodStarts;
  final bool hormonalContraception;
  final int defaultCycleLength;

  const CycleConfig({
    required this.periodStarts,
    this.hormonalContraception = false,
    this.defaultCycleLength = 28,
  });
}

class CycleStatus {
  final int? cycleDay;
  final int? cycleLength;
  final CyclePhase phase;
  final CycleConfidence confidence;
  final int? daysUntilPredictedPeriod;
  final String label;
  final bool isLate;

  const CycleStatus({
    required this.cycleDay,
    required this.cycleLength,
    required this.phase,
    required this.confidence,
    required this.daysUntilPredictedPeriod,
    required this.label,
    this.isLate = false,
  });

  bool get isLearning => confidence == CycleConfidence.low || cycleDay == null;
}

int? averageCycleLength(List<DateTime> starts) {
  if (starts.length < 2) return null;
  final sorted = [...starts]..sort();
  final diffs = <int>[];
  for (var i = 1; i < sorted.length; i++) {
    diffs.add(sorted[i].difference(sorted[i - 1]).inDays);
  }
  final last3 = diffs.length <= 3 ? diffs : diffs.sublist(diffs.length - 3);
  final avg = last3.reduce((a, b) => a + b) / last3.length;
  return avg.round();
}

CycleConfidence cycleConfidence(List<DateTime> starts) {
  if (starts.length < 3) return CycleConfidence.low;
  final sorted = [...starts]..sort();
  final diffs = <int>[];
  for (var i = 1; i < sorted.length; i++) {
    diffs.add(sorted[i].difference(sorted[i - 1]).inDays);
  }
  final last3 = diffs.length <= 3 ? diffs : diffs.sublist(diffs.length - 3);
  final minD = last3.reduce((a, b) => a < b ? a : b);
  final maxD = last3.reduce((a, b) => a > b ? a : b);
  final spread = maxD - minD;
  if (spread <= 3) return CycleConfidence.high;
  if (spread <= 7) return CycleConfidence.medium;
  return CycleConfidence.low;
}

CycleStatus computeCycleStatus({
  required CycleConfig config,
  required DateTime onDate,
}) {
  if (config.hormonalContraception) {
    return const CycleStatus(
      cycleDay: null,
      cycleLength: null,
      phase: CyclePhase.unknown,
      confidence: CycleConfidence.low,
      daysUntilPredictedPeriod: null,
      label: 'Scan-only mode (hormonal contraception)',
    );
  }
  if (config.periodStarts.isEmpty) {
    return const CycleStatus(
      cycleDay: null,
      cycleLength: null,
      phase: CyclePhase.unknown,
      confidence: CycleConfidence.low,
      daysUntilPredictedPeriod: null,
      label: 'Log your last period to place scans on your cycle',
    );
  }
  final o = DateTime(onDate.year, onDate.month, onDate.day);
  final eligible = config.periodStarts
      .where((s) => !DateTime(s.year, s.month, s.day).isAfter(o))
      .toList()
    ..sort();
  if (eligible.isEmpty) {
    return const CycleStatus(
      cycleDay: null,
      cycleLength: null,
      phase: CyclePhase.unknown,
      confidence: CycleConfidence.low,
      daysUntilPredictedPeriod: null,
      label: 'Log your last period to place scans on your cycle',
    );
  }
  final lastStart = DateTime(
    eligible.last.year,
    eligible.last.month,
    eligible.last.day,
  );
  final day = o.difference(lastStart).inDays + 1;
  final L = averageCycleLength(eligible) ?? config.defaultCycleLength;
  var conf = cycleConfidence(eligible);
  final isLate = day > L + 7;
  if (isLate) conf = CycleConfidence.low;
  final daysUntil = L - day;
  final phase = phaseForDay(day: day, cycleLength: L);
  final lateLabel = isLate ? ', period late' : '';
  final label =
      'Day $day of ~$L (${phaseName(phase)}, ${conf.name} confidence$lateLabel)';
  return CycleStatus(
    cycleDay: day < 1 ? 1 : day,
    cycleLength: L,
    phase: phase,
    confidence: conf,
    daysUntilPredictedPeriod: daysUntil,
    label: label,
    isLate: isLate,
  );
}

CyclePhase phaseForDay({required int day, required int cycleLength}) {
  final ovulationDay = cycleLength - 13;
  if (day <= 5) return CyclePhase.menstrual;
  if (day < ovulationDay - 1) return CyclePhase.follicular;
  if (day <= ovulationDay + 1) return CyclePhase.ovulatory;
  return CyclePhase.luteal;
}

String phaseName(CyclePhase p) {
  switch (p) {
    case CyclePhase.menstrual:
      return 'period';
    case CyclePhase.follicular:
      return 'follicular';
    case CyclePhase.ovulatory:
      return 'ovulation';
    case CyclePhase.luteal:
      return 'luteal';
    case CyclePhase.unknown:
      return 'unknown';
  }
}
