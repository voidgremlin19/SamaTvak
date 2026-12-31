import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:ritu_app/scan/scan_analyzer.dart';

img.Image _syntheticFace() {
  final image = img.Image(width: 128, height: 160);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final dx = (x - 64) / 36;
      final dy = (y - 80) / 52;
      if (dx * dx + dy * dy <= 1) {
        image.setPixelRgb(x, y, 210, 165, 135);
      } else {
        image.setPixelRgb(x, y, 100, 100, 100);
      }
    }
  }
  for (final eyeX in [50, 78]) {
    for (var y = 68; y < 75; y++) {
      for (var x = eyeX - 5; x <= eyeX + 5; x++) {
        final dx = (x - eyeX) / 5;
        final dy = (y - 71) / 3.5;
        if (dx * dx + dy * dy <= 1) {
          image.setPixelRgb(x, y, 55, 40, 35);
        }
      }
    }
  }
  return image;
}

void main() {
  test('analyzeScanBytes rejects unreadable bytes', () {
    expect(
      () => analyzeScanBytes(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<ScanAnalysisException>()),
    );
  });

  test('analyzeScanImage throws on tiny images', () {
    expect(
      () => analyzeScanImage(img.Image(width: 4, height: 4)),
      throwsA(isA<ScanAnalysisException>()),
    );
  });

  test('analyzeScanImage returns numeric zone readings', () {
    final payload = analyzeScanImage(
      _syntheticFace(),
      makeupWorn: true,
      note: '  morning scan  ',
      takenAt: DateTime.utc(2026, 12, 28, 10),
    );
    expect(payload.takenOn, '2026-12-28');
    expect(
      payload.zones.keys,
      containsAll(['tZone', 'leftCheek', 'rightCheek']),
    );
    expect(payload.quality.makeupWorn, isTrue);
    expect(payload.quality.faceCentered, isTrue);
    expect(payload.quality.lightingOk, isTrue);
    expect(payload.quality.poseDegrees.abs(), lessThanOrEqualTo(10));
    expect(payload.quality.colorCastDelta, lessThanOrEqualTo(10));
    for (final zone in payload.zones.values) {
      expect(zone.rednessAStarMean, inInclusiveRange(-50, 100));
      expect(zone.shineFraction, inInclusiveRange(0, 1));
    }
    final json = payload.toJson();
    expect(json['note'], 'morning scan');
    expect(json['zones'], isA<Map<String, Object?>>());
    expect(json.containsKey('bytes'), isFalse);
  });
}
