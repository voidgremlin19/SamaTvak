import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/ritu_theme.dart';
import 'ritu_widgets.dart';

enum OrbitArrangement { splash, rhythm, private, headsUp }

class FloatingWidget extends StatefulWidget {
  const FloatingWidget({
    super.key,
    required this.child,
    this.amplitude = 7,
    this.duration = const Duration(milliseconds: 3600),
  });

  final Widget child;
  final double amplitude;
  final Duration duration;

  @override
  State<FloatingWidget> createState() => _FloatingWidgetState();
}

class _FloatingWidgetState extends State<FloatingWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -widget.amplitude * t),
          child: child,
        );
      },
    );
  }
}

class MascotCircle extends StatelessWidget {
  const MascotCircle({
    super.key,
    required this.asset,
    required this.size,
    this.backgroundColor,
    this.shadow = RituShadows.md,
  });

  final String asset;
  final double size;
  final Color? backgroundColor;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? context.ritu.surfaceContainerLowest,
        shape: BoxShape.circle,
        boxShadow: shadow,
      ),
      child: ClipOval(
        child: Image.asset(asset, width: size, height: size, fit: BoxFit.cover),
      ),
    );
  }
}

class MascotMedallion extends StatelessWidget {
  const MascotMedallion({
    super.key,
    required this.asset,
    this.size = 96,
    this.radius = RituRadii.xl,
    this.shadow = RituShadows.md,
    this.amplitude = 6,
  });

  final String asset;
  final double size;
  final double radius;
  final List<BoxShadow> shadow;
  final double amplitude;

  @override
  Widget build(BuildContext context) {
    return FloatingWidget(
      amplitude: amplitude,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.ritu.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

class OrbitStage extends StatelessWidget {
  const OrbitStage({
    super.key,
    required this.asset,
    required this.arrangement,
    this.size = 256,
  });

  final String asset;
  final OrbitArrangement arrangement;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ringAngle = switch (arrangement) {
      OrbitArrangement.splash || OrbitArrangement.rhythm => 12.0,
      OrbitArrangement.private => -12.0,
      OrbitArrangement.headsUp => 6.0,
    };
    final innerAngle = switch (arrangement) {
      OrbitArrangement.splash || OrbitArrangement.rhythm => -12.0,
      OrbitArrangement.private => 12.0,
      OrbitArrangement.headsUp => -6.0,
    };
    final medallionSize = size * (176 / 256);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Transform.rotate(
              angle: ringAngle * math.pi / 180,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.ritu.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(size * (16 / 256)),
              child: Transform.rotate(
                angle: innerAngle * math.pi / 180,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.ritu.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (arrangement == OrbitArrangement.splash)
            Positioned.fill(child: _SplashArc(size: size)),
          ..._dotsFor(context, arrangement, size),
          FloatingWidget(
            amplitude: 7,
            child: MascotCircle(asset: asset, size: medallionSize),
          ),
          if (arrangement == OrbitArrangement.splash)
            Positioned(
              right: size * (8 / 256),
              bottom: -4,
              child: Transform.rotate(
                angle: 2 * math.pi / 180,
                child: RituPill(
                  label: 'Day 14 · Glow',
                  leading: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: context.ritu.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                  ),
                  textStyle: RituText.labelSm.copyWith(
                    color: context.ritu.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

List<Widget> _dotsFor(
  BuildContext context,
  OrbitArrangement arrangement,
  double size,
) {
  final scale = size / 256;
  Widget dot({
    double? left,
    double? right,
    double? top,
    double? bottom,
    double d = 10,
    Color? color,
  }) {
    return Positioned(
      left: left == null ? null : left * scale,
      right: right == null ? null : right * scale,
      top: top == null ? null : top * scale,
      bottom: bottom == null ? null : bottom * scale,
      child: Container(
        width: d * scale,
        height: d * scale,
        decoration: BoxDecoration(
          color: color ?? context.ritu.auroraBlush,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  return switch (arrangement) {
    OrbitArrangement.splash => const [],
    OrbitArrangement.rhythm => [
      dot(left: 123, top: 12, color: context.ritu.auroraBlush),
      dot(right: 20, bottom: 24, color: context.ritu.primaryContainer),
      dot(left: 16, top: 85, d: 8, color: context.ritu.auroraButter),
    ],
    OrbitArrangement.private => [
      dot(right: 32, top: 16, color: context.ritu.success),
      dot(left: 24, bottom: 20, color: context.ritu.primaryContainer),
    ],
    OrbitArrangement.headsUp => [
      dot(left: 40, top: 12, color: context.ritu.auroraBlush),
      dot(right: 32, bottom: 24, color: context.ritu.primaryContainer),
    ],
  };
}

class _SplashArc extends StatefulWidget {
  const _SplashArc({required this.size});

  final double size;

  @override
  State<_SplashArc> createState() => _SplashArcState();
}

class _SplashArcState extends State<_SplashArc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _SplashArcPainter(
            angle: _controller.value * 2 * math.pi,
            palette: context.ritu,
          ),
          size: Size.square(widget.size),
        );
      },
    );
  }
}

class _SplashArcPainter extends CustomPainter {
  const _SplashArcPainter({required this.angle, required this.palette});

  final double angle;
  final RituPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 240;
    canvas.save();
    canvas.scale(scale);
    canvas.translate(120, 120);
    canvas.rotate(angle);
    canvas.translate(-120, -120);

    final arcPaint = Paint()
      ..color = palette.primaryContainer
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: const Offset(120, 120), radius: 102);
    canvas.drawArc(rect, 0, 140 / 641 * 2 * math.pi, false, arcPaint);

    final dotPaint = Paint()..color = palette.auroraBlush;
    canvas.drawCircle(const Offset(120, 18), 6, dotPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashArcPainter oldDelegate) {
    return oldDelegate.angle != angle || oldDelegate.palette != palette;
  }
}

class CycleOrbitStage extends StatelessWidget {
  const CycleOrbitStage({
    super.key,
    required this.asset,
    this.size = 192,
    this.medallionSize = 144,
  });

  final String asset;
  final double size;
  final double medallionSize;

  @override
  Widget build(BuildContext context) {
    final ringSize = size;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(ringSize),
            painter: _CycleRingPainter(palette: context.ritu),
          ),
          FloatingWidget(
            amplitude: 5,
            child: MascotCircle(
              asset: asset,
              size: medallionSize,
              backgroundColor: context.ritu.surfaceContainerLow,
              shadow: const [],
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleRingPainter extends CustomPainter {
  const _CycleRingPainter({required this.palette});

  final RituPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 180;
    canvas.save();
    canvas.scale(scale);
    final ringPaint = Paint()
      ..color = palette.outlineVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(const Offset(90, 90), 82, ringPaint);
    final dotPaint = Paint()..color = palette.primaryContainer;
    canvas.drawCircle(const Offset(90, 8), 3.5, dotPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CycleRingPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

class MascotAvatar extends StatelessWidget {
  const MascotAvatar({
    super.key,
    required this.asset,
    this.size = 40,
    this.shadow = RituShadows.sm,
  });

  final String asset;
  final double size;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return MascotCircle(
      asset: asset,
      size: size,
      backgroundColor: context.ritu.surfaceContainerLowest,
      shadow: shadow,
    );
  }
}
