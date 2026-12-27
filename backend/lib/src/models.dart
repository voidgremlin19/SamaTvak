import 'dart:convert';

import 'package:ritu_engine/ritu_engine.dart' as engine;
import 'package:sqlite3/sqlite3.dart';

import 'validation.dart';

class ColorStats {
  const ColorStats({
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

  Map<String, Object?> toJson() => {
        'meanL': meanL,
        'meanA': meanA,
        'meanB': meanB,
        'scleraL': scleraL,
        'scleraA': scleraA,
        'scleraB': scleraB,
      };

  static ColorStats? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, Object?>.from(raw);
    double? read(String key) => (map[key] as num?)?.toDouble();
    final meanL = read('meanL');
    final meanA = read('meanA');
    final meanB = read('meanB');
    final scleraL = read('scleraL');
    final scleraA = read('scleraA');
    final scleraB = read('scleraB');
    if (meanL == null ||
        meanA == null ||
        meanB == null ||
        scleraL == null ||
        scleraA == null ||
        scleraB == null) {
      return null;
    }
    return ColorStats(
      meanL: meanL,
      meanA: meanA,
      meanB: meanB,
      scleraL: scleraL,
      scleraA: scleraA,
      scleraB: scleraB,
    );
  }
}

class AnchorCheck {
  const AnchorCheck({
    required this.compared,
    required this.passed,
    required this.maxAllowedDelta,
    required this.deltas,
  });

  final bool compared;
  final bool passed;
  final double maxAllowedDelta;
  final Map<String, double> deltas;

  Map<String, Object?> toJson() => {
        'compared': compared,
        'passed': passed,
        'maxAllowedDelta': maxAllowedDelta,
        'deltas': deltas,
      };

  static AnchorCheck? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, Object?>.from(raw);
    final compared = _jsonBool(map['compared']);
    final passed = _jsonBool(map['passed']);
    final maxAllowed = (map['maxAllowedDelta'] as num?)?.toDouble();
    final rawDeltas = map['deltas'];
    if (compared == null ||
        passed == null ||
        maxAllowed == null ||
        rawDeltas is! Map) {
      return null;
    }
    final deltas = <String, double>{};
    for (final entry in rawDeltas.entries) {
      final value = entry.value;
      if (value is num) deltas[entry.key.toString()] = value.toDouble();
    }
    return AnchorCheck(
      compared: compared,
      passed: passed,
      maxAllowedDelta: maxAllowed,
      deltas: deltas,
    );
  }
}

