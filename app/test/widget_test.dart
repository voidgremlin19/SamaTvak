import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritu_app/app.dart';
import 'package:ritu_app/data/api.dart';
import 'package:ritu_app/data/models.dart';
import 'package:ritu_app/navigation/ritu_routes.dart';
import 'package:ritu_app/screens/scan_screens.dart';
import 'package:ritu_app/state/ritu_controller.dart';

import 'fake_backend.dart';

Future<void> _loadFonts() async {
  final plusJakarta = FontLoader('PlusJakartaSans');
  for (final name in [
    'PlusJakartaSans-Regular.ttf',
    'PlusJakartaSans-SemiBold.ttf',
    'PlusJakartaSans-Bold.ttf',
  ]) {
    plusJakarta.addFont(rootBundle.load('assets/fonts/$name'));
  }
  await plusJakarta.load();
}

RituController _controller({bool signedIn = true}) {
  final backend = FakeBackend(signedIn: signedIn);
  final controller = RituController(
    backend: backend,
    sessionStore: MemorySessionStore(signedIn ? 'test-token' : null),
  );
  addTearDown(controller.dispose);
  return controller;
}

Future<void> _openScreen(
  WidgetTester tester,
  String route, {
  Object? arguments,
}) async {
  tester.view.physicalSize = const Size(390, 884);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(RituApp(controller: _controller()));
  await tester.pump(const Duration(milliseconds: 3000));
  await tester.pump(const Duration(milliseconds: 400));
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.pushNamed(route, arguments: arguments);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

ScanRecord _rejectedScan() {
  return ScanRecord.fromJson({
    'id': 'scan-rejected',
    'takenAt': DateTime(2026, 12, 28, 9).toUtc().toIso8601String(),
    'takenOn': '2026-12-28',
    'cycleDay': 22,
    'cycleLength': 29,
    'phase': 'luteal',
    'confidence': 'high',
    'zones': {
      'tZone': {'rednessAStarMean': 14.0, 'shineFraction': 0.3},
      'leftCheek': {'rednessAStarMean': 11.0, 'shineFraction': 0.2},
      'rightCheek': {'rednessAStarMean': 12.0, 'shineFraction': 0.2},
    },
    'scores': {'available': false},
    'accepted': false,
    'rejectionReasons': ['face_not_centered', 'lighting'],
    'quality': {
      'faceCentered': false,
      'poseDegrees': 4.0,
      'lightingOk': false,
      'sharpness': 0.5,
      'makeupWorn': false,
      'colorCastDelta': 8.0,
    },
  });
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('splash advances to welcome rhythm', (tester) async {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(RituApp(controller: _controller(signedIn: false)));
    expect(find.text('ritu'), findsOneWidget);
    expect(find.text('your skin, on cycle'), findsOneWidget);
    expect(find.text('Syncing your ritual'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 3000));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Your skin has a rhythm'), findsOneWidget);
  });

  testWidgets('welcome chain reaches signup', (tester) async {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(RituApp(controller: _controller(signedIn: false)));
    await tester.pump(const Duration(milliseconds: 3000));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text("Let's get started"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Your face stays yours'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('A heads-up\nbefore it happens'), findsOneWidget);

    await tester.tap(find.text('Start my cycle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Namaste!'), findsOneWidget);
  });

  testWidgets('curve screen shows skin pattern and insight', (tester) async {
    await _openScreen(tester, RituRoutes.curve);
    expect(find.text('Your skin pattern'), findsOneWidget);
    expect(find.text('Your pattern'), findsOneWidget);
    expect(find.text('2 eligible cycles learned'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Skin pattern across a 29 day cycle')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Redness highest around day 25')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Shine highest around day 26')),
      findsOneWidget,
    );
  });

  testWidgets('settings profile opens period log', (tester) async {
    await _openScreen(tester, RituRoutes.settings);
    await tester.tap(find.text('Cycle ~29 days · Day 22'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Log your period'), findsOneWidget);
  });

  testWidgets('camera screen shows on-device scan guidance', (tester) async {
    await _openScreen(tester, RituRoutes.scan);
    expect(find.text('Fit your face in the oval'), findsOneWidget);
    expect(find.text('Wearing makeup for this scan?'), findsOneWidget);
  });

  testWidgets('scan camera button opens live camera capture', (tester) async {
    await _openScreen(tester, RituRoutes.scan);
    await tester.tap(find.bySemanticsLabel('Capture skin scan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CameraCaptureScreen), findsOneWidget);
  });

  testWidgets('rejected scan explains what to fix', (tester) async {
    await _openScreen(
      tester,
      RituRoutes.scanRejected,
      arguments: _rejectedScan(),
    );
    expect(find.text("Hold on — let's fix this scan"), findsOneWidget);
    expect(find.text("Face wasn't centred"), findsOneWidget);
    expect(find.text('Lighting is too dim or uneven'), findsOneWidget);
    expect(find.textContaining('excluded from your baseline'), findsOneWidget);
  });

  testWidgets('weekly check-in reported breakout opens report', (tester) async {
    await _openScreen(tester, RituRoutes.weeklyCheckIn);
    await tester.tap(find.text('Yes — reported'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Report a breakout'), findsOneWidget);
  });
}
