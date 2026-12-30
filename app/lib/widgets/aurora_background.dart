import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/ritu_theme.dart';

enum AuroraScene {
  splash,
  welcomePrivate,
  welcomeHeadsUp,
  anchor,
  onboarding,
  scan,
  today,
  curve,
  shelf,
  scanResult,
  signup,
  notifications,
  period,
  rejected,
  breakout,
  checkIn,
  logChange,
  addProduct,
  settings,
}

class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.scene});

  final AuroraScene scene;

  @override
  Widget build(BuildContext context) {
    final orbs = _orbsFor(scene);
    return IgnorePointer(
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return Stack(
              children: [
                for (final orb in orbs)
                  Positioned(
                    left: orb.left ?? width - orb.size - (orb.right ?? 0),
                    top: orb.top ?? height - orb.size - (orb.bottom ?? 0),
                    width: orb.size,
                    height: orb.size,
                    child: RepaintBoundary(
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: 40,
                          sigmaY: 40,
                          tileMode: TileMode.decal,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: orb.color.withValues(alpha: orb.alpha),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Orb {
  const _Orb({
    required this.size,
    required this.color,
    required this.alpha,
    this.left,
    this.right,
    this.top,
    this.bottom,
  });

  final double size;
  final Color color;
  final double alpha;
  final double? left;
  final double? right;
  final double? top;
  final double? bottom;
}

List<_Orb> _orbsFor(AuroraScene scene) {
  const blush = RituColors.auroraBlush;
  const lavender = RituColors.auroraLavender;
  const butter = RituColors.auroraButter;

  return switch (scene) {
    AuroraScene.splash => const [
      _Orb(size: 288, color: blush, alpha: .45, left: -64, top: -64),
      _Orb(size: 320, color: lavender, alpha: .50, right: -80, top: 96),
      _Orb(size: 288, color: butter, alpha: .35, left: 40, bottom: -64),
    ],
    AuroraScene.welcomePrivate => const [
      _Orb(size: 288, color: lavender, alpha: .50, right: -48, top: -64),
      _Orb(size: 288, color: blush, alpha: .40, left: -80, top: 112),
      _Orb(size: 256, color: butter, alpha: .35, right: 32, bottom: -64),
    ],
    AuroraScene.welcomeHeadsUp => const [
      _Orb(size: 288, color: butter, alpha: .40, left: -48, top: -64),
      _Orb(size: 320, color: blush, alpha: .45, right: -80, top: 112),
      _Orb(size: 288, color: lavender, alpha: .45, left: 40, bottom: -64),
    ],
    AuroraScene.anchor => const [
      _Orb(size: 288, color: blush, alpha: .40, right: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, left: -64, top: 294),
      _Orb(size: 256, color: butter, alpha: .35, right: 32, bottom: -64),
    ],
    AuroraScene.onboarding => const [
      _Orb(size: 288, color: blush, alpha: .40, left: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, right: -64, top: 294),
      _Orb(size: 256, color: butter, alpha: .35, left: 40, bottom: -64),
    ],
    AuroraScene.scan => const [
      _Orb(size: 288, color: blush, alpha: .40, left: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, right: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, left: 32, bottom: -64),
    ],
    AuroraScene.today => const [
      _Orb(size: 288, color: lavender, alpha: .45, right: -48, top: -48),
      _Orb(size: 256, color: blush, alpha: .35, left: -64, top: 208),
    ],
    AuroraScene.curve => const [
      _Orb(size: 288, color: lavender, alpha: .45, left: -48, top: -48),
      _Orb(size: 256, color: blush, alpha: .35, right: -56, bottom: 112),
    ],
    AuroraScene.shelf => const [
      _Orb(size: 288, color: blush, alpha: .40, right: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, left: -64, top: 192),
      _Orb(size: 256, color: butter, alpha: .35, right: 32, bottom: 96),
    ],
    AuroraScene.scanResult => const [
      _Orb(size: 288, color: blush, alpha: .40, right: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, left: -64, top: 176),
      _Orb(size: 256, color: butter, alpha: .35, right: 32, bottom: -64),
    ],
    AuroraScene.signup => const [
      _Orb(size: 288, color: blush, alpha: .45, left: -64, top: -64),
      _Orb(size: 320, color: lavender, alpha: .50, right: -80, top: 96),
      _Orb(size: 288, color: butter, alpha: .35, left: 40, bottom: -64),
    ],
    AuroraScene.notifications => const [
      _Orb(size: 288, color: blush, alpha: .45, right: -64, top: -64),
      _Orb(size: 320, color: lavender, alpha: .50, left: -80, top: 112),
      _Orb(size: 288, color: butter, alpha: .35, right: 40, bottom: -64),
    ],
    AuroraScene.period => const [
      _Orb(size: 288, color: blush, alpha: .40, left: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, right: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, left: 40, bottom: -64),
    ],
    AuroraScene.rejected => const [
      _Orb(size: 288, color: blush, alpha: .45, right: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, left: -64, top: 128),
      _Orb(size: 256, color: butter, alpha: .35, right: 40, bottom: -64),
    ],
    AuroraScene.breakout => const [
      _Orb(size: 288, color: blush, alpha: .40, left: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, right: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, left: 32, bottom: -64),
    ],
    AuroraScene.checkIn => const [
      _Orb(size: 288, color: blush, alpha: .40, right: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, left: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, right: 32, bottom: -64),
    ],
    AuroraScene.logChange => const [
      _Orb(size: 288, color: blush, alpha: .40, left: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, right: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, left: 32, bottom: -64),
    ],
    AuroraScene.addProduct => const [
      _Orb(size: 288, color: blush, alpha: .40, right: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, left: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, right: 32, bottom: -64),
    ],
    AuroraScene.settings => const [
      _Orb(size: 288, color: blush, alpha: .40, left: -48, top: -48),
      _Orb(size: 288, color: lavender, alpha: .45, right: -64, top: 160),
      _Orb(size: 256, color: butter, alpha: .35, left: 32, bottom: 96),
    ],
  };
}
