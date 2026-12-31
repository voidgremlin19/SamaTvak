import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../navigation/ritu_routes.dart';
import '../scan/scan_analyzer.dart';
import '../state/ritu_controller.dart';
import '../state/ritu_scope.dart';
import '../theme/ritu_theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/ritu_extras.dart';
import '../widgets/ritu_scaffold.dart';
import '../widgets/ritu_widgets.dart';

class ScanArgs {
  const ScanArgs({this.isAnchor = false});

  final bool isAnchor;
}

class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key, this.isAnchor = false});

  final bool isAnchor;

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _makeupWorn = false;
  bool _busy = false;
  String? _error;

  Future<void> _submitBytes(Uint8List bytes) async {
    final payload = analyzeScanBytes(bytes, makeupWorn: _makeupWorn);
    if (!mounted) return;
    final controller = RituScope.of(context);
    final scan = await controller.submitScan(payload);
    if (!mounted) return;
    if (scan.accepted && widget.isAnchor) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil(RituRoutes.today, (route) => false);
    } else if (scan.accepted) {
      Navigator.of(context)
          .pushReplacementNamed(RituRoutes.scanResult, arguments: scan);
    } else {
      Navigator.of(context)
          .pushReplacementNamed(RituRoutes.scanRejected, arguments: scan);
    }
  }

  Future<void> _captureGallery() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (photo == null) return;
      await _submitBytes(await photo.readAsBytes());
    } on ScanAnalysisException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _captureCamera() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await Navigator.of(context).push<Uint8List>(
        PageRouteBuilder<Uint8List>(
          settings: const RouteSettings(name: '/scan/camera'),
          opaque: true,
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 180),
          pageBuilder: (_, _, _) =>
              CameraCaptureScreen(isAnchor: widget.isAnchor),
        ),
      );
      if (bytes == null || bytes.isEmpty) return;
      await _submitBytes(bytes);
    } on ScanAnalysisException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = RituScope.of(context);
    final cycle = controller.today?.cycle;
    final cycleLabel = cycle?.cycleDay != null
        ? 'Day ${cycle!.cycleDay} · ${cycle.phaseName}'
        : 'Cycle learning';
    final confidence = confidenceLabel(cycle?.confidence ?? 'low');

    return RituScaffold(
      aurora: AuroraScene.scan,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      sectionSpacing: RituSpacing.md,
      footerTop: RituSpacing.xs,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RituSpacing.md,
        children: [
          RituCard(
            padding: const EdgeInsets.all(RituSpacing.lg),
            shadow: RituShadows.md,
            child: Column(
              spacing: RituSpacing.md,
              children: [
                const _PulseRing(
                  child: SizedBox(
                    width: 224,
                    height: 288,
                    child: _FaceGuideOval(),
                  ),
                ),
                Text(
                  widget.isAnchor
                      ? 'Take your anchor scan'
                      : 'Fit your face in the oval',
                  textAlign: TextAlign.center,
                  style: RituText.titleMd,
                ),
                Text(
                  'The photo is analysed on this device and discarded. Only numeric readings are uploaded.',
                  textAlign: TextAlign.center,
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
                Column(
                  spacing: RituSpacing.sm,
                  children: const [
                    _TipTile(
                      icon: Symbols.wb_sunny,
                      label: 'Face a bright window — no overhead or coloured light',
                    ),
                    _TipTile(
                      icon: Symbols.center_focus_strong,
                      label: 'Keep your face centred at eye level, hair off your face',
                    ),
                    _TipTile(
                      icon: Symbols.motion_photos_off,
                      label: 'Hold still for a sharp, well-lit frame',
                    ),
                  ],
                ),
              ],
            ),
          ),
          RituCard(
            padding: const EdgeInsets.symmetric(
              horizontal: RituSpacing.md,
              vertical: RituSpacing.sm,
            ),
            child: Row(
              spacing: RituSpacing.md,
              children: [
                IconBadge(
                  icon: Symbols.brush,
                  size: 36,
                  iconSize: 15,
                  backgroundColor: context.ritu.surfaceContainerLow,
                  iconColor: context.ritu.onSurfaceVariant,
                ),
                Expanded(
                  child: Text(
                    'Wearing makeup for this scan?',
                    style: RituText.bodyMd,
                  ),
                ),
                RituToggle(
                  value: _makeupWorn,
                  semanticLabel: 'Makeup worn today',
                  onChanged: _busy
                      ? (_) {}
                      : (value) => setState(() => _makeupWorn = value),
                ),
              ],
            ),
          ),
          if (_error != null)
            RituCard(
              color: context.ritu.error.withValues(alpha: 0.08),
              shadow: const [],
              child: Text(
                _error!,
                style: RituText.bodyMd.copyWith(color: context.ritu.error),
              ),
            ),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RituSpacing.md),
        child: Column(
          spacing: RituSpacing.sm,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Pressable(
                  onTap: _busy ? null : _captureGallery,
                  semanticLabel: 'Choose photo from gallery',
                  child: RituPill(
                    label: 'Gallery',
                    foregroundColor: context.ritu.onSurfaceVariant,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Capture skin scan',
                  child: Pressable(
                    onTap: _busy ? null : _captureCamera,
                    child: Opacity(
                      opacity: _busy ? 0.5 : 1,
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: context.ritu.primaryContainer,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.ritu.surfaceContainerLowest,
                            width: 4,
                          ),
                          boxShadow: RituShadows.md,
                        ),
                        alignment: Alignment.center,
                        child: _busy
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: context.ritu.onPrimaryContainer,
                                ),
                              )
                            : RituIcon(
                                Symbols.photo_camera,
                                size: 20,
                                color: context.ritu.onPrimaryContainer,
                              ),
                      ),
                    ),
                  ),
                ),
                Pressable(
                  onTap: _busy
                      ? null
                      : () => showRituSnack(
                          context,
                          'Use the same natural light each time. Photos stay on-device and are discarded after numeric analysis.',
                        ),
                  semanticLabel: 'Scan help',
                  child: RituPill(
                    label: 'Help',
                    foregroundColor: context.ritu.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            Text(
              _busy ? 'Analysing on-device…' : 'Raw image stays on this device',
              textAlign: TextAlign.center,
              style: RituText.labelSm.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconCircleButton(
              icon: Symbols.close,
              semanticLabel: 'Close camera',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            RituPill(
              label: cycleLabel,
              foregroundColor: context.ritu.onSurface,
              textStyle: RituText.labelSm.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              leading: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: context.ritu.primaryContainer,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            RituPill(
              label: confidence,
              shadow: false,
              backgroundColor: context.ritu.tertiaryContainer,
              foregroundColor: context.ritu.onTertiaryContainer,
              padding: const EdgeInsets.symmetric(
                horizontal: RituSpacing.md,
                vertical: RituSpacing.xs,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key, this.isAnchor = false});

  final bool isAnchor;

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _loading = true;
  bool _switching = false;
  bool _capturing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startCamera(preferFront: true);
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
    super.dispose();
  }

  Future<void> _startCamera({int? index, bool preferFront = false}) async {
    if (_capturing) return;
    if (mounted) {
      setState(() {
        _loading = true;
        _switching = index != null;
        _error = null;
      });
    }
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
        if (!mounted) return;
      }
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _loading = false;
            _switching = false;
            _error = 'No camera was found on this device.';
          });
        }
        return;
      }
      var target = index ?? _cameraIndex;
      if (index == null && preferFront) {
        final front = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
        );
        target = front >= 0 ? front : 0;
        _cameraIndex = target;
      }
      if (target < 0 || target >= _cameras.length) target = 0;

      final previous = _controller;
      _controller = null;
      if (previous != null) await previous.dispose();
      if (!mounted) return;

      final controller = CameraController(
        _cameras[target],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _cameraIndex = target;
        _loading = false;
        _switching = false;
      });
    } on CameraException catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _switching = false;
          _error = _cameraErrorMessage(error);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _switching = false;
          _error = 'Could not open the camera. Allow camera access and make sure no other app is using it.';
        });
      }
    }
  }

  String _cameraErrorMessage(CameraException error) {
    final code = error.code.toLowerCase();
    if (code.contains('denied') ||
        code.contains('permission') ||
        code.contains('restricted') ||
        code.contains('notallowed')) {
      return 'Camera access is blocked. Allow camera permission in your browser or device settings, then try again.';
    }
    if (code.contains('notfound') ||
        code.contains('no_camera') ||
        code.contains('unsupported')) {
      return 'No usable camera was found on this device.';
    }
    return 'Could not open the camera. Check camera permission and try again.';
  }

  Future<void> _switchCamera() async {
    if (_switching || _capturing || _loading || _cameras.length < 2) return;
    final next = (_cameraIndex + 1) % _cameras.length;
    await _startCamera(index: next);
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || _capturing || _loading || _switching) return;
    setState(() {
      _capturing = true;
      _error = null;
    });
    try {
      final photo = await controller.takePicture();
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        throw StateError('Empty capture');
      }
      Navigator.of(context).pop(bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _capturing = false;
        _error = 'Could not capture the photo. Hold still and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready =
        controller != null &&
        controller.value.isInitialized &&
        !_loading &&
        !_switching;
    final screen = MediaQuery.sizeOf(context);
    final ovalHeight = math.min(330.0, screen.height * 0.46);
    final ovalWidth = math.min(250.0, ovalHeight * 0.76);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ready)
              _CoverCameraPreview(controller: controller)
            else
              const ColoredBox(color: Colors.black),
            if (ready)
              IgnorePointer(
                child: Align(
                  alignment: const Alignment(0, -0.08),
                  child: SizedBox(
                    width: ovalWidth,
                    height: ovalHeight,
                    child: const CustomPaint(painter: _FaceOvalGuidePainter()),
                  ),
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(RituSpacing.md),
                child: Row(
                  children: [
                    IconCircleButton(
                      icon: Symbols.close,
                      semanticLabel: 'Close camera',
                      onTap: _capturing
                          ? null
                          : () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(RituRadii.full),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: RituSpacing.md,
                          vertical: RituSpacing.xs,
                        ),
                        child: Text(
                          widget.isAnchor ? 'Anchor face scan' : 'Face scan',
                          style: RituText.labelSm.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!ready)
              Center(child: _buildUnavailable(context))
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.74),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      RituSpacing.lg,
                      RituSpacing.xl,
                      RituSpacing.lg,
                      RituSpacing.lg,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: RituSpacing.md,
                      children: [
                        if (_error != null)
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: RituText.bodyMd.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        Text(
                          'Fit your face in the oval and hold still',
                          textAlign: TextAlign.center,
                          style: RituText.bodyMd.copyWith(color: Colors.white),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(width: 40),
                            Semantics(
                              button: true,
                              label: 'Capture face photo',
                              child: Pressable(
                                onTap: _capturing ? null : _takePicture,
                                semanticLabel: 'Capture face photo',
                                child: Container(
                                  width: 76,
                                  height: 76,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.65,
                                      ),
                                      width: 4,
                                    ),
                                    boxShadow: RituShadows.md,
                                  ),
                                  alignment: Alignment.center,
                                  child: _capturing
                                      ? SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 3,
                                            color: context.ritu.primary,
                                          ),
                                        )
                                      : Container(
                                          width: 54,
                                          height: 54,
                                          decoration: BoxDecoration(
                                            color: context.ritu.primaryContainer,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: RituIcon(
                                            Symbols.photo_camera,
                                            size: 24,
                                            color:
                                                context.ritu.onPrimaryContainer,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 40,
                              child: _cameras.length > 1
                                  ? IconCircleButton(
                                      icon: Symbols.cameraswitch,
                                      semanticLabel: 'Switch camera',
                                      onTap: _switching ? null : _switchCamera,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                        Text(
                          'Photo stays on this device and is discarded after numeric analysis.',
                          textAlign: TextAlign.center,
                          style: RituText.labelSm.copyWith(
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnavailable(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(RituSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: RituSpacing.md,
        children: [
          if (_loading) ...[
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Colors.white,
              ),
            ),
            Text(
              widget.isAnchor
                  ? 'Opening camera for your anchor scan…'
                  : 'Opening camera…',
              textAlign: TextAlign.center,
              style: RituText.titleMd.copyWith(color: Colors.white),
            ),
            Text(
              'Allow camera access when your browser or device asks.',
              textAlign: TextAlign.center,
              style: RituText.bodyMd.copyWith(color: Colors.white70),
            ),
          ] else ...[
            const Icon(Symbols.no_photography, size: 40, color: Colors.white70),
            Text(
              'Camera unavailable',
              textAlign: TextAlign.center,
              style: RituText.titleMd.copyWith(color: Colors.white),
            ),
            Text(
              _error ?? 'Could not open the camera.',
              textAlign: TextAlign.center,
              style: RituText.bodyMd.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: RituSpacing.xs),
            PrimaryButton(
              label: 'Try again',
              icon: Symbols.refresh,
              onTap: () => _startCamera(index: _cameraIndex),
            ),
            SecondaryPillButton(
              label: 'Cancel',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ],
      ),
    );
  }
}

class _CoverCameraPreview extends StatelessWidget {
  const _CoverCameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final ratio = controller.value.aspectRatio;
    return LayoutBuilder(
      builder: (context, constraints) {
        var width = constraints.maxWidth;
        var height = width / ratio;
        if (height < constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * ratio;
        }
        return ClipRect(
          child: OverflowBox(
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: CameraPreview(controller),
          ),
        );
      },
    );
  }
}

class _FaceOvalGuidePainter extends CustomPainter {
  const _FaceOvalGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 2.0;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    final path = Path()..addOval(rect);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    const dash = 10.0;
    const gap = 7.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaceOvalGuidePainter oldDelegate) => false;
}

class _TipTile extends StatelessWidget {
  const _TipTile({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: RituSpacing.sm,
        vertical: RituSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.ritu.surfaceContainerLow,
        borderRadius: BorderRadius.circular(RituRadii.lg),
      ),
      child: Row(
        spacing: RituSpacing.sm,
        children: [
          RituIcon(icon, size: 14, color: context.ritu.primary),
          Expanded(
            child: Text(
              label,
              style: RituText.labelSm.copyWith(color: context.ritu.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseRing extends StatefulWidget {
  const _PulseRing({required this.child});

  final Widget child;

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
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
    if (MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Opacity(
          opacity: 0.85 + 0.15 * t,
          child: Transform.scale(scale: 1 + 0.03 * t, child: child),
        );
      },
    );
  }
}

class _FaceGuideOval extends StatelessWidget {
  const _FaceGuideOval();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.ritu.surfaceContainerLow,
        borderRadius: BorderRadius.circular(112),
        border: Border.all(color: context.ritu.primaryContainer, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: context.ritu.auroraLavender.withValues(alpha: 0.2)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: RituSpacing.md,
              children: [
                DashedOval(
                  width: 112,
                  height: 48,
                  color: context.ritu.primaryContainer.withValues(alpha: 0.8),
                  child: Text(
                    'T-zone',
                    style: RituText.labelSm.copyWith(color: context.ritu.primary),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: RituSpacing.md,
                  children: [
                    DashedOval(
                      width: 64,
                      height: 80,
                      color: context.ritu.secondaryContainer,
                      child: Text(
                        'L',
                        style: RituText.labelSm.copyWith(
                          color: context.ritu.secondary,
                        ),
                      ),
                    ),
                    DashedOval(
                      width: 64,
                      height: 80,
                      color: context.ritu.secondaryContainer,
                      child: Text(
                        'R',
                        style: RituText.labelSm.copyWith(
                          color: context.ritu.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashedOval extends StatelessWidget {
  const DashedOval({
    super.key,
    required this.width,
    required this.height,
    required this.color,
    this.fillColor = const Color(0x99FFFFFF),
    this.strokeWidth = 2,
    this.child,
  });

  final double width;
  final double height;
  final Color color;
  final Color fillColor;
  final double strokeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        foregroundPainter: _DashedOvalPainter(
          color: color,
          strokeWidth: strokeWidth,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _DashedOvalPainter extends CustomPainter {
  const _DashedOvalPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final radius = Radius.circular((size.height - strokeWidth) / 2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, radius));

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOvalPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

class ScanResultScreen extends StatelessWidget {
  const ScanResultScreen({super.key, this.scan});

  final ScanRecord? scan;

  @override
  Widget build(BuildContext context) {
    return RituDataGate(
      aurora: AuroraScene.scanResult,
      builder: (context, controller) {
        final record = scan ?? controller.today?.scan;
        if (record == null) {
          return RituScaffold(
            aurora: AuroraScene.scanResult,
            footer: PrimaryButton(
              label: 'Take a scan',
              onTap: () =>
                  Navigator.of(context).pushReplacementNamed(RituRoutes.scan),
            ),
            children: const [
              Text('No scan yet', style: RituText.headlineLgMobile),
            ],
          );
        }
        final today = controller.today;
        PlanCall? planCall;
        if (today != null) {
          for (final call in today.plan) {
            if (call.action == 'pause' || call.action == 'swap') {
              planCall = call;
              break;
            }
          }
        }
        return RituScaffold(
          aurora: AuroraScene.scanResult,
          topPadding: RituSpacing.lg,
          bottomPadding: RituSpacing.lg,
          sectionSpacing: RituSpacing.md,
          footerTop: RituSpacing.sm,
          footer: PrimaryButton(
            label: "See today's plan",
            onTap: () => Navigator.of(context)
                .pushNamedAndRemoveUntil(RituRoutes.today, (route) => false),
          ),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RituSpacing.sm,
              children: [
                RituPill(
                  label: 'Scan saved · Numbers only',
                  foregroundColor: context.ritu.onSurfaceVariant,
                  leading: RituIcon(
                    Symbols.check_circle,
                    size: 13,
                    color: context.ritu.success,
                    fill: 1,
                  ),
                ),
                Text(
                  record.cycleDay != null
                      ? 'Day ${record.cycleDay}\ncompared to your baseline'
                      : 'Scan saved\nbaseline building',
                  style: RituText.headlineLgMobile,
                ),
                Text(
                  'The photo stayed on your device and was discarded.',
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (record.scores.available) ...[
              RituCard(
                padding: const EdgeInsets.all(RituSpacing.lg),
                child: Column(
                  spacing: RituSpacing.sm,
                  children: [
                    Text('Redness heat by zone', style: RituText.titleMd),
                    Text(
                      'Heat = today vs your rolling baseline',
                      textAlign: TextAlign.center,
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              RituCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RituSpacing.md,
                  children: [
                    Text('Zone readings (z-score)', style: RituText.titleMd),
                    for (final entry in const [
                      ('tZone', 'T-zone'),
                      ('leftCheek', 'Left cheek'),
                      ('rightCheek', 'Right cheek'),
                    ])
                      if (record.scores.rednessZByZone[entry.$1] != null)
                        _zoneFromZ(
                          context,
                          entry.$2,
                          record.scores.rednessZByZone[entry.$1]!,
                        )
                      else
                        _ZoneReading(
                          label: entry.$2,
                          value: 'No z-score',
                          valueColor: context.ritu.onSurfaceVariant,
                          progress: 0,
                          progressColor: context.ritu.surfaceVariant,
                        ),
                  ],
                ),
              ),
            ] else ...[
              RituCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RituSpacing.md,
                  children: [
                    Text('Raw zone readings', style: RituText.titleMd),
                    for (final entry in const [
                      ('tZone', 'T-zone'),
                      ('leftCheek', 'Left cheek'),
                      ('rightCheek', 'Right cheek'),
                    ])
                      if (record.zones[entry.$1] != null)
                        _ZoneReading(
                          label: entry.$2,
                          value:
                              'redness a* ${record.zones[entry.$1]!.rednessAStarMean.toStringAsFixed(1)} · shine ${(record.zones[entry.$1]!.shineFraction * 100).round()}%',
                          valueColor: context.ritu.onSurfaceVariant,
                          progress: record.zones[entry.$1]!.shineFraction,
                          progressColor: context.ritu.primaryContainer,
                        ),
                    Text(
                      'Scores unlock after 7 accepted scans. This accepted scan is saved and counts toward your baseline.',
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            RituCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RituSpacing.md,
                children: [
                  IconBadge(
                    icon: Symbols.spa,
                    size: 40,
                    iconSize: 16,
                    radius: RituRadii.md,
                    backgroundColor: Color(0x80FAB8CB),
                    iconColor: RituColors.secondary,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: RituSpacing.xs,
                      children: [
                        Text('What this means today', style: RituText.titleMd),
                        Text(
                          planCall != null
                              ? '${actionLabel(planCall.action)} ${planCall.productName} — ${planCall.shortReason}.'
                              : 'No product changes are called from this scan right now.',
                          style: RituText.bodyMd.copyWith(
                            color: context.ritu.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _zoneFromZ(BuildContext context, String label, double z) {
    final elevated = z >= 1.0;
    final watch = z >= 0.5 && !elevated;
    final status = elevated
        ? 'elevated'
        : watch
        ? 'watch'
        : 'calm';
    final color = elevated
        ? context.ritu.secondary
        : watch
        ? context.ritu.warning
        : context.ritu.success;
    final sign = z >= 0 ? '+' : '';
    return _ZoneReading(
      label: label,
      value: 'z $sign${z.toStringAsFixed(1)} · $status',
      valueColor: color,
      progress: ((z + 1) / 3.5).clamp(0.0, 1.0),
      progressColor: elevated
          ? context.ritu.secondaryContainer
          : watch
          ? context.ritu.tertiaryContainer
          : context.ritu.success,
    );
  }
}

class _ZoneReading extends StatelessWidget {
  const _ZoneReading({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.progress,
    required this.progressColor,
  });

  final String label;
  final String value;
  final Color valueColor;
  final double progress;
  final Color progressColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RituSpacing.xs,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: RituText.bodyMd),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: RituText.labelSm.copyWith(
                  color: valueColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        RituProgressBar(
          value: progress,
          height: 8,
          color: progressColor,
          backgroundColor: context.ritu.surfaceVariant,
        ),
      ],
    );
  }
}

class ScanRejectedScreen extends StatelessWidget {
  const ScanRejectedScreen({super.key, this.scan});

  final ScanRecord? scan;

  static ({
    IconData icon,
    Color background,
    Color color,
    String title,
    String description,
  })
  _issue(BuildContext context, String reason) {
    switch (reason) {
      case 'face_not_centered':
        return (
          icon: Symbols.center_focus_strong,
          background: const Color(0x80FAB8CB),
          color: RituColors.secondary,
          title: "Face wasn't centred",
          description: 'Fit your whole face inside the oval, facing forward.',
        );
      case 'head_pose':
        return (
          icon: Symbols.screen_rotation,
          background: const Color(0x80FAB8CB),
          color: RituColors.secondary,
          title: 'Face is tilted — over 10°',
          description: 'Hold the phone steady at eye level.',
        );
      case 'lighting':
        return (
          icon: Symbols.light_mode,
          background: const Color(0xB3FFDDB9),
          color: RituColors.warning,
          title: 'Lighting is too dim or uneven',
          description: 'Face a bright window without strong overhead light.',
        );
      case 'sharpness':
        return (
          icon: Symbols.blur_on,
          background: const Color(0x73C4C0FF),
          color: RituColors.primary,
          title: 'Photo was too soft',
          description:
              'Hold still, clean the lens, and keep the camera steady.',
        );
      case 'makeup_worn':
        return (
          icon: Symbols.brush,
          background: const Color(0xB3FFDDB9),
          color: RituColors.tertiary,
          title: 'Makeup can skew colour readings',
          description: 'Retake without makeup for a clean comparison.',
        );
      case 'color_cast':
        return (
          icon: Symbols.palette,
          background: const Color(0xB3FFDDB9),
          color: RituColors.warning,
          title: 'Colour cast is too strong',
          description: 'Use natural light and avoid coloured lamps or filters.',
        );
      case 'color_band':
        return (
          icon: Symbols.tune,
          background: const Color(0x80FAB8CB),
          color: RituColors.secondary,
          title: "Lighting doesn't match your anchor",
          description: 'Stand where you took your anchor scan.',
        );
      default:
        return (
          icon: Symbols.error,
          background: const Color(0xB3FFDDB9),
          color: RituColors.warning,
          title: 'Scan needs a retake',
          description: 'Check your light, framing, and makeup, then try again.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = scan ?? RituScope.of(context).today?.scan;
    final reasons = record?.rejectionReasons ?? const <String>[];
    final issues = reasons.isEmpty
        ? [_issue(context, 'unknown')]
        : reasons.map((reason) => _issue(context, reason)).toList();

    return RituScaffold(
      aurora: AuroraScene.rejected,
      topPadding: RituSpacing.xl,
      bottomPadding: RituSpacing.xl,
      sectionSpacing: RituSpacing.lg,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RituSpacing.lg,
        children: [
          Text(
            "Hold on — let's fix this scan",
            textAlign: TextAlign.center,
            style: RituText.headlineLgMobile,
          ),
          Center(
            child: RituCard(
              width: 192,
              height: 224,
              padding: EdgeInsets.zero,
              shadow: RituShadows.md,
              child: Center(
                child: Transform.rotate(
                  angle: 12 * math.pi / 180,
                  child: DashedOval(
                    width: 128,
                    height: 160,
                    color: context.ritu.warning,
                    fillColor: context.ritu.auroraButter.withValues(alpha: 0.25),
                    child: RituIcon(
                      Symbols.close,
                      size: 30,
                      color: context.ritu.warning,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Column(
            spacing: RituSpacing.sm,
            children: [
              for (final issue in issues)
                _IssueCard(
                  icon: issue.icon,
                  iconBackground: issue.background,
                  iconColor: issue.color,
                  title: issue.title,
                  description: issue.description,
                ),
            ],
          ),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.only(bottom: RituSpacing.sm),
        child: Column(
          children: [
            PrimaryButton(
              label: 'Try again',
              icon: Symbols.refresh,
              onTap: () =>
                  Navigator.of(context).pushReplacementNamed(RituRoutes.scan),
            ),
            const SizedBox(height: RituSpacing.sm),
            Text(
              'This rejected attempt is saved in your account but excluded from your baseline.',
              textAlign: TextAlign.center,
              style: RituText.labelSm.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconCircleButton(
              icon: Symbols.arrow_back,
              semanticLabel: 'Go back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            RituPill(
              label: 'Needs retake',
              shadow: false,
              backgroundColor: context.ritu.tertiaryContainer,
              foregroundColor: context.ritu.onTertiaryContainer,
            ),
          ],
        ),
      ],
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return RituCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: RituSpacing.md,
        children: [
          IconBadge(
            icon: icon,
            size: 40,
            iconSize: 16,
            radius: RituRadii.md,
            backgroundColor: iconBackground,
            iconColor: iconColor,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RituSpacing.xs,
              children: [
                Text(title, style: RituText.titleMd),
                Text(
                  description,
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
