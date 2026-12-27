import 'package:ritu_engine/ritu_engine.dart' as engine;

import 'cycle_service.dart';
import 'errors.dart';
import 'models.dart';
import 'security.dart';
import 'store.dart';
import 'validation.dart';

const kMaxPoseDegrees = 10.0;
const kMinSharpness = 0.4;
const kMaxColorCastDelta = 10.0;
const kMinAcceptedScansForBaseline = 7;
const kBaselineScanWindow = 14;
const kAnchorMaxLabDelta = 8.0;

class ScanService {
  ScanService(this.store, this.cycleService);

  final Store store;
  final CycleService cycleService;

  Scan createScan(User user, Map<String, dynamic> body) {
    final zones = requireObjectField(body, 'zones');
    final tZone = requireObjectField(zones, 'tZone');
    final leftCheek = requireObjectField(zones, 'leftCheek');
    final rightCheek = requireObjectField(zones, 'rightCheek');

    final tZoneRedness =
        requireDouble(tZone, 'rednessAStarMean', min: -50, max: 100);
    final leftRedness =
        requireDouble(leftCheek, 'rednessAStarMean', min: -50, max: 100);
    final rightRedness =
        requireDouble(rightCheek, 'rednessAStarMean', min: -50, max: 100);
    final tZoneShine = requireDouble(tZone, 'shineFraction', min: 0, max: 1);
    final leftShine = requireDouble(leftCheek, 'shineFraction', min: 0, max: 1);
    final rightShine =
        requireDouble(rightCheek, 'shineFraction', min: 0, max: 1);

    final qualityBody = requireObjectField(body, 'quality');
    final quality = _parseQuality(qualityBody);
    final colorStats = quality.colorStats!;
    final note = optionalString(body, 'note', maxLength: 280);

    final taken = _parseTakenAt(body);
    final takenAt = taken.takenAt;
    final takenOn = optionalDateOnly(body, 'takenOn') ?? taken.takenOn;
    if (takenOn.year < 1900) {
      throw ApiException.badRequest(
        'takenOn must be after 1900.',
        code: 'validation_error',
      );
    }
    final onDate = dateOnly(takenOn);

    final rejectionReasons = <String>[];
    if (!quality.faceCentered) rejectionReasons.add('face_not_centered');
    if (quality.poseDegrees.abs() > kMaxPoseDegrees) {
      rejectionReasons.add('head_pose');
    }
    if (!quality.lightingOk) rejectionReasons.add('lighting');
    if (quality.sharpness < kMinSharpness) rejectionReasons.add('sharpness');
    if (quality.makeupWorn) rejectionReasons.add('makeup_worn');
    if (quality.colorCastDelta != null &&
        quality.colorCastDelta! > kMaxColorCastDelta) {
      rejectionReasons.add('color_cast');
    }

    final metrics = engine.ScanMetrics(
      tZone: engine.ZoneMetric(
          rednessAStarMean: tZoneRedness, shineFraction: tZoneShine),
      leftCheek: engine.ZoneMetric(
          rednessAStarMean: leftRedness, shineFraction: leftShine),
      rightCheek: engine.ZoneMetric(
          rednessAStarMean: rightRedness, shineFraction: rightShine),
      takenAt: takenAt,
    );

    return store.db.transaction(() {
      final existing = store.findUserById(user.id);
      if (existing == null) {
        throw ApiException.unauthorized('Account no longer exists.');
      }
      final anchor = existing.anchorStats;
      AnchorCheck? anchorCheck;
      var accepted = rejectionReasons.isEmpty;
      if (anchor != null) {
        final deltas = _colorDeltas(anchor, colorStats);
        final maxDelta = deltas.values.reduce((a, b) => a > b ? a : b);
        final passed = maxDelta <= kAnchorMaxLabDelta + 1e-9;
        anchorCheck = AnchorCheck(
          compared: true,
          passed: passed,
          maxAllowedDelta: kAnchorMaxLabDelta,
          deltas: deltas,
        );
        if (!passed) {
          rejectionReasons.add('color_band');
          accepted = false;
        }
      }

      ScanBaseline? baseline;
      double? rednessZ;
      double? shineZ;
      var rednessZByZone = <String, double>{};
      var zonesAboveRedness = 0;
      if (accepted) {
        final previous = store
            .recentAcceptedScansBefore(
              user.id,
              takenAt,
              limit: kBaselineScanWindow - 1,
            )
            .reversed
            .toList();
        final baselineScans = <engine.ScanMetrics>[
          ...previous.map(_metricsFromScan),
          metrics,
        ];
        if (baselineScans.length >= kMinAcceptedScansForBaseline) {
          final computedBaseline = engine.computeBaseline(baselineScans);
          final computedScores =
              engine.computeZScores(metrics, computedBaseline);
          baseline = ScanBaseline(
            rednessMedian: computedBaseline.rednessMedian,
            rednessMad: computedBaseline.rednessMad,
            shineMedian: computedBaseline.shineMedian,
            shineMad: computedBaseline.shineMad,
          );
          rednessZ = computedScores.rednessZ;
          shineZ = computedScores.shineZ;
          rednessZByZone =
              Map<String, double>.from(computedScores.rednessZByZone);
          zonesAboveRedness = computedScores.zonesAboveRedness;
        }
      }

      final finalQuality = ScanQuality(
        faceCentered: quality.faceCentered,
        poseDegrees: quality.poseDegrees,
        lightingOk: quality.lightingOk,
        sharpness: quality.sharpness,
        makeupWorn: quality.makeupWorn,
        colorStats: quality.colorStats,
        colorCastDelta: quality.colorCastDelta,
        anchorCheck: anchorCheck,
      );

      final starts = store.periodStartDates(user.id);
      final status = cycleService.statusFor(existing, starts, onDate);
      int? cycleIndex;
      if (starts.isNotEmpty) {
        final count =
            starts.where((start) => !dateOnly(start).isAfter(onDate)).length;
        if (count > 0) cycleIndex = count - 1;
      }

      final now = DateTime.now().toUtc();
      final scan = Scan(
        id: generateId('sc'),
        userId: user.id,
        takenAt: takenAt,
        takenOn: takenOn,
        cycleIndex: cycleIndex,
        cycleDay: status.cycleDay,
        cycleLength: status.cycleLength,
        daysToNext: status.daysUntilPredictedPeriod,
        phase: status.phase.name,
        confidence: status.confidence.name,
        tZoneRedness: tZoneRedness,
        leftCheekRedness: leftRedness,
        rightCheekRedness: rightRedness,
        tZoneShine: tZoneShine,
        leftCheekShine: leftShine,
        rightCheekShine: rightShine,
        rednessZ: rednessZ,
        shineZ: shineZ,
        rednessZByZone: rednessZByZone,
        zonesAboveRedness: zonesAboveRedness,
        baseline: baseline,
        accepted: accepted,
        rejectionReasons: rejectionReasons,
        quality: finalQuality,
        note: note,
        createdAt: now,
      );
      store.insertScan(scan);

      if (accepted && anchor == null) {
        store.updateUser(existing.copyWith(
          anchorStats: colorStats,
          updatedAt: now,
        ));
      }
      return scan;
    });
  }

