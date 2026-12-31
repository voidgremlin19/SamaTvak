double? _double(Object? value) => value is num ? value.toDouble() : null;
int? _int(Object? value) => value is num ? value.toInt() : null;
bool _bool(Object? value) => value == true;
String _string(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;
Map<String, dynamic> _map(Object? value) {
  if (value is! Map) return const {};
  return value.map((key, val) => MapEntry(key.toString(), val));
}

List<dynamic> _list(Object? value) => value is List ? value : const [];

String formatYmd(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseYmd(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String formatHumanYmd(String raw, {bool year = false}) {
  final date = parseYmd(raw);
  if (date == null) return raw;
  final base = '${date.day} ${_monthNames[date.month - 1].substring(0, 3)}';
  return year ? '$base ${date.year}' : base;
}

String formatMonthYear(DateTime date) =>
    '${_monthNames[date.month - 1]} ${date.year}';

String formatLongYmd(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

String phaseLabel(String phase) {
  switch (phase.trim().toLowerCase()) {
    case 'menstrual':
      return 'Menstrual';
    case 'follicular':
      return 'Follicular';
    case 'ovulation':
      return 'Ovulation';
    case 'luteal':
      return 'Luteal';
    case 'unknown':
    case '':
      return 'Cycle';
    default:
      final lower = phase.trim().toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
  }
}

String confidenceLabel(String confidence) {
  switch (confidence.trim().toLowerCase()) {
    case 'high':
      return 'High';
    case 'medium':
      return 'Medium';
    case 'low':
      return 'Low';
    case '':
      return '—';
    default:
      final lower = confidence.trim().toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
  }
}

String actionLabel(String action) {
  switch (action) {
    case 'pause':
      return 'Pause';
    case 'swap':
      return 'Swap out';
    case 'use':
      return 'Use';
    default:
      return action;
  }
}

String logKindLabel(String kind) {
  switch (kind) {
    case 'new_product':
      return 'New product';
    case 'stress':
      return 'High stress';
    case 'breakout':
      return 'Breakout';
    case 'nothing':
      return 'Nothing changed';
    default:
      return kind;
  }
}

const productClassLabels = <String, String>{
  'cleanser': 'Cleanser',
  'bha': 'BHA',
  'aha': 'AHA',
  'scrub': 'Scrub',
  'retinoid': 'Retinoid',
  'moisturizer': 'Moisturizer',
  'heavy_moisturizer': 'Heavy moisturizer',
  'barrier_moisturizer': 'Barrier cream',
  'ceramide': 'Ceramide',
  'sunscreen': 'Sunscreen',
  'vitamin_c': 'Vitamin C',
  'spot_treatment': 'Spot treatment',
  'other': 'Other',
};

String productClassLabel(String value) => productClassLabels[value] ?? value;

const breakoutWeekLabels = <String, String>{
  'before_period': 'Right before my period',
  'during': 'During my period',
  'ovulation': 'Around ovulation',
  'none': "It's random / not sure",
};

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    required this.skinType,
    required this.cycleLength,
    required this.periodLength,
    required this.breakoutWeek,
    required this.hormonalContraception,
    required this.remindersEnabled,
    required this.enableFunMemes,
    required this.hasAnchor,
  });

  final String id;
  final String email;
  final String name;
  final String skinType;
  final int cycleLength;
  final int periodLength;
  final String breakoutWeek;
  final bool hormonalContraception;
  final bool remindersEnabled;
  final bool enableFunMemes;
  final bool hasAnchor;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final anchor = json['anchorStats'];
    return UserProfile(
      id: _string(json['id']),
      email: _string(json['email']),
      name: _string(json['name'], 'Skin friend'),
      skinType: _string(json['skinType'], 'Combination'),
      cycleLength: _int(json['cycleLength']) ?? 28,
      periodLength: _int(json['periodLength']) ?? 5,
      breakoutWeek: _string(json['breakoutWeek'], 'none'),
      hormonalContraception: _bool(json['hormonalContraception']),
      remindersEnabled: json['remindersEnabled'] != false,
      enableFunMemes: json['enableFunMemes'] != false,
      hasAnchor: anchor is Map || json['hasAnchor'] == true,
    );
  }

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class AuthSessionData {
  const AuthSessionData({required this.token, required this.user});

  final String token;
  final UserProfile user;

  factory AuthSessionData.fromJson(Map<String, dynamic> json) {
    return AuthSessionData(
      token: _string(json['token']),
      user: UserProfile.fromJson(_map(json['user'])),
    );
  }
}

class CycleSnapshot {
  const CycleSnapshot({
    this.cycleDay,
    this.cycleLength,
    required this.phase,
    required this.confidence,
    this.daysUntilPredictedPeriod,
    required this.isLate,
    required this.label,
    required this.isLearning,
    required this.hormonalContraception,
    this.effectiveCycleLength,
    this.nextPredictedStart,
    this.nextPredictedEnd,
    required this.loggedPeriodStarts,
  });

  final int? cycleDay;
  final int? cycleLength;
  final String phase;
  final String confidence;
  final int? daysUntilPredictedPeriod;
  final bool isLate;
  final String label;
  final bool isLearning;
  final bool hormonalContraception;
  final int? effectiveCycleLength;
  final String? nextPredictedStart;
  final String? nextPredictedEnd;
  final List<String> loggedPeriodStarts;

  factory CycleSnapshot.fromJson(Map<String, dynamic> json) {
    return CycleSnapshot(
      cycleDay: _int(json['cycleDay']),
      cycleLength: _int(json['cycleLength']),
      phase: _string(json['phase'], 'unknown'),
      confidence: _string(json['confidence'], 'low'),
      daysUntilPredictedPeriod: _int(json['daysUntilPredictedPeriod']),
      isLate: _bool(json['isLate']),
      label: _string(json['label'], 'Learning your cycle'),
      isLearning: _bool(json['isLearning']),
      hormonalContraception: _bool(json['hormonalContraception']),
      effectiveCycleLength: _int(json['effectiveCycleLength']),
      nextPredictedStart: json['nextPredictedStart'] as String?,
      nextPredictedEnd: json['nextPredictedEnd'] as String?,
      loggedPeriodStarts: _list(json['loggedPeriodStarts'])
          .whereType<String>()
          .toList(),
    );
  }

  String get phaseName => phaseLabel(phase);
  String get confidenceName => confidenceLabel(confidence);
}

class ZoneReading {
  const ZoneReading({
    required this.rednessAStarMean,
    required this.shineFraction,
  });

  final double rednessAStarMean;
  final double shineFraction;

  factory ZoneReading.fromJson(Map<String, dynamic> json) {
    return ZoneReading(
      rednessAStarMean: _double(json['rednessAStarMean']) ?? 0,
      shineFraction: _double(json['shineFraction']) ?? 0,
    );
  }

  Map<String, Object?> toJson() => {
    'rednessAStarMean': rednessAStarMean,
    'shineFraction': shineFraction,
  };
}

class ScanScores {
  const ScanScores({
    required this.available,
    this.rednessZ,
    this.shineZ,
    this.rednessZByZone = const {},
    this.zonesAboveRedness = 0,
  });

  final bool available;
  final double? rednessZ;
  final double? shineZ;
  final Map<String, double> rednessZByZone;
  final int zonesAboveRedness;

  factory ScanScores.fromJson(Map<String, dynamic> json) {
    return ScanScores(
      available: _bool(json['available']),
      rednessZ: _double(json['rednessZ']),
      shineZ: _double(json['shineZ']),
      rednessZByZone: _map(json['rednessZByZone'])
          .map((key, value) => MapEntry(key, (value as num?)?.toDouble() ?? 0)),
      zonesAboveRedness: _int(json['zonesAboveRedness']) ?? 0,
    );
  }
}

class ScanQualityResult {
  const ScanQualityResult({
    required this.faceCentered,
    required this.poseDegrees,
    required this.lightingOk,
    required this.sharpness,
    required this.makeupWorn,
    this.colorCastDelta,
  });

  final bool faceCentered;
  final double poseDegrees;
  final bool lightingOk;
  final double sharpness;
  final bool makeupWorn;
  final double? colorCastDelta;

  factory ScanQualityResult.fromJson(Map<String, dynamic> json) {
    return ScanQualityResult(
      faceCentered: _bool(json['faceCentered']),
      poseDegrees: _double(json['poseDegrees']) ?? 0,
      lightingOk: _bool(json['lightingOk']),
      sharpness: _double(json['sharpness']) ?? 0,
      makeupWorn: _bool(json['makeupWorn']),
      colorCastDelta: _double(json['colorCastDelta']),
    );
  }
}

class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.takenAt,
    required this.takenOn,
    this.cycleDay,
    this.cycleLength,
    this.daysToNext,
    required this.phase,
    required this.confidence,
    required this.zones,
    required this.scores,
    required this.accepted,
    required this.rejectionReasons,
    this.quality,
    this.note,
  });

  final String id;
  final DateTime takenAt;
  final String takenOn;
  final int? cycleDay;
  final int? cycleLength;
  final int? daysToNext;
  final String phase;
  final String confidence;
  final Map<String, ZoneReading> zones;
  final ScanScores scores;
  final bool accepted;
  final List<String> rejectionReasons;
  final ScanQualityResult? quality;
  final String? note;

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    final zones = _map(json['zones'])
        .map((key, value) => MapEntry(key, ZoneReading.fromJson(_map(value))));
    final qualityRaw = json['quality'];
    return ScanRecord(
      id: _string(json['id']),
      takenAt:
          DateTime.tryParse(_string(json['takenAt']))?.toLocal() ??
          DateTime.now(),
      takenOn: _string(json['takenOn']),
      cycleDay: _int(json['cycleDay']),
      cycleLength: _int(json['cycleLength']),
      daysToNext: _int(json['daysToNext']),
      phase: _string(json['phase'], 'unknown'),
      confidence: _string(json['confidence'], 'low'),
      zones: zones,
      scores: ScanScores.fromJson(_map(json['scores'])),
      accepted: _bool(json['accepted']),
      rejectionReasons: _list(json['rejectionReasons'])
          .map((e) => e.toString())
          .toList(),
      quality: qualityRaw is Map
          ? ScanQualityResult.fromJson(_map(qualityRaw))
          : null,
      note: json['note'] as String?,
    );
  }
}