class User {
  const User({
    required this.id,
    required this.email,
    required this.passwordHash,
    required this.passwordSalt,
    required this.name,
    required this.skinType,
    required this.cycleLength,
    required this.periodLength,
    required this.breakoutWeek,
    required this.anchorStats,
    required this.hormonalContraception,
    required this.remindersEnabled,
    required this.enableFunMemes,
    required this.tokenVersion,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String email;
  final String passwordHash;
  final String passwordSalt;
  final String name;
  final String skinType;
  final int cycleLength;
  final int periodLength;
  final String breakoutWeek;
  final ColorStats? anchorStats;
  final bool hormonalContraception;
  final bool remindersEnabled;
  final bool enableFunMemes;
  final int tokenVersion;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'skinType': skinType,
        'cycleLength': cycleLength,
        'periodLength': periodLength,
        'breakoutWeek': breakoutWeek,
        'anchorStats': anchorStats?.toJson(),
        'hormonalContraception': hormonalContraception,
        'remindersEnabled': remindersEnabled,
        'enableFunMemes': enableFunMemes,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  User copyWith({
    String? passwordHash,
    String? passwordSalt,
    String? name,
    String? skinType,
    int? cycleLength,
    int? periodLength,
    String? breakoutWeek,
    Object? anchorStats = _unset,
    bool? hormonalContraception,
    bool? remindersEnabled,
    bool? enableFunMemes,
    int? tokenVersion,
    DateTime? updatedAt,
  }) {
    return User(
      id: id,
      email: email,
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      name: name ?? this.name,
      skinType: skinType ?? this.skinType,
      cycleLength: cycleLength ?? this.cycleLength,
      periodLength: periodLength ?? this.periodLength,
      breakoutWeek: breakoutWeek ?? this.breakoutWeek,
      anchorStats: identical(anchorStats, _unset)
          ? this.anchorStats
          : anchorStats as ColorStats?,
      hormonalContraception:
          hormonalContraception ?? this.hormonalContraception,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      enableFunMemes: enableFunMemes ?? this.enableFunMemes,
      tokenVersion: tokenVersion ?? this.tokenVersion,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static const _unset = Object();
}

class PeriodStart {
  const PeriodStart({
    required this.id,
    required this.userId,
    required this.startedOn,
    required this.source,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final DateTime startedOn;
  final String source;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'startedOn': formatDateOnly(startedOn),
        'source': source,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };
}

class Product {
  const Product({
    required this.id,
    required this.userId,
    required this.name,
    required this.productClass,
    required this.actives,
    required this.isActive,
    required this.startedOn,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String productClass;
  final String actives;
  final bool isActive;
  final DateTime? startedOn;
  final DateTime createdAt;
  final DateTime updatedAt;

  engine.Product toEngineProduct() => engine.Product(
        id: id,
        name: name,
        productClass: productClass,
        startedOn: startedOn,
        isActive: isActive,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'productClass': productClass,
        'actives': actives,
        'isActive': isActive,
        'startedOn': startedOn == null ? null : formatDateOnly(startedOn!),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

class ScanBaseline {
  const ScanBaseline({
    required this.rednessMedian,
    required this.rednessMad,
    required this.shineMedian,
    required this.shineMad,
  });

  final double rednessMedian;
  final double rednessMad;
  final double shineMedian;
  final double shineMad;

  Map<String, Object?> toJson() => {
        'rednessMedian': rednessMedian,
        'rednessMad': rednessMad,
        'shineMedian': shineMedian,
        'shineMad': shineMad,
      };
}

class ScanQuality {
  const ScanQuality({
    required this.faceCentered,
    required this.poseDegrees,
    required this.lightingOk,
    required this.sharpness,
    required this.makeupWorn,
    required this.colorStats,
    required this.colorCastDelta,
    required this.anchorCheck,
  });

  final bool faceCentered;
  final double poseDegrees;
  final bool lightingOk;
  final double sharpness;
  final bool makeupWorn;
  final ColorStats? colorStats;
  final double? colorCastDelta;
  final AnchorCheck? anchorCheck;

  Map<String, Object?> toJson() => {
        'faceCentered': faceCentered,
        'poseDegrees': poseDegrees,
        'lightingOk': lightingOk,
        'sharpness': sharpness,
        'makeupWorn': makeupWorn,
        'colorStats': colorStats?.toJson(),
        'colorCastDelta': colorCastDelta,
        'anchorCheck': anchorCheck?.toJson(),
      };

  static ScanQuality fromJson(Map<String, dynamic> json) {
    final colorStats = ColorStats.tryFromJson(json['colorStats']);
    final anchorCheck = AnchorCheck.tryFromJson(json['anchorCheck']);
    return ScanQuality(
      faceCentered: _jsonBool(json['faceCentered']) ?? false,
      poseDegrees: (json['poseDegrees'] as num?)?.toDouble() ?? 0,
      lightingOk: _jsonBool(json['lightingOk']) ?? false,
      sharpness: (json['sharpness'] as num?)?.toDouble() ?? 0,
      makeupWorn: _jsonBool(json['makeupWorn']) ?? false,
      colorStats: colorStats,
      colorCastDelta: (json['colorCastDelta'] as num?)?.toDouble(),
      anchorCheck: anchorCheck,
    );
  }
}

class Scan {
  const Scan({
    required this.id,
    required this.userId,
    required this.takenAt,
    required this.takenOn,
    required this.cycleIndex,
    required this.cycleDay,
    required this.cycleLength,
    required this.daysToNext,
    required this.phase,
    required this.confidence,
    required this.tZoneRedness,
    required this.leftCheekRedness,
    required this.rightCheekRedness,
    required this.tZoneShine,
    required this.leftCheekShine,
    required this.rightCheekShine,
    required this.rednessZ,
    required this.shineZ,
    required this.rednessZByZone,
    required this.zonesAboveRedness,
    required this.baseline,
    required this.accepted,
    required this.rejectionReasons,
    required this.quality,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final DateTime takenAt;
  final DateTime takenOn;
  final int? cycleIndex;
  final int? cycleDay;
  final int? cycleLength;
  final int? daysToNext;
  final String phase;
  final String confidence;
  final double tZoneRedness;
  final double leftCheekRedness;
  final double rightCheekRedness;
  final double tZoneShine;
  final double leftCheekShine;
  final double rightCheekShine;
  final double? rednessZ;
  final double? shineZ;
  final Map<String, double> rednessZByZone;
  final int zonesAboveRedness;
  final ScanBaseline? baseline;
  final bool accepted;
  final List<String> rejectionReasons;
  final ScanQuality quality;
  final String? note;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'takenAt': takenAt.toUtc().toIso8601String(),
        'takenOn': formatDateOnly(takenOn),
        'cycleIndex': cycleIndex,
        'cycleDay': cycleDay,
        'cycleLength': cycleLength,
        'daysToNext': daysToNext,
        'phase': phase,
        'confidence': confidence,
        'zones': {
          'tZone': {
            'rednessAStarMean': tZoneRedness,
            'shineFraction': tZoneShine,
          },
          'leftCheek': {
            'rednessAStarMean': leftCheekRedness,
            'shineFraction': leftCheekShine,
          },
          'rightCheek': {
            'rednessAStarMean': rightCheekRedness,
            'shineFraction': rightCheekShine,
          },
        },
        'scores': {
          'available': rednessZ != null && shineZ != null,
          'rednessZ': rednessZ,
          'shineZ': shineZ,
          'rednessZByZone': rednessZByZone,
          'zonesAboveRedness': zonesAboveRedness,
        },
        'baseline': baseline?.toJson(),
        'accepted': accepted,
        'rejectionReasons': rejectionReasons,
        'quality': quality.toJson(),
        'note': note,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };
}

class DailyLog {
  const DailyLog({
    required this.id,
    required this.userId,
    required this.loggedOn,
    required this.kind,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final DateTime loggedOn;
  final String kind;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  DailyLog copyWith({
    String? kind,
    Object? note = _unset,
    DateTime? updatedAt,
  }) {
    return DailyLog(
      id: id,
      userId: userId,
      loggedOn: loggedOn,
      kind: kind ?? this.kind,
      note: identical(note, _unset) ? this.note : note as String?,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'loggedOn': formatDateOnly(loggedOn),
        'kind': kind,
        'note': note,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

class SavedCall {
  const SavedCall({
    required this.id,
    required this.userId,
    required this.day,
    required this.productId,
    required this.productName,
    required this.call,
    required this.reasonCode,
    required this.shortReason,
    required this.numbers,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final DateTime day;
  final String productId;
  final String productName;
  final String call;
  final String reasonCode;
  final String shortReason;
  final Map<String, Object?> numbers;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'day': formatDateOnly(day),
        'productId': productId,
        'productName': productName,
        'call': call,
        'reasonCode': reasonCode,
        'shortReason': shortReason,
        'numbers': numbers,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };
}

const _unset = Object();

bool? _jsonBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    if (value == 'true' || value == '1') return true;
    if (value == 'false' || value == '0') return false;
  }
  return null;
}

int readInt(Row row, String column) => (row[column] as num?)?.toInt() ?? 0;
int? readNullableInt(Row row, String column) => (row[column] as num?)?.toInt();
double readDouble(Row row, String column) =>
    (row[column] as num?)?.toDouble() ?? 0;
double? readNullableDouble(Row row, String column) =>
    (row[column] as num?)?.toDouble();
String readString(Row row, String column) => row[column] as String? ?? '';
String? readNullableString(Row row, String column) => row[column] as String?;
bool readBool(Row row, String column) => readInt(row, column) != 0;
DateTime readDateTime(Row row, String column) =>
    DateTime.parse(readString(row, column)).toUtc();

DateTime readDateOnlyRow(Row row, String column) {
  final parts = readString(row, column).split('-');
  return DateTime(
      int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

DateTime? readNullableDateOnlyRow(Row row, String column) {
  final value = readNullableString(row, column);
  if (value == null || value.isEmpty) return null;
  final parts = value.split('-');
  return DateTime(
      int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

Map<String, double> readZoneMap(String raw) {
  if (raw.isEmpty) return {};
  final decoded = jsonDecode(raw);
  if (decoded is! Map) return {};
  return decoded
      .map((key, value) => MapEntry(key.toString(), (value as num).toDouble()));
}

Map<String, Object?> readJsonObject(String? raw) {
  if (raw == null || raw.isEmpty) return {};
  final decoded = jsonDecode(raw);
  if (decoded is! Map) return {};
  return Map<String, Object?>.from(decoded);
}

List<String> readStringList(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) return [];
  return decoded.map((item) => item.toString()).toList();
}