  Map<String, double> _colorDeltas(ColorStats anchor, ColorStats current) {
    return {
      'meanL': (current.meanL - anchor.meanL).abs(),
      'meanA': (current.meanA - anchor.meanA).abs(),
      'meanB': (current.meanB - anchor.meanB).abs(),
      'scleraL': (current.scleraL - anchor.scleraL).abs(),
      'scleraA': (current.scleraA - anchor.scleraA).abs(),
      'scleraB': (current.scleraB - anchor.scleraB).abs(),
    };
  }

  ScanQuality _parseQuality(Map<String, dynamic> body) {
    final colorBody = requireObjectField(body, 'colorStats');
    final colorStats = ColorStats(
      meanL: requireDouble(colorBody, 'meanL', min: 0, max: 100),
      meanA: requireDouble(colorBody, 'meanA', min: -128, max: 127),
      meanB: requireDouble(colorBody, 'meanB', min: -128, max: 127),
      scleraL: requireDouble(colorBody, 'scleraL', min: 0, max: 100),
      scleraA: requireDouble(colorBody, 'scleraA', min: -128, max: 127),
      scleraB: requireDouble(colorBody, 'scleraB', min: -128, max: 127),
    );
    return ScanQuality(
      faceCentered: requireBool(body, 'faceCentered'),
      poseDegrees: requireDouble(body, 'poseDegrees', min: -180, max: 180),
      lightingOk: requireBool(body, 'lightingOk'),
      sharpness: requireDouble(body, 'sharpness', min: 0, max: 1),
      makeupWorn: requireBool(body, 'makeupWorn'),
      colorStats: colorStats,
      colorCastDelta: optionalDouble(body, 'colorCastDelta', min: 0, max: 200),
      anchorCheck: null,
    );
  }

  ({DateTime takenAt, DateTime takenOn}) _parseTakenAt(
      Map<String, dynamic> body) {
    final raw = body['takenAt'];
    if (raw == null) {
      final now = DateTime.now().toUtc();
      return (takenAt: now, takenOn: DateTime(now.year, now.month, now.day));
    }
    if (raw is! String || raw.trim().isEmpty) {
      throw _badTimestamp();
    }
    final trimmed = raw.trim();
    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[Tt](\d{2}):(\d{2}):(\d{2})(?:\.\d+)?(?:[Zz]|([+-])(\d{2}):?(\d{2}))?$',
    ).firstMatch(trimmed);
    if (match == null) throw _badTimestamp();
    parseDateOnly(
      '${match.group(1)}-${match.group(2)}-${match.group(3)}',
      'takenAt',
    );
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    final offsetHour =
        match.group(8) == null ? null : int.parse(match.group(8)!);
    final offsetMinute =
        match.group(9) == null ? null : int.parse(match.group(9)!);
    if (hour > 23 ||
        minute > 59 ||
        second > 59 ||
        (offsetHour != null && offsetHour > 23) ||
        (offsetMinute != null && offsetMinute > 59)) {
      throw _badTimestamp();
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) throw _badTimestamp();
    final hasZone = match.group(7) != null;
    final dateSource = hasZone ? parsed.toUtc() : parsed;
    return (
      takenAt: parsed.toUtc(),
      takenOn: DateTime(dateSource.year, dateSource.month, dateSource.day),
    );
  }

  ApiException _badTimestamp() => ApiException.badRequest(
        'takenAt must be an ISO-8601 timestamp.',
        code: 'validation_error',
      );

  engine.ScanMetrics _metricsFromScan(Scan scan) {
    return engine.ScanMetrics(
      tZone: engine.ZoneMetric(
        rednessAStarMean: scan.tZoneRedness,
        shineFraction: scan.tZoneShine,
      ),
      leftCheek: engine.ZoneMetric(
        rednessAStarMean: scan.leftCheekRedness,
        shineFraction: scan.leftCheekShine,
      ),
      rightCheek: engine.ZoneMetric(
        rednessAStarMean: scan.rightCheekRedness,
        shineFraction: scan.rightCheekShine,
      ),
      takenAt: scan.takenAt,
    );
  }
}