class ColorStatsPayload {
  const ColorStatsPayload({
    required this.meanL,
    required this.meanA,
    required this.meanB,
    required this.scleraL,
    required this.scleraA,
    required this.scleraB,
  });

  final double meanL;
  final double meanA;
  final double meanB;
  final double scleraL;
  final double scleraA;
  final double scleraB;

  Map<String, double> toJson() => {
    'meanL': meanL,
    'meanA': meanA,
    'meanB': meanB,
    'scleraL': scleraL,
    'scleraA': scleraA,
    'scleraB': scleraB,
  };
}

class ScanQualityPayload {
  const ScanQualityPayload({
    required this.faceCentered,
    required this.poseDegrees,
    required this.lightingOk,
    required this.sharpness,
    required this.makeupWorn,
    required this.colorCastDelta,
    required this.colorStats,
  });

  final bool faceCentered;
  final double poseDegrees;
  final bool lightingOk;
  final double sharpness;
  final bool makeupWorn;
  final double colorCastDelta;
  final ColorStatsPayload colorStats;

  Map<String, Object?> toJson() => {
    'faceCentered': faceCentered,
    'poseDegrees': poseDegrees,
    'lightingOk': lightingOk,
    'sharpness': sharpness,
    'makeupWorn': makeupWorn,
    'colorCastDelta': colorCastDelta,
    'colorStats': colorStats.toJson(),
  };
}

