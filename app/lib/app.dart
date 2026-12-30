import 'package:material_ui/material_ui.dart';

import 'data/models.dart';
import 'navigation/ritu_routes.dart';
import 'screens/dashboard_screens.dart';
import 'screens/onboarding_screens.dart';
import 'screens/scan_screens.dart';
import 'screens/support_screens.dart';
import 'state/ritu_controller.dart';
import 'state/ritu_scope.dart';
import 'theme/ritu_theme.dart';

class RituApp extends StatelessWidget {
  const RituApp({super.key, required this.controller});

  final RituController controller;

  @override
  Widget build(BuildContext context) {
    return RituScope(
      controller: controller,
      child: MaterialApp(
        title: 'Ritu',
        debugShowCheckedModeBanner: false,
        theme: buildRituTheme(),
        darkTheme: buildRituTheme(brightness: Brightness.dark),
        themeMode: ThemeMode.system,
        initialRoute: RituRoutes.splash,
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final page = switch (settings.name) {
      RituRoutes.splash => const SplashScreen(),
      RituRoutes.welcomeRhythm => const WelcomeRhythmScreen(),
      RituRoutes.welcomePrivate => const WelcomePrivateScreen(),
      RituRoutes.welcomeHeadsUp => const WelcomeHeadsUpScreen(),
      RituRoutes.anchorIntro => const AnchorIntroScreen(),
      RituRoutes.cycleOnboarding => const CycleOnboardingScreen(),
      RituRoutes.signup => const SignupScreen(),
      RituRoutes.notifications => const NotificationsScreen(),
      RituRoutes.scan => CameraScanScreen(
        isAnchor:
            settings.arguments is ScanArgs &&
            (settings.arguments as ScanArgs).isAnchor,
      ),
      RituRoutes.scanResult => ScanResultScreen(
        scan: settings.arguments is ScanRecord
            ? settings.arguments as ScanRecord
            : null,
      ),
      RituRoutes.scanRejected => ScanRejectedScreen(
        scan: settings.arguments is ScanRecord
            ? settings.arguments as ScanRecord
            : null,
      ),
      RituRoutes.today => const TodayScreen(),
      RituRoutes.curve => const CurveScreen(),
      RituRoutes.shelf => const ShelfScreen(),
      RituRoutes.settings => const SettingsScreen(),
      RituRoutes.editProfile => const EditProfileScreen(),
      RituRoutes.logPeriod => const LogPeriodScreen(),
      RituRoutes.breakoutReport => const BreakoutReportScreen(),
      RituRoutes.weeklyCheckIn => const WeeklyCheckInScreen(),
      RituRoutes.logChange => const LogChangeScreen(),
      RituRoutes.addProduct => const AddProductScreen(),
      _ => const WelcomeRhythmScreen(),
    };

    const curve = Cubic(0.22, 1, 0.36, 1);
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: curve);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
