import 'dart:math' as math;

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../navigation/ritu_routes.dart';
import '../state/ritu_controller.dart';
import '../state/ritu_scope.dart';
import '../theme/ritu_theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/mascot.dart';
import '../widgets/ritu_extras.dart';
import '../widgets/ritu_scaffold.dart';
import '../widgets/ritu_widgets.dart';
import 'scan_screens.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final controller = RituScope.of(context);
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 1200)),
      controller.restoreSession(),
    ]);
    if (!mounted) return;
    final String next;
    if (!controller.hasSession) {
      next = RituRoutes.welcomeRhythm;
    } else if (controller.user?.hasAnchor == true) {
      next = RituRoutes.today;
    } else if (controller.user == null) {
      next = RituRoutes.today;
    } else {
      next = RituRoutes.anchorIntro;
    }
    Navigator.of(context).pushReplacementNamed(next);
  }

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.splash,
      topPadding: RituSpacing.xl,
      bottomPadding: RituSpacing.xl + RituSpacing.md,
      center: FadeUpIn(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OrbitStage(
              asset: 'assets/images/mascot_glow.jpg',
              arrangement: OrbitArrangement.splash,
            ),
            const SizedBox(height: RituSpacing.xl),
            Text(
              'ritu',
              style: RituText.displayLgMobile.copyWith(letterSpacing: -0.75),
            ),
            const SizedBox(height: RituSpacing.xs),
            Text(
              'your skin, on cycle',
              style: RituText.bodyLg.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      footer: FadeUpIn(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _StepDashes(activeIndex: 0),
            const SizedBox(height: RituSpacing.md),
            Text(
              'Syncing your ritual',
              style: RituText.labelSm.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: RituSpacing.md),
          child: FadeUpIn(
            child: Center(
              child: RituPill(
                label: 'On-device scan analysis',
                leading: RituIcon(
                  Symbols.spa,
                  size: 13,
                  color: context.ritu.primaryContainer,
                ),
                foregroundColor: context.ritu.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class FadeUpIn extends StatefulWidget {
  const FadeUpIn({super.key, required this.child});

  final Widget child;

  @override
  State<FadeUpIn> createState() => _FadeUpInState();
}

class _FadeUpInState extends State<FadeUpIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = Cubic(0.22, 1, 0.36, 1);
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = curve.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

class _StepDashes extends StatelessWidget {
  const _StepDashes({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${activeIndex + 1} of 3',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: RituSpacing.sm),
            Container(
              width: i == activeIndex ? 24 : 12,
              height: 6,
              decoration: BoxDecoration(
                color: i == activeIndex
                    ? context.ritu.primaryContainer
                    : context.ritu.outlineVariant,
                borderRadius: BorderRadius.circular(RituRadii.full),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class WelcomeRhythmScreen extends StatelessWidget {
  const WelcomeRhythmScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _WelcomePage(
      aurora: AuroraScene.splash,
      asset: 'assets/images/mascot_glow.jpg',
      arrangement: OrbitArrangement.rhythm,
      step: 1,
      title: 'Your skin has a rhythm',
      subtitle:
          'Breakouts follow your cycle — Ritu learns yours from your own face.',
      buttonLabel: "Let's get started",
      onNext: () => Navigator.of(context).pushNamed(RituRoutes.welcomePrivate),
      onSkip: () =>
          Navigator.of(context).pushReplacementNamed(RituRoutes.signup),
    );
  }
}

class WelcomePrivateScreen extends StatelessWidget {
  const WelcomePrivateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _WelcomePage(
      aurora: AuroraScene.welcomePrivate,
      asset: 'assets/images/mascot_lock.jpg',
      arrangement: OrbitArrangement.private,
      step: 2,
      title: 'Your face stays yours',
      subtitle: 'Photos are analysed on your phone and discarded. Only numeric readings sync to your private account.',
      buttonLabel: 'Continue',
      onNext: () => Navigator.of(context).pushNamed(RituRoutes.welcomeHeadsUp),
      onSkip: () =>
          Navigator.of(context).pushReplacementNamed(RituRoutes.signup),
    );
  }
}

class WelcomeHeadsUpScreen extends StatelessWidget {
  const WelcomeHeadsUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _WelcomePage(
      aurora: AuroraScene.welcomeHeadsUp,
      asset: 'assets/images/mascot_calendar.jpg',
      arrangement: OrbitArrangement.headsUp,
      step: 3,
      title: 'A heads-up\nbefore it happens',
      subtitle: 'After two cycles, Ritu flags your usual flare window two days early.',
      buttonLabel: 'Start my cycle',
      onNext: () => Navigator.of(context).pushNamed(RituRoutes.signup),
      onSkip: () =>
          Navigator.of(context).pushReplacementNamed(RituRoutes.signup),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({
    required this.aurora,
    required this.asset,
    required this.arrangement,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onNext,
    required this.onSkip,
  });

  final AuroraScene aurora;
  final String asset;
  final OrbitArrangement arrangement;
  final int step;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final isFirst = step == 1;
    return RituScaffold(
      aurora: aurora,
      topPadding: RituSpacing.xl,
      bottomPadding: RituSpacing.xl + RituSpacing.sm,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrbitStage(asset: asset, arrangement: arrangement),
          const SizedBox(height: RituSpacing.lg),
          _StepDashes(activeIndex: step - 1),
          const SizedBox(height: RituSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: RituSpacing.sm),
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: RituText.headlineLgMobile,
                ),
                const SizedBox(height: RituSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: RituText.bodyLg.copyWith(
                      color: context.ritu.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: PrimaryButton(label: buttonLabel, onTap: onNext),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isFirst)
              Text(
                'ritu',
                style: RituText.headlineSm.copyWith(
                  fontFamily: RituText.family,
                ),
              )
            else
              IconCircleButton(
                icon: Symbols.arrow_back,
                semanticLabel: 'Go back',
                onTap: () => Navigator.of(context).maybePop(),
              ),
            SecondaryPillButton(label: 'Skip', onTap: onSkip),
          ],
        ),
      ],
    );
  }
}

class AnchorIntroScreen extends StatelessWidget {
  const AnchorIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.anchor,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      sectionSpacing: RituSpacing.lg,
      footerTop: RituSpacing.sm,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RituSpacing.lg,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Meet your\nanchor scan',
                      style: RituText.headlineLgMobile,
                    ),
                    const SizedBox(height: RituSpacing.xs),
                    Text(
                      'Before your first scan, Ritu records\nyour baseline in good, natural light.',
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: RituSpacing.md),
              const MascotMedallion(
                asset: 'assets/images/mascot_mirror.jpg',
                size: 96,
              ),
            ],
          ),
          Column(
            spacing: RituSpacing.sm,
            children: [
              _AnchorStep(
                number: 1,
                text: 'Stand facing a window, morning light',
                backgroundColor: Color(0x73C4C0FF),
                foregroundColor: RituColors.primary,
              ),
              _AnchorStep(
                number: 2,
                text: 'Hold at eye level, hair off your face',
                backgroundColor: Color(0x80FAB8CB),
                foregroundColor: RituColors.secondary,
              ),
              _AnchorStep(
                number: 3,
                text: 'Stay still — the scan takes 2 seconds',
                backgroundColor: Color(0xB3FFDDB9),
                foregroundColor: RituColors.tertiary,
              ),
            ],
          ),
          RituCard(
            child: Row(
              children: [
                IconBadge(
                  icon: Symbols.lock,
                  backgroundColor: context.ritu.surfaceVariant,
                  iconColor: context.ritu.success,
                ),
                const SizedBox(width: RituSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Only numbers leave your phone',
                        style: RituText.titleMd,
                      ),
                      const SizedBox(height: RituSpacing.xs),
                      Text(
                        'The anchor photo is discarded. Its numeric colour readings are saved to compare future scans.',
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
      ),
      footer: PrimaryButton(
        label: 'Take anchor scan',
        icon: Symbols.photo_camera,
        iconLeading: true,
        onTap: () => Navigator.of(
          context,
        ).pushNamed(RituRoutes.scan, arguments: const ScanArgs(isAnchor: true)),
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
              label: 'One-time setup',
              leading: RituIcon(
                Symbols.auto_awesome,
                size: 13,
                color: context.ritu.primaryContainer,
              ),
              foregroundColor: context.ritu.onSurfaceVariant,
            ),
          ],
        ),
      ],
    );
  }
}

class _AnchorStep extends StatelessWidget {
  const _AnchorStep({
    required this.number,
    required this.text,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final int number;
  final String text;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return RituCard(
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(RituRadii.md),
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: RituText.labelLg.copyWith(
                color: foregroundColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: RituSpacing.md),
          Expanded(child: Text(text, style: RituText.bodyMd)),
        ],
      ),
    );
  }
}