class ScanMetricsPayload {
  const ScanMetricsPayload({
    required this.takenAt,
    required this.takenOn,
    required this.zones,
    required this.quality,
    this.note,
  });

  final DateTime takenAt;
  final String takenOn;
  final Map<String, ZoneReading> zones;
  final ScanQualityPayload quality;
  final String? note;

  Map<String, Object?> toJson() => {
    'takenAt': takenAt.toUtc().toIso8601String(),
    'takenOn': takenOn,
    'zones': zones.map((key, value) => MapEntry(key, value.toJson())),
    'quality': quality.toJson(),
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
  };
}

class DailyLog {
  const DailyLog({
    required this.id,
    required this.loggedOn,
    required this.kind,
    this.note,
  });

  final String id;
  final String loggedOn;
  final String kind;
  final String? note;

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    return DailyLog(
      id: _string(json['id']),
      loggedOn: _string(json['loggedOn']),
      kind: _string(json['kind']),
      note: json['note'] as String?,
    );
  }
}

class LogSaveResult {
  const LogSaveResult({required this.log, required this.created});

  final DailyLog log;
  final bool created;

  factory LogSaveResult.fromJson(Map<String, dynamic> json) {
    return LogSaveResult(
      log: DailyLog.fromJson(_map(json['log'])),
      created: _bool(json['created']),
    );
  }
}

