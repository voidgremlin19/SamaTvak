class AppConfig {
  const AppConfig({
    required this.databasePath,
    required this.jwtSecret,
    this.port = 8080,
    this.tokenTtl = const Duration(days: 30),
    this.pbkdf2Iterations = 120000,
  });

  final String databasePath;
  final String jwtSecret;
  final int port;
  final Duration tokenTtl;
  final int pbkdf2Iterations;

  factory AppConfig.fromEnv(Map<String, String> env) {
    final rawIterations = int.tryParse(env['PBKDF2_ITERATIONS'] ?? '');
    final rawTtlDays = int.tryParse(env['TOKEN_TTL_DAYS'] ?? '');
    final rawPort = int.tryParse(env['PORT'] ?? '');
    return AppConfig(
      databasePath: env['DATABASE_PATH']?.trim().isNotEmpty == true
          ? env['DATABASE_PATH']!.trim()
          : 'data/samatvak.db',
      jwtSecret: env['JWT_SECRET']?.trim().isNotEmpty == true
          ? env['JWT_SECRET']!.trim()
          : 'dev-only-samatvak-secret-change-me',
      port:
          rawPort != null && rawPort >= 1 && rawPort <= 65535 ? rawPort : 8080,
      tokenTtl: Duration(
          days: rawTtlDays != null && rawTtlDays > 0 ? rawTtlDays : 30),
      pbkdf2Iterations: rawIterations != null && rawIterations >= 1000
          ? rawIterations
          : 120000,
    );
  }
}