class CycleOnboardingScreen extends StatefulWidget {
  const CycleOnboardingScreen({super.key});

  @override
  State<CycleOnboardingScreen> createState() => _CycleOnboardingScreenState();
}

class _CycleOnboardingScreenState extends State<CycleOnboardingScreen> {
  static const _lengths = ['24–26', '27–30', '31–35', 'Not sure'];
  static const _timings = [
    'Right before my period',
    'During my period',
    'Around ovulation',
    "It's random",
  ];

  int _selectedLength = 1;
  int _selectedTiming = 0;
  bool _contraception = false;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final controller = RituScope.of(context);
    final lengths = [25, 28, 33, null];
    final breakoutWeeks = ['before_period', 'during', 'ovulation', 'none'];
    try {
      await controller.updateProfile({
        if (lengths[_selectedLength] != null)
          'cycleLength': lengths[_selectedLength],
        'breakoutWeek': breakoutWeeks[_selectedTiming],
        'hormonalContraception': _contraception,
      });
      if (!mounted) return;
      Navigator.of(context).pushNamed(RituRoutes.anchorIntro);
    } catch (error) {
      if (!mounted) return;
      showRituSnack(context, describeError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.onboarding,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      sectionSpacing: RituSpacing.lg,
      footerTop: RituSpacing.sm,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RituSpacing.lg,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A few things\nabout your cycle',
                style: RituText.headlineLgMobile,
              ),
              const SizedBox(height: RituSpacing.xs),
              Text(
                'This helps Ritu time your gentle flare alerts.',
                style: RituText.bodyMd.copyWith(
                  color: context.ritu.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How long is your cycle usually?', style: RituText.titleMd),
              const SizedBox(height: RituSpacing.sm),
              Wrap(
                spacing: RituSpacing.sm,
                runSpacing: RituSpacing.sm,
                children: [
                  for (var i = 0; i < _lengths.length; i++)
                    RituChip(
                      label: _lengths[i],
                      selected: _selectedLength == i,
                      tabularNums: true,
                      onTap: () => setState(() => _selectedLength = i),
                    ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: RituSpacing.xs),
                child: Text(
                  'When does your skin usually break out?',
                  style: RituText.titleMd,
                ),
              ),
              Column(
                spacing: RituSpacing.sm,
                children: [
                  for (var i = 0; i < _timings.length; i++)
                    RituRadioCard(
                      label: _timings[i],
                      selected: _selectedTiming == i,
                      onTap: () => setState(() => _selectedTiming = i),
                    ),
                ],
              ),
            ],
          ),
          RituCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'On hormonal contraception?',
                        style: RituText.titleMd,
                      ),
                      const SizedBox(height: RituSpacing.xs),
                      Text(
                        'Ritu switches to scan-only mode.',
                        style: RituText.bodyMd.copyWith(
                          color: context.ritu.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: RituSpacing.md),
                RituToggle(
                  value: _contraception,
                  semanticLabel: 'On hormonal contraception',
                  onChanged: (value) => setState(() => _contraception = value),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: PrimaryButton(
        label: _saving ? 'Saving…' : 'Continue to rhythm',
        enabled: !_saving,
        onTap: _save,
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
              label: 'Step 2 of 3',
              foregroundColor: context.ritu.onSurfaceVariant,
            ),
          ],
        ),
      ],
    );
  }
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignIn = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final controller = RituScope.of(context);
    try {
      if (_isSignIn) {
        await controller.login(email: email, password: password);
      } else {
        await controller.register(
          email: email,
          password: password,
          name: _nameController.text,
        );
      }
      if (!mounted) return;
      if (_isSignIn) {
        final next = controller.user?.hasAnchor == true
            ? RituRoutes.today
            : RituRoutes.anchorIntro;
        Navigator.of(context).pushNamedAndRemoveUntil(next, (route) => false);
      } else {
        Navigator.of(context).pushReplacementNamed(RituRoutes.notifications);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.signup,
      topPadding: RituSpacing.xl,
      bottomPadding: RituSpacing.xl + RituSpacing.sm,
      sectionSpacing: RituSpacing.lg,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RituSpacing.lg,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Namaste!', style: RituText.headlineLgMobile),
              const SizedBox(height: RituSpacing.xs),
              Text(
                _isSignIn
                    ? 'Welcome back. Sign in to your private Ritu account.'
                    : 'Create your private account. Photos stay on your phone; only numeric readings sync.',
                style: RituText.bodyLg.copyWith(
                  color: context.ritu.onSurfaceVariant,
                ),
              ),
            ],
          ),
          RituCard(
            padding: const EdgeInsets.all(RituSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RituSpacing.md,
              children: [
                if (!_isSignIn) ...[
                  Text(
                    'Name (optional)',
                    style: RituText.labelSm.copyWith(
                      color: context.ritu.onSurfaceVariant,
                    ),
                  ),
                  RituInputField(
                    controller: _nameController,
                    hintText: 'Your first name',
                    textInputAction: TextInputAction.next,
                    enabled: !_busy,
                    style: RituText.bodyLg,
                  ),
                ],
                Text(
                  'Email',
                  style: RituText.labelSm.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
                RituInputField(
                  controller: _emailController,
                  hintText: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  enabled: !_busy,
                  style: RituText.bodyLg,
                ),
                Text(
                  'Password',
                  style: RituText.labelSm.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
                RituInputField(
                  controller: _passwordController,
                  hintText: 'At least 8 characters',
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  enabled: !_busy,
                  style: RituText.bodyLg,
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: RituText.bodyMd.copyWith(color: context.ritu.error),
                  ),
                Pressable(
                  onTap: _busy
                      ? null
                      : () => setState(() {
                          _isSignIn = !_isSignIn;
                          _error = null;
                        }),
                  semanticLabel: _isSignIn
                      ? 'Create a new account'
                      : 'Sign in instead',
                  child: Text(
                    _isSignIn
                        ? 'New here? Create an account'
                        : 'Already have an account? Sign in',
                    style: RituText.labelSm.copyWith(
                      color: context.ritu.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          RituCard(
            child: Row(
              children: [
                IconBadge(
                  icon: Symbols.lock,
                  backgroundColor: context.ritu.surfaceVariant,
                  iconColor: context.ritu.success,
                ),
                const SizedBox(width: RituSpacing.md),
                Expanded(
                  child: Text(
                    'Photos never leave your phone. Numeric scan readings and your account sync securely to Ritu.',
                    style: RituText.bodyMd.copyWith(
                      color: context.ritu.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Column(
        children: [
          PrimaryButton(
            label: _busy
                ? 'Please wait…'
                : (_isSignIn ? 'Sign in' : 'Create account'),
            enabled: !_busy,
            onTap: _submit,
          ),
          const SizedBox(height: RituSpacing.sm),
          Text(
            'Your scan history stays tied to your account until you delete it.',
            textAlign: TextAlign.center,
            style: RituText.labelSm.copyWith(
              color: context.ritu.onSurfaceVariant,
            ),
          ),
        ],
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
            Text('ritu', style: RituText.headlineSm),
          ],
        ),
      ],
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _busy = false;

  Future<void> _next(bool reminders) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = RituScope.of(context);
    try {
      await controller.updateProfile({'remindersEnabled': reminders});
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(RituRoutes.cycleOnboarding);
    } catch (error) {
      if (!mounted) return;
      showRituSnack(context, describeError(error));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.notifications,
      topPadding: RituSpacing.xl,
      bottomPadding: RituSpacing.xl + RituSpacing.sm,
      sectionSpacing: RituSpacing.lg,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _BellOrbit(),
          const SizedBox(height: RituSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: RituSpacing.sm),
            child: Column(
              children: [
                Text(
                  'Never miss a flare window',
                  textAlign: TextAlign.center,
                  style: RituText.headlineLgMobile,
                ),
                const SizedBox(height: RituSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    'Ritu can flag your usual flare window two days early. Reminders arrive as a daily notification on this phone at 9:00.',
                    textAlign: TextAlign.center,
                    style: RituText.bodyLg.copyWith(
                      color: context.ritu.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: RituSpacing.lg),
          RituCard(
            shadow: RituShadows.md,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(
                  icon: Symbols.spa,
                  backgroundColor: Color(0x80FAB8CB),
                  iconColor: RituColors.secondary,
                ),
                const SizedBox(width: RituSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Example: "Your flare window opens in 2 days"',
                        style: RituText.titleMd,
                      ),
                      const SizedBox(height: RituSpacing.xs),
                      Text(
                        'Shown on Today once two cycles are learned',
                        style: RituText.labelSm.copyWith(
                          color: context.ritu.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Column(
        children: [
          PrimaryButton(
            label: _busy ? 'Saving…' : 'Turn on reminders',
            enabled: !_busy,
            onTap: () => _next(true),
          ),
          const SizedBox(height: RituSpacing.sm),
          Text(
            'You can change this anytime in Settings.',
            textAlign: TextAlign.center,
            style: RituText.labelSm.copyWith(
              color: context.ritu.onSurfaceVariant,
            ),
          ),
        ],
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
            SecondaryPillButton(
              label: 'Not now',
              onTap: _busy ? null : () => _next(false),
            ),
          ],
        ),
      ],
    );
  }
}

class _BellOrbit extends StatelessWidget {
  const _BellOrbit();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 192,
      height: 192,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Transform.rotate(
              angle: 12 * math.pi / 180,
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
              padding: const EdgeInsets.all(RituSpacing.md),
              child: Transform.rotate(
                angle: -12 * math.pi / 180,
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
          FloatingWidget(
            amplitude: 7,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: context.ritu.surfaceContainerLowest,
                shape: BoxShape.circle,
                boxShadow: RituShadows.md,
              ),
              alignment: Alignment.center,
              child: RituIcon(
                Symbols.notifications_active,
                size: 30,
                color: context.ritu.primaryContainer,
                fill: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