class PlanCall {
  const PlanCall({
    required this.productId,
    required this.productName,
    required this.productClass,
    required this.actives,
    required this.isActive,
    required this.action,
    required this.reasonCode,
    required this.shortReason,
    required this.line,
  });

  final String productId;
  final String productName;
  final String productClass;
  final String actives;
  final bool isActive;
  final String action;
  final String reasonCode;
  final String shortReason;
  final String line;

  factory PlanCall.fromJson(Map<String, dynamic> json) {
    return PlanCall(
      productId: _string(json['productId']),
      productName: _string(json['productName']),
      productClass: _string(json['productClass']),
      actives: _string(json['actives']),
      isActive: _bool(json['isActive']),
      action: _string(json['action'], 'use'),
      reasonCode: _string(json['reasonCode']),
      shortReason: _string(json['shortReason']),
      line: _string(json['line']),
    );
  }
}

class FlareWarning {
  const FlareWarning({
    required this.shouldWarn,
    required this.warnToday,
    this.warnDaysBeforePeriod,
    this.windowEndDaysBeforePeriod,
    this.flareStartDaysBeforePeriod,
    required this.confidence,
    this.cycleKcSpread,
    required this.reason,
    required this.inWindow,
  });

  final bool shouldWarn;
  final bool warnToday;
  final int? warnDaysBeforePeriod;
  final int? windowEndDaysBeforePeriod;
  final int? flareStartDaysBeforePeriod;
  final String confidence;
  final double? cycleKcSpread;
  final String reason;
  final bool inWindow;

  factory FlareWarning.fromJson(Map<String, dynamic> json) {
    return FlareWarning(
      shouldWarn: _bool(json['shouldWarn']),
      warnToday: _bool(json['warnToday']),
      warnDaysBeforePeriod: _int(json['warnDaysBeforePeriod']),
      windowEndDaysBeforePeriod: _int(json['windowEndDaysBeforePeriod']),
      flareStartDaysBeforePeriod: _int(json['flareStartDaysBeforePeriod']),
      confidence: _string(json['confidence'], 'low'),
      cycleKcSpread: _double(json['cycleKcSpread']),
      reason: _string(json['reason']),
      inWindow: _bool(json['inWindow']),
    );
  }
}

class FlareWindowRange {
  const FlareWindowRange({
    this.startDaysBeforePeriod,
    this.endDaysBeforePeriod,
  });

  final int? startDaysBeforePeriod;
  final int? endDaysBeforePeriod;

  factory FlareWindowRange.fromJson(Map<String, dynamic> json) {
    return FlareWindowRange(
      startDaysBeforePeriod: _int(json['startDaysBeforePeriod']),
      endDaysBeforePeriod: _int(json['endDaysBeforePeriod']),
    );
  }
}

class DayAggregate {
  const DayAggregate({
    required this.dayOffset,
    required this.meanRednessZ,
    required this.meanShineZ,
    required this.combinedMeanScore,
    required this.samples,
  });

  final int dayOffset;
  final double meanRednessZ;
  final double meanShineZ;
  final double combinedMeanScore;
  final int samples;

  factory DayAggregate.fromJson(Map<String, dynamic> json) {
    return DayAggregate(
      dayOffset: _int(json['dayOffset']) ?? 0,
      meanRednessZ: _double(json['meanRednessZ']) ?? 0,
      meanShineZ: _double(json['meanShineZ']) ?? 0,
      combinedMeanScore: _double(json['combinedMeanScore']) ?? 0,
      samples: _int(json['samples']) ?? 0,
    );
  }
}

class CycleSummary {
  const CycleSummary({
    required this.cycleIndex,
    required this.startedOn,
    this.nextStartedOn,
    this.cycleLength,
    required this.source,
    required this.acceptedScans,
    required this.scoredScans,
    required this.finished,
    required this.eligible,
  });

  final int cycleIndex;
  final String startedOn;
  final String? nextStartedOn;
  final int? cycleLength;
  final String source;
  final int acceptedScans;
  final int scoredScans;
  final bool finished;
  final bool eligible;

