import 'dart:math';

class ZoneMetric {
  final double rednessAStarMean;
  final double shineFraction;
  const ZoneMetric(
      {required this.rednessAStarMean, required this.shineFraction});
}

class ScanMetrics {
  final ZoneMetric tZone;
  final ZoneMetric leftCheek;
  final ZoneMetric rightCheek;
  final DateTime takenAt;

  const ScanMetrics({
    required this.tZone,
    required this.leftCheek,
    required this.rightCheek,
    required this.takenAt,
  });

  Map<String, double> get rednessByZone => {
        't_zone': tZone.rednessAStarMean,
        'left_cheek': leftCheek.rednessAStarMean,
        'right_cheek': rightCheek.rednessAStarMean,
      };

  double get shine => tZone.shineFraction;
}

class Baseline {
  final double rednessMedian;
  final double rednessMad;
  final double shineMedian;
  final double shineMad;

  const Baseline({
    required this.rednessMedian,
    required this.rednessMad,
    required this.shineMedian,
    required this.shineMad,
  });
}

class ScanZScores {
  final double rednessZ;
  final double shineZ;
  final Map<String, double> rednessZByZone;
  final int zonesAboveRedness;

  const ScanZScores({
    required this.rednessZ,
    required this.shineZ,
    required this.rednessZByZone,
    required this.zonesAboveRedness,
  });
}

double _median(List<double> values) {
  if (values.isEmpty) return 0;
  final s = [...values]..sort();
  final mid = s.length ~/ 2;
  if (s.length.isOdd) return s[mid];
  return (s[mid - 1] + s[mid]) / 2.0;
}

double _mad(List<double> values, double med) {
  if (values.isEmpty) return 0;
  final dev = values.map((v) => (v - med).abs()).toList();
  return _median(dev);
}

const kRednessMadScaleFloor = 1.0;
const kShineMadScaleFloor = 0.01;

double robustZ(double value, double median, double mad, {double floor = 1e-6}) {
  final scale = max(mad * 1.4826, floor);
  return (value - median) / scale;
}

Baseline computeBaseline(List<ScanMetrics> recent) {
  if (recent.isEmpty) {
    return const Baseline(
        rednessMedian: 0, rednessMad: 0, shineMedian: 0, shineMad: 0);
  }
  final rednessValues = <double>[];
  for (final s in recent) {
    rednessValues.addAll(s.rednessByZone.values);
  }
  final shineValues = recent.map((s) => s.shine).toList();
  final rMed = _median(rednessValues);
  final sMed = _median(shineValues);
  return Baseline(
    rednessMedian: rMed,
    rednessMad: _mad(rednessValues, rMed),
    shineMedian: sMed,
    shineMad: _mad(shineValues, sMed),
  );
}

ScanZScores computeZScores(ScanMetrics scan, Baseline base,
    {double rednessZoneThreshold = 1.0}) {
  final byZone = <String, double>{};
  for (final e in scan.rednessByZone.entries) {
    byZone[e.key] = robustZ(
      e.value,
      base.rednessMedian,
      base.rednessMad,
      floor: kRednessMadScaleFloor,
    );
  }
  final rednessZ = byZone.values.reduce(max);
  final zonesAbove =
      byZone.values.where((z) => z >= rednessZoneThreshold).length;
  final shineZ = robustZ(
    scan.shine,
    base.shineMedian,
    base.shineMad,
    floor: kShineMadScaleFloor,
  );
  return ScanZScores(
    rednessZ: rednessZ,
    shineZ: shineZ,
    rednessZByZone: byZone,
    zonesAboveRedness: zonesAbove,
  );
}

List<double> rgbToLab(int r, int g, int b) {
  double lin(double c) {
    final v = c / 255.0;
    return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  final rl = lin(r.toDouble());
  final gl = lin(g.toDouble());
  final bl = lin(b.toDouble());

  var x = rl * 0.4124564 + gl * 0.3575761 + bl * 0.1804375;
  var y = rl * 0.2126729 + gl * 0.7151522 + bl * 0.0721750;
  var z = rl * 0.0193339 + gl * 0.1191920 + bl * 0.9503041;

  x /= 0.95047;
  y /= 1.00000;
  z /= 1.08883;

  double f(double t) => t > 0.008856
      ? pow(t, 1.0 / 3.0).toDouble()
      : (7.787 * t) + (16.0 / 116.0);
  final fx = f(x);
  final fy = f(y);
  final fz = f(z);
  final l = (116.0 * fy) - 16.0;
  final a = 500.0 * (fx - fy);
  final bStar = 200.0 * (fy - fz);
  return [l, a, bStar];
}

bool isShinyPixel(int r, int g, int b,
    {double lThreshold = 75.0, double chromaThreshold = 12.0}) {
  final lab = rgbToLab(r, g, b);
  final chroma = sqrt(lab[1] * lab[1] + lab[2] * lab[2]);
  return lab[0] >= lThreshold && chroma <= chromaThreshold;
}
