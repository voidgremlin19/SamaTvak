import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../data/models.dart';

class ScanAnalysisException implements Exception {
  const ScanAnalysisException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _LabPixel {
  const _LabPixel(this.l, this.a, this.b, this.x, this.y);

  final double l;
  final double a;
  final double b;
  final double x;
  final double y;

  double get chroma => math.sqrt(a * a + b * b);
}

class _ZoneBox {
  const _ZoneBox(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool contains(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;
}

const _tZoneBox = _ZoneBox(0.40, 0.16, 0.60, 0.64);
const _leftCheekBox = _ZoneBox(0.22, 0.48, 0.42, 0.72);
const _rightCheekBox = _ZoneBox(0.58, 0.48, 0.78, 0.72);
const _leftEyeBox = _ZoneBox(0.30, 0.32, 0.43, 0.46);
const _rightEyeBox = _ZoneBox(0.57, 0.32, 0.70, 0.46);

ScanMetricsPayload analyzeScanBytes(
  Uint8List bytes, {
  DateTime? takenAt,
  bool makeupWorn = false,
  String? note,
}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const ScanAnalysisException('That image could not be read.');
  }
  return analyzeScanImage(
    decoded,
    takenAt: takenAt,
    makeupWorn: makeupWorn,
    note: note,
  );
}

ScanMetricsPayload analyzeScanImage(
  img.Image source, {
  DateTime? takenAt,
  bool makeupWorn = false,
  String? note,
}) {
  final now = takenAt ?? DateTime.now();
  final baked = img.bakeOrientation(source);
  final longest = math.max(baked.width, baked.height);
  final img.Image work;
  if (longest > 256) {
    final scale = 256 / longest;
    work = img.copyResize(
      baked,
      width: math.max(1, (baked.width * scale).round()),
      height: math.max(1, (baked.height * scale).round()),
      interpolation: img.Interpolation.average,
    );
  } else {
    work = baked;
  }

  final width = work.width;
  final height = work.height;
  if (width < 8 || height < 8) {
    throw const ScanAnalysisException('That image is too small to analyse.');
  }

  final total = width * height;
  final skin = <_LabPixel>[];
  final leftEyeDark = <_LabPixel>[];
  final rightEyeDark = <_LabPixel>[];
  final eyeBright = <_LabPixel>[];
  var skinSumX = 0.0;
  var skinSumY = 0.0;

  final luma = Float64List(total);
  for (var y = 0; y < height; y++) {
    final ny = (y + 0.5) / height;
    for (var x = 0; x < width; x++) {
      final nx = (x + 0.5) / width;
      final pixel = work.getPixel(x, y);
      final r = pixel.r / 255.0;
      final g = pixel.g / 255.0;
      final b = pixel.b / 255.0;
      luma[y * width + x] = 0.299 * r + 0.587 * g + 0.114 * b;
      final inLeftEye = _leftEyeBox.contains(nx, ny);
      final inRightEye = _rightEyeBox.contains(nx, ny);
      if (inLeftEye || inRightEye) {
        final eyeLab = _rgbToLab(r, g, b);
        final eyePixel = _LabPixel(
          eyeLab.$1,
          eyeLab.$2,
          eyeLab.$3,
          nx,
          ny,
        );
        if (eyeLab.$1 < 45) {
          (inLeftEye ? leftEyeDark : rightEyeDark).add(eyePixel);
        }
        if (eyeLab.$1 > 50) {
          eyeBright.add(eyePixel);
        }
      }
      if (nx < 0.08 || nx > 0.92 || ny < 0.06 || ny > 0.94) continue;
      if (_looksLikeSkin(r, g, b)) {
        final lab = _rgbToLab(r, g, b);
        skin.add(_LabPixel(lab.$1, lab.$2, lab.$3, nx, ny));
        skinSumX += nx;
        skinSumY += ny;
      }
    }
  }

  final hasSkin = skin.isNotEmpty;
  final skinCentroidX = hasSkin ? skinSumX / skin.length : 0.5;
  final skinCentroidY = hasSkin ? skinSumY / skin.length : 0.5;
  final skinFraction = skin.length / total;
  final faceCentered =
      hasSkin &&
      skinFraction >= 0.05 &&
      skinCentroidX >= 0.32 &&
      skinCentroidX <= 0.68 &&
      skinCentroidY >= 0.22 &&
      skinCentroidY <= 0.74;

  final allStats = _averageLab(skin);
  final meanL = allStats.$1;
  final meanA = allStats.$2;
  final meanB = allStats.$3;

  final sortedL = skin.map((p) => p.l).toList()..sort();
  final brightThreshold = sortedL.isEmpty
      ? 78.0
      : math.max(
          72.0,
          sortedL[(sortedL.length * 0.8).floor().clamp(0, sortedL.length - 1)],
        );
  final shineThreshold = math.min(92.0, math.max(65.0, brightThreshold));

  final tZone = _zoneReading(skin, _tZoneBox, shineThreshold, allStats);
  final leftCheek = _zoneReading(skin, _leftCheekBox, shineThreshold, allStats);
  final rightCheek = _zoneReading(
    skin,
    _rightCheekBox,
    shineThreshold,
    allStats,
  );

  final skinChroma = math.sqrt(meanA * meanA + meanB * meanB);
  var scleraStats = allStats;
  var colorCastDelta = 0.0;
  var hasScleraReference = false;
  if (eyeBright.length >= 8) {
    final sorted = [...eyeBright]..sort((a, b) => a.chroma.compareTo(b.chroma));
    final take = math.max(8, (sorted.length * 0.15).round());
    final candidate = _averageLab(sorted.take(take).toList());
    final candidateChroma = math.sqrt(
      candidate.$2 * candidate.$2 + candidate.$3 * candidate.$3,
    );
    // Sclera is brighter and less chromatic than skin. If the lowest-chroma
    // bright eye pixels look like skin, no true white reference is visible.
    if (candidateChroma <= math.max(8.0, skinChroma * 0.8)) {
      scleraStats = candidate;
      colorCastDelta = candidateChroma;
      hasScleraReference = true;
    }
  }
  if (!hasScleraReference) {
    final bright = skin
        .where((p) => p.l >= shineThreshold - 4 && p.chroma < 40)
        .toList();
    scleraStats = bright.isNotEmpty ? _averageLab(bright) : allStats;
  }

  final poseDegrees = _estimatePoseDegrees(leftEyeDark, rightEyeDark);
  final sharpness = _sharpness(luma, width, height);
  final darkFraction = _fraction(luma, (v) => v < 0.2);
  final brightFraction = _fraction(luma, (v) => v > 0.96);
  final lightingOk =
      meanL >= 28 &&
      meanL <= 86 &&
      darkFraction < 0.35 &&
      brightFraction < 0.12;

  final quality = ScanQualityPayload(
    faceCentered: faceCentered,
    poseDegrees: _clamp(poseDegrees, -180, 180),
    lightingOk: lightingOk,
    sharpness: _clamp(sharpness, 0, 1),
    makeupWorn: makeupWorn,
    colorCastDelta: _clamp(colorCastDelta, 0, 200),
    colorStats: ColorStatsPayload(
      meanL: _clamp(hasSkin ? meanL : 50, 0, 100),
      meanA: _clamp(meanA, -128, 127),
      meanB: _clamp(meanB, -128, 127),
      scleraL: _clamp(scleraStats.$1, 0, 100),
      scleraA: _clamp(scleraStats.$2, -128, 127),
      scleraB: _clamp(scleraStats.$3, -128, 127),
    ),
  );

  return ScanMetricsPayload(
    takenAt: now,
    takenOn: formatYmd(now),
    zones: {'tZone': tZone, 'leftCheek': leftCheek, 'rightCheek': rightCheek},
    quality: quality,
    note: note,
  );
}

bool _looksLikeSkin(double r, double g, double b) {
  return r > 0.24 &&
      g > 0.14 &&
      b > 0.07 &&
      r > g &&
      r > b &&
      (r - g) > 0.035 &&
      (r - b) > 0.07 &&
      (r - g) < 0.55;
}

ZoneReading _zoneReading(
  List<_LabPixel> skin,
  _ZoneBox box,
  double shineThreshold,
  (double, double, double) fallback,
) {
  final pixels = skin.where((p) => box.contains(p.x, p.y)).toList();
  if (pixels.length < 8) {
    if (skin.isEmpty) {
      return ZoneReading(
        rednessAStarMean: _clamp(fallback.$2, -50, 100),
        shineFraction: 0,
      );
    }
    final fallbackPixels = skin;
    final avg = _averageLab(fallbackPixels);
    final shine =
        fallbackPixels.where((p) => p.l >= shineThreshold).length /
        fallbackPixels.length;
    return ZoneReading(
      rednessAStarMean: _clamp(avg.$2, -50, 100),
      shineFraction: _clamp(shine, 0, 1),
    );
  }
  final avg = _averageLab(pixels);
  final shine =
      pixels.where((p) => p.l >= shineThreshold).length / pixels.length;
  return ZoneReading(
    rednessAStarMean: _clamp(avg.$2, -50, 100),
    shineFraction: _clamp(shine, 0, 1),
  );
}

(double, double, double) _averageLab(List<_LabPixel> pixels) {
  if (pixels.isEmpty) return (50, 0, 0);
  var l = 0.0;
  var a = 0.0;
  var b = 0.0;
  for (final p in pixels) {
    l += p.l;
    a += p.a;
    b += p.b;
  }
  final n = pixels.length.toDouble();
  return (l / n, a / n, b / n);
}

double _estimatePoseDegrees(
  List<_LabPixel> leftEye,
  List<_LabPixel> rightEye,
) {
  if (leftEye.length < 4 || rightEye.length < 4) return 0;
  final left = _centroid(leftEye);
  final right = _centroid(rightEye);
  final dx = right.$1 - left.$1;
  final dy = right.$2 - left.$2;
  if (dx <= 0.04) return 0;
  final tilt = math.atan2(dy, dx) * 180 / math.pi;
  return tilt.clamp(-90.0, 90.0).toDouble();
}

(double, double) _centroid(List<_LabPixel> pixels) {
  var x = 0.0;
  var y = 0.0;
  for (final p in pixels) {
    x += p.x;
    y += p.y;
  }
  return (x / pixels.length, y / pixels.length);
}

double _sharpness(Float64List luma, int width, int height) {
  var sum = 0.0;
  var sumSq = 0.0;
  var count = 0;
  for (var y = 1; y < height - 1; y++) {
    for (var x = 1; x < width - 1; x++) {
      final center = luma[y * width + x];
      final lap =
          4 * center -
          luma[(y - 1) * width + x] -
          luma[(y + 1) * width + x] -
          luma[y * width + x - 1] -
          luma[y * width + x + 1];
      sum += lap;
      sumSq += lap * lap;
      count++;
    }
  }
  if (count == 0) return 0;
  final mean = sum / count;
  final variance = math.max(0.0, sumSq / count - mean * mean);
  return (math.sqrt(variance) * 14).clamp(0.0, 1.0);
}

double _fraction(Float64List values, bool Function(double) test) {
  if (values.isEmpty) return 0;
  var count = 0;
  for (final value in values) {
    if (test(value)) count++;
  }
  return count / values.length;
}

double _clamp(double value, double min, double max) {
  if (value.isNaN || value.isInfinite) return min;
  return value.clamp(min, max).toDouble();
}

(double, double, double) _rgbToLab(double r, double g, double b) {
  double linearize(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  final lr = linearize(r);
  final lg = linearize(g);
  final lb = linearize(b);

  final x = (0.4124564 * lr + 0.3575761 * lg + 0.1804375 * lb) / 0.95047;
  final y = 0.2126729 * lr + 0.7151522 * lg + 0.0721750 * lb;
  final z = (0.0193339 * lr + 0.1191920 * lg + 0.9503041 * lb) / 1.08883;

  double f(double t) =>
      t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  final fx = f(x);
  final fy = f(y);
  final fz = f(z);

  return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}