  factory CycleSummary.fromJson(Map<String, dynamic> json) {
    return CycleSummary(
      cycleIndex: _int(json['cycleIndex']) ?? 0,
      startedOn: _string(json['startedOn']),
      nextStartedOn: json['nextStartedOn'] as String?,
      cycleLength: _int(json['cycleLength']),
      source: _string(json['source'], 'user'),
      acceptedScans: _int(json['acceptedScans']) ?? 0,
      scoredScans: _int(json['scoredScans']) ?? 0,
      finished: _bool(json['finished']),
      eligible: _bool(json['eligible']),
    );
  }
}

class CurveData {
  const CurveData({
    required this.ready,
    required this.status,
    required this.byDaysUntilPeriod,
    this.flareOffset,
    required this.cycleFlareOffsets,
    this.cycleKcSpread,
    required this.confidence,
    required this.warning,
    this.window,
    this.manualBreakoutDayOffset,
    required this.breakoutWeek,
    required this.scoredScans,
    required this.cycles,
  });

  final bool ready;
  final String status;
  final List<DayAggregate> byDaysUntilPeriod;
  final int? flareOffset;
  final List<int> cycleFlareOffsets;
  final double? cycleKcSpread;
  final String confidence;
  final FlareWarning warning;
  final FlareWindowRange? window;
  final int? manualBreakoutDayOffset;
  final String breakoutWeek;
  final int scoredScans;
  final List<CycleSummary> cycles;

  factory CurveData.fromJson(Map<String, dynamic> json) {
    final windowRaw = json['window'];
    return CurveData(
      ready: _bool(json['ready']),
      status: _string(json['status']),
      byDaysUntilPeriod: _list(json['byDaysUntilPeriod'])
          .map((item) => DayAggregate.fromJson(_map(item)))
          .toList(),
      flareOffset: _int(json['flareOffset']),
      cycleFlareOffsets: _list(json['cycleFlareOffsets'])
          .map((item) => _int(item))
          .whereType<int>()
          .toList(),
      cycleKcSpread: _double(json['cycleKcSpread']),
      confidence: _string(json['confidence'], 'low'),
      warning: FlareWarning.fromJson(_map(json['warning'])),
      window: windowRaw is Map
          ? FlareWindowRange.fromJson(_map(windowRaw))
          : null,
      manualBreakoutDayOffset: _int(json['manualBreakoutDayOffset']),
      breakoutWeek: _string(json['breakoutWeek'], 'none'),
      scoredScans: _int(json['scoredScans']) ?? 0,
      cycles: _list(json['cycles'])
          .map((item) => CycleSummary.fromJson(_map(item)))
          .toList(),
    );
  }

  int get eligibleCycles => cycles.where((cycle) => cycle.eligible).length;
}

class SafetyFlags {
  const SafetyFlags({
    required this.persistentHighRedness14Days,
    required this.seeDoctor,
    this.message,
  });

  final bool persistentHighRedness14Days;
  final bool seeDoctor;
  final String? message;

  factory SafetyFlags.fromJson(Map<String, dynamic> json) {
    return SafetyFlags(
      persistentHighRedness14Days: _bool(json['persistentHighRedness14Days']),
      seeDoctor: _bool(json['seeDoctor']),
      message: json['message'] as String?,
    );
  }
}

class TodayData {
  const TodayData({
    required this.date,
    required this.cycle,
    this.scan,
    required this.scanIsToday,
    this.scores,
    required this.plan,
    required this.phraseSource,
    this.log,
    required this.curve,
    required this.inFlareWindow,
    required this.warnToday,
    required this.flareWarning,
    required this.safety,
  });

  final String date;
  final CycleSnapshot cycle;
  final ScanRecord? scan;
  final bool scanIsToday;
  final ScanScores? scores;
  final List<PlanCall> plan;
  final String phraseSource;
  final DailyLog? log;
  final CurveData curve;
  final bool inFlareWindow;
  final bool warnToday;
  final FlareWarning flareWarning;
  final SafetyFlags safety;

  factory TodayData.fromJson(Map<String, dynamic> json) {
    final scanRaw = json['scan'];
    final scoresRaw = json['scores'];
    final logRaw = json['log'];
    return TodayData(
      date: _string(json['date']),
      cycle: CycleSnapshot.fromJson(_map(json['cycle'])),
      scan: scanRaw is Map ? ScanRecord.fromJson(_map(scanRaw)) : null,
      scanIsToday: _bool(json['scanIsToday']),
      scores: scoresRaw is Map ? ScanScores.fromJson(_map(scoresRaw)) : null,
      plan: _list(json['plan'])
          .map((item) => PlanCall.fromJson(_map(item)))
          .toList(),
      phraseSource: _string(json['phraseSource']),
      log: logRaw is Map ? DailyLog.fromJson(_map(logRaw)) : null,
      curve: CurveData.fromJson(_map(json['curve'])),
      inFlareWindow: _bool(json['inFlareWindow']),
      warnToday: _bool(json['warnToday']),
      flareWarning: FlareWarning.fromJson(_map(json['flareWarning'])),
      safety: SafetyFlags.fromJson(_map(json['safety'])),
    );
  }
}

