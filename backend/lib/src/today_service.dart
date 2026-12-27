import 'package:ritu_engine/ritu_engine.dart' as engine;

import 'cycle_service.dart';
import 'models.dart';
import 'phrase_service.dart';
import 'security.dart';
import 'store.dart';
import 'validation.dart';

int? breakoutDayOffset(String breakoutWeek) {
  switch (breakoutWeek) {
    case 'before_period':
      return 5;
    case 'during':
      return 0;
    case 'ovulation':
      return 13;
    default:
      return null;
  }
}

class TodayService {
  TodayService({
    required this.store,
    required this.cycleService,
    required this.phraseService,
  });

  final Store store;
  final CycleService cycleService;
  final PhraseService phraseService;

  Map<String, Object?> today(User user, {DateTime? onDate}) {
    final date = dateOnly(onDate ?? DateTime.now());
    final periodStarts = store.listPeriodStarts(user.id);
    final starts = periodStarts.map((period) => period.startedOn).toList();
    final status = cycleService.statusFor(user, starts, date);
    final acceptedScans = _acceptedScansOnOrBefore(user.id, date);
    final latestScan = _latestAcceptedOnOrBefore(acceptedScans, date);
    final scores = _scoresFor(latestScan);
    final points = _finishedCyclePoints(starts, acceptedScans);
    final curve = engine.buildPersonalCurve(points);
    final manualOffset = breakoutDayOffset(user.breakoutWeek);
    final warning = engine.computeFlareWarning(
      curve,
      manualBreakoutDayOffset: manualOffset,
    );
    final inFlareWindow = engine.inFlareWindow(
      daysUntilPredictedPeriod: status.daysUntilPredictedPeriod,
      warning: warning,
    );
    final warnToday = engine.shouldWarnToday(
      daysUntilPredictedPeriod: status.daysUntilPredictedPeriod,
      warning: warning,
    );

    final products = store.listProducts(user.id);
    final productsById = {for (final product in products) product.id: product};
    final recommendations = engine.evaluateRules(engine.RuleContext(
      cycle: status,
      scores: scores,
      products: products.map((product) => product.toEngineProduct()).toList(),
      today: date,
      inFlareWindow: inFlareWindow,
    ));

    final numbers = <String, Object?>{
      'cycleDay': status.cycleDay,
      'cycleLength': status.cycleLength,
      'daysUntilPredictedPeriod': status.daysUntilPredictedPeriod,
      'phase': status.phase.name,
      'confidence': status.confidence.name,
      'rednessZ': scores?.rednessZ,
      'shineZ': scores?.shineZ,
      'rednessZByZone': scores?.rednessZByZone ?? const <String, double>{},
      'zonesAboveRedness': scores?.zonesAboveRedness ?? 0,
      'inFlareWindow': inFlareWindow,
    };

    final phraseCalls = <Map<String, Object?>>[];
    for (final recommendation in recommendations) {
      final product = productsById[recommendation.productId]!;
      phraseCalls.add({
        'productId': product.id,
        'productName': product.name,
        'action': _actionName(recommendation.action),
        'reasonCode': recommendation.reasonCode,
        'numbers': {
          'cycleDay': status.cycleDay,
          'cycleLength': status.cycleLength,
          'daysUntilPredictedPeriod': status.daysUntilPredictedPeriod,
          'phase': status.phase.name,
          'confidence': status.confidence.name,
          'rednessZ': scores?.rednessZ,
          'shineZ': scores?.shineZ,
          'zonesAboveRedness': scores?.zonesAboveRedness ?? 0,
          'inFlareWindow': inFlareWindow,
        },
      });
    }
    final phraseResult = phraseService.generate({
      'cycle': {
        'cycleDay': status.cycleDay,
        'cycleLength': status.cycleLength,
        'phase': status.phase.name,
        'confidence': status.confidence.name,
      },
      'flare': {
        'inWindow': inFlareWindow,
        'warnToday': warnToday,
        'flareOffset': warning.flareStartDaysBeforePeriod,
        'confidence': warning.confidence,
      },
      'calls': phraseCalls,
    });
    final lineByProduct = <String, String>{};
    for (final raw in phraseResult['lines'] as List) {
      final line = Map<String, Object?>.from(raw as Map);
      lineByProduct[line['productId'] as String] = line['text'] as String;
    }

    final now = DateTime.now().toUtc();
    final plan = <Map<String, Object?>>[];
    final savedCalls = <SavedCall>[];
    for (final recommendation in recommendations) {
      final product = productsById[recommendation.productId]!;
      final action = _actionName(recommendation.action);
      plan.add({
        'productId': product.id,
        'productName': product.name,
        'productClass': product.productClass,
        'actives': product.actives,
        'isActive': product.isActive,
        'action': action,
        'reasonCode': recommendation.reasonCode,
        'shortReason': recommendation.shortReason,
        'line': lineByProduct[product.id] ?? recommendation.shortReason,
      });
      savedCalls.add(SavedCall(
        id: generateId('call'),
        userId: user.id,
        day: date,
        productId: product.id,
        productName: product.name,
        call: action,
        reasonCode: recommendation.reasonCode,
        shortReason: recommendation.shortReason,
        numbers: numbers,
        createdAt: now,
      ));
    }
    store.db.transaction(() {
      store.replaceCallsForDay(user.id, date, savedCalls);
    });

    final curveData = _curvePayload(
      user: user,
      periods: periodStarts,
      acceptedScans: acceptedScans,
      points: points,
      curve: curve,
      warning: warning,
      manualOffset: manualOffset,
      inFlareWindow: inFlareWindow,
      warnToday: warnToday,
    );

    return {
      'date': formatDateOnly(date),
      'cycle': cycleService.snapshot(user, onDate: date),
      'scan': latestScan?.toJson(),
      'scanIsToday': latestScan != null && _sameDay(latestScan.takenOn, date),
      'scores': _scoresJson(latestScan),
      'plan': plan,
      'phraseSource': phraseResult['source'],
      'log': store.findLogForDate(user.id, date)?.toJson(),
      'curve': curveData,
      'inFlareWindow': inFlareWindow,
      'warnToday': warnToday,
      'flareWarning': _warningJson(
        warning,
        inFlareWindow: inFlareWindow,
        warnToday: warnToday,
      ),
      'safety': _safety(acceptedScans, date),
    };
  }

