import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/api.dart';
import 'notifications/reminder_service.dart';
import 'state/ritu_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = RituController(
    backend: HttpRituBackend(),
    sessionStore: PrefsSessionStore(),
    reminders: LocalReminderService(),
  );
  runApp(RituApp(controller: controller));
}