class PeriodStart {
  const PeriodStart({
    required this.id,
    required this.startedOn,
    required this.source,
  });

  final String id;
  final String startedOn;
  final String source;

  factory PeriodStart.fromJson(Map<String, dynamic> json) {
    return PeriodStart(
      id: _string(json['id']),
      startedOn: _string(json['startedOn']),
      source: _string(json['source'], 'user'),
    );
  }
}

class PeriodsData {
  const PeriodsData({
    required this.starts,
    required this.predictedStarts,
    required this.periodLength,
    this.effectiveCycleLength,
    required this.hormonalContraception,
  });

  final List<PeriodStart> starts;
  final List<String> predictedStarts;
  final int periodLength;
  final int? effectiveCycleLength;
  final bool hormonalContraception;

  factory PeriodsData.fromJson(Map<String, dynamic> json) {
    return PeriodsData(
      starts: _list(json['starts'])
          .map((item) => PeriodStart.fromJson(_map(item)))
          .toList(),
      predictedStarts: _list(json['predictedStarts'])
          .whereType<String>()
          .toList(),
      periodLength: _int(json['periodLength']) ?? 5,
      effectiveCycleLength: _int(json['effectiveCycleLength']),
      hormonalContraception: _bool(json['hormonalContraception']),
    );
  }
}

class AddPeriodResult {
  const AddPeriodResult({required this.created, required this.period});

  final bool created;
  final PeriodStart period;

  factory AddPeriodResult.fromJson(Map<String, dynamic> json) {
    return AddPeriodResult(
      created: _bool(json['created']),
      period: PeriodStart.fromJson(_map(json['period'])),
    );
  }
}

class CalendarDay {
  const CalendarDay({
    required this.date,
    this.cycleDay,
    required this.phase,
    required this.isLoggedPeriod,
    required this.isPredictedPeriod,
    required this.isToday,
  });

  final String date;
  final int? cycleDay;
  final String phase;
  final bool isLoggedPeriod;
  final bool isPredictedPeriod;
  final bool isToday;

  factory CalendarDay.fromJson(Map<String, dynamic> json) {
    return CalendarDay(
      date: _string(json['date']),
      cycleDay: _int(json['cycleDay']),
      phase: _string(json['phase'], 'unknown'),
      isLoggedPeriod: _bool(json['isLoggedPeriod']),
      isPredictedPeriod: _bool(json['isPredictedPeriod']),
      isToday: _bool(json['isToday']),
    );
  }
}

class CalendarData {
  const CalendarData({
    required this.year,
    required this.month,
    this.effectiveCycleLength,
    required this.periodLength,
    required this.days,
    required this.loggedStarts,
  });

  final int year;
  final int month;
  final int? effectiveCycleLength;
  final int periodLength;
  final List<CalendarDay> days;
  final List<String> loggedStarts;

  factory CalendarData.fromJson(Map<String, dynamic> json) {
    return CalendarData(
      year: _int(json['year']) ?? DateTime.now().year,
      month: _int(json['month']) ?? DateTime.now().month,
      effectiveCycleLength: _int(json['effectiveCycleLength']),
      periodLength: _int(json['periodLength']) ?? 5,
      days: _list(json['days'])
          .map((item) => CalendarDay.fromJson(_map(item)))
          .toList(),
      loggedStarts: _list(json['loggedStarts']).whereType<String>().toList(),
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.productClass,
    required this.actives,
    required this.isActive,
    this.startedOn,
  });

  final String id;
  final String name;
  final String productClass;
  final String actives;
  final bool isActive;
  final String? startedOn;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: _string(json['id']),
      name: _string(json['name']),
      productClass: _string(json['productClass'], 'other'),
      actives: _string(json['actives']),
      isActive: _bool(json['isActive']),
      startedOn: json['startedOn'] as String?,
    );
  }
}