  Map<String, Object?> curve(User user, {DateTime? onDate}) {
    final date = dateOnly(onDate ?? DateTime.now());
    final periodStarts = store.listPeriodStarts(user.id);
    final starts = periodStarts.map((period) => period.startedOn).toList();
    final status = cycleService.statusFor(user, starts, date);
    final acceptedScans = _acceptedScansOnOrBefore(user.id, date);
    final points = _finishedCyclePoints(starts, acceptedScans);
    final curveData = engine.buildPersonalCurve(points);
    final manualOffset = breakoutDayOffset(user.breakoutWeek);
    final warning = engine.computeFlareWarning(
      curveData,
      manualBreakoutDayOffset: manualOffset,
    );
    final inFlareWindow = engine.inFlareWindow(
      daysUntilPredictedPeriod: status.daysUntilPredictedPeriod,
      warning: warning,
    );
    final warnToday = engine.shouldWarnToday(
      daysUntilPredictedPeriod: status.daysUntilPredictedPeriod,
      warning: warning,
    );
    final payload = _curvePayload(
      user: user,
      periods: periodStarts,
      acceptedScans: acceptedScans,
      points: points,
      curve: curveData,
      warning: warning,
      manualOffset: manualOffset,
      inFlareWindow: inFlareWindow,
      warnToday: warnToday,
    );
    return {
      'date': formatDateOnly(date),
      'daysUntilPredictedPeriod': status.daysUntilPredictedPeriod,
      'inFlareWindow': inFlareWindow,
      'warnToday': warnToday,
      ...payload,
    };
  }

  Map<String, Object?> _curvePayload({
    required User user,
    required List<PeriodStart> periods,
    required List<Scan> acceptedScans,
    required List<engine.CycleScanPoint> points,
    required engine.PersonalCurve curve,
    required engine.FlareWarning warning,
    required int? manualOffset,
    required bool inFlareWindow,
    required bool warnToday,
  }) {
    return {
      'ready': curve.ready,
      'status': curve.status,
      'byDaysUntilPeriod': curve.byDaysUntilPeriod
          .map((aggregate) => {
                'dayOffset': aggregate.dayOffset,
                'meanRednessZ': aggregate.meanRednessZ,
                'meanShineZ': aggregate.meanShineZ,
                'combinedMeanScore': aggregate.combinedMeanScore,
                'samples': aggregate.samples,
              })
          .toList(),
      'flareOffset': curve.flareOffset,
      'cycleFlareOffsets': curve.cycleFlareOffsets,
      'cycleKcSpread': curve.cycleKcSpread,
      'confidence': curve.flareConfidence,
      'warning': _warningJson(
        warning,
        inFlareWindow: inFlareWindow,
        warnToday: warnToday,
      ),
      'window': _windowJson(warning),
      'manualBreakoutDayOffset': manualOffset,
      'breakoutWeek': user.breakoutWeek,
      'scoredScans': points.length,
      'cycles': _cycleSummaries(periods, acceptedScans),
    };
  }

  Map<String, Object?> _warningJson(
    engine.FlareWarning warning, {
    required bool inFlareWindow,
    required bool warnToday,
  }) {
    return {
      'shouldWarn': warnToday,
      'warnToday': warnToday,
      'warnDaysBeforePeriod': warning.warnDaysBeforePeriod,
      'windowEndDaysBeforePeriod': warning.windowEndDaysBeforePeriod,
      'flareStartDaysBeforePeriod': warning.flareStartDaysBeforePeriod,
      'confidence': warning.confidence,
      'cycleKcSpread': warning.cycleKcSpread,
      'reason': warning.reason,
      'inWindow': inFlareWindow,
    };
  }

  Map<String, Object?>? _windowJson(engine.FlareWarning warning) {
    final window = warning.window;
    if (window == null) return null;
    return {
      'startDaysBeforePeriod': window.$1,
      'endDaysBeforePeriod': window.$2,
    };
  }

