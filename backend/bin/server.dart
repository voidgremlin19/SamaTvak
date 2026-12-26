import 'dart:async';
import 'dart:io';

import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final config = AppConfig.fromEnv(Platform.environment);
  final app = BackendApp.open(config: config);
  final server = await shelf_io.serve(
    app.handler,
    InternetAddress.anyIPv4,
    config.port,
  );
  server.autoCompress = true;
  stdout.writeln(
    'SamaTvak backend listening on http://${server.address.host}:${server.port}',
  );

  var shuttingDown = false;
  Future<void> shutdown(ProcessSignal signal) async {
    if (shuttingDown) return;
    shuttingDown = true;
    stdout.writeln('Received ${signal.toString()}, shutting down.');
    await server.close(force: true);
    app.close();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(shutdown);
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen(shutdown);
  }
}