  List<Map<String, Object?>> _cycleSummaries(
    List<PeriodStart> periods,
    List<Scan> acceptedScans,
  ) {
    final result = <Map<String, Object?>>[];
    for (var i = 0; i < periods.length; i++) {
      final start = dateOnly(periods[i].startedOn);
      final next =
          i + 1 < periods.length ? dateOnly(periods[i + 1].startedOn) : null;
      var accepted = 0;
      var scored = 0;
      for (final scan in acceptedScans) {
        final scanDate = dateOnly(scan.takenOn);
        if (scanDate.isBefore(start)) continue;
        if (next != null && !scanDate.isBefore(next)) continue;
        accepted++;
        if (scan.rednessZ != null && scan.shineZ != null) scored++;
      }
      final length = next?.difference(start).inDays;
      result.add({
        'cycleIndex': i,
        'startedOn': formatDateOnly(start),
        'nextStartedOn': next == null ? null : formatDateOnly(next),
        'cycleLength': length,
        'source': periods[i].source,
        'acceptedScans': accepted,
        'scoredScans': scored,
        'finished': next != null,
        'eligible': next != null && scored >= 10,
      });
    }
    return result;
  }

  List<engine.CycleScanPoint> _finishedCyclePoints(
    List<DateTime> starts,
    List<Scan> acceptedScans,
  ) {
    if (starts.length < 2) return const [];
    final sortedStarts = starts.map(dateOnly).toList()..sort();
    final points = <engine.CycleScanPoint>[];
    for (var i = 0; i + 1 < sortedStarts.length; i++) {
      final cycleStart = sortedStarts[i];
      final nextStart = sortedStarts[i + 1];
      final length = nextStart.difference(cycleStart).inDays;
      if (length <= 0) continue;
      for (final scan in acceptedScans) {
        if (scan.rednessZ == null || scan.shineZ == null) continue;
        final scanDate = dateOnly(scan.takenOn);
        if (scanDate.isBefore(cycleStart)) continue;
        if (!scanDate.isBefore(nextStart)) continue;
        final zoneValues = scan.rednessZByZone.values.toList();
        final zonesMean = zoneValues.isEmpty
            ? null
            : zoneValues.reduce((a, b) => a + b) / zoneValues.length;
        points.add(engine.CycleScanPoint(
          cycleIndex: i,
          cycleDay: scanDate.difference(cycleStart).inDays + 1,
          cycleLength: length,
          rednessZ: scan.rednessZ!,
          shineZ: scan.shineZ!,
          zonesMeanRednessZ: zonesMean,
        ));
      }
    }
    return points;
  }

  engine.ScanZScores? _scoresFor(Scan? scan) {
    if (scan == null || scan.rednessZ == null || scan.shineZ == null) {
      return null;
    }
    return engine.ScanZScores(
      rednessZ: scan.rednessZ!,
      shineZ: scan.shineZ!,
      rednessZByZone: scan.rednessZByZone,
      zonesAboveRedness: scan.zonesAboveRedness,
    );
  }

  Map<String, Object?>? _scoresJson(Scan? scan) {
    if (scan == null) return null;
    return {
      'available': scan.rednessZ != null && scan.shineZ != null,
      'rednessZ': scan.rednessZ,
      'shineZ': scan.shineZ,
      'rednessZByZone': scan.rednessZByZone,
      'zonesAboveRedness': scan.zonesAboveRedness,
    };
  }

  Map<String, Object?> _safety(List<Scan> acceptedScans, DateTime date) {
    final highDays = <String>{};
    for (final scan in acceptedScans) {
      if (scan.rednessZ == null) continue;
      if (scan.rednessZ! >= engine.kRednessPauseZ &&
          scan.zonesAboveRedness >= 2) {
        highDays.add(formatDateOnly(scan.takenOn));
      }
    }
    var persistent = true;
    for (var offset = 0; offset < 14; offset++) {
      final day = date.subtract(Duration(days: offset));
      if (!highDays.contains(formatDateOnly(day))) {
        persistent = false;
        break;
      }
    }
    return {
      'persistentHighRedness14Days': persistent,
      'seeDoctor': persistent,
      'message': persistent
          ? 'Redness has stayed above your baseline in 2+ zones for 14 days. Consider checking in with a doctor.'
          : null,
    };
  }

  List<Scan> _acceptedScansOnOrBefore(String userId, DateTime date) {
    final target = dateOnly(date);
    return store
        .allAcceptedScans(userId)
        .where((scan) => !dateOnly(scan.takenOn).isAfter(target))
        .toList();
  }

  Scan? _latestAcceptedOnOrBefore(List<Scan> scans, DateTime date) {
    final target = dateOnly(date);
    for (final scan in scans.reversed) {
      if (!dateOnly(scan.takenOn).isAfter(target)) return scan;
    }
    return null;
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _actionName(engine.ActionKind action) {
    switch (action) {
      case engine.ActionKind.use_:
        return 'use';
      case engine.ActionKind.pause:
        return 'pause';
      case engine.ActionKind.swap:
        return 'swap';
    }
  }
}
