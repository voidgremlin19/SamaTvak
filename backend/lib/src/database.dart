import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

const kSchemaVersion = 2;

class AppDatabase {
  AppDatabase._(this.raw);

  final Database raw;

  static AppDatabase open({required String path}) {
    if (path == ':memory:') return openInMemory();
    final lastSlash = path.lastIndexOf(Platform.pathSeparator);
    if (lastSlash > 0) {
      final dir = path.substring(0, lastSlash);
      Directory(dir).createSync(recursive: true);
    }
    final db = sqlite3.open(path);
    final instance = AppDatabase._(db);
    instance._migrate();
    return instance;
  }

  static AppDatabase openInMemory() {
    final db = sqlite3.openInMemory();
    final instance = AppDatabase._(db);
    instance._migrate();
    return instance;
  }

  void _migrate() {
    raw.execute('PRAGMA foreign_keys = ON;');
    final version =
        raw.select('PRAGMA user_version;').first.values.first as int? ?? 0;
    if (version == 0) {
      transaction(() {
        _applyFreshSchema();
        raw.execute('PRAGMA user_version = $kSchemaVersion;');
      });
      return;
    }
    if (version < kSchemaVersion) {
      transaction(() {
        _migrateV1ToV2();
        raw.execute('PRAGMA user_version = $kSchemaVersion;');
      });
    }
  }

  void _applyFreshSchema() {
    final statements = <String>[
      '''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        name TEXT NOT NULL,
        skin_type TEXT NOT NULL,
        cycle_length INTEGER NOT NULL,
        period_length INTEGER NOT NULL,
        hormonal_contraception INTEGER NOT NULL DEFAULT 0,
        breakout_week TEXT NOT NULL DEFAULT 'none',
        anchor_stats_json TEXT,
        reminders_enabled INTEGER NOT NULL DEFAULT 1,
        enable_fun_memes INTEGER NOT NULL DEFAULT 1,
        token_version INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
      ''',
      '''
      CREATE TABLE period_starts (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        started_on TEXT NOT NULL,
        source TEXT NOT NULL DEFAULT 'user',
        created_at TEXT NOT NULL,
        UNIQUE(user_id, started_on)
      );
      ''',
      '''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        product_class TEXT NOT NULL,
        actives TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 0,
        started_on TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
      ''',
      '''
      CREATE TABLE scans (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        taken_at TEXT NOT NULL,
        taken_on TEXT NOT NULL,
        cycle_index INTEGER,
        cycle_day INTEGER,
        cycle_length INTEGER,
        days_to_next INTEGER,
        phase TEXT NOT NULL DEFAULT 'unknown',
        confidence TEXT NOT NULL DEFAULT 'low',
        t_zone_redness REAL NOT NULL,
        left_cheek_redness REAL NOT NULL,
        right_cheek_redness REAL NOT NULL,
        t_zone_shine REAL NOT NULL,
        left_cheek_shine REAL NOT NULL,
        right_cheek_shine REAL NOT NULL,
        redness_z REAL,
        shine_z REAL,
        redness_z_by_zone_json TEXT NOT NULL DEFAULT '{}',
        zones_above_redness INTEGER NOT NULL DEFAULT 0,
        base_redness_median REAL,
        base_redness_mad REAL,
        base_shine_median REAL,
        base_shine_mad REAL,
        accepted INTEGER NOT NULL DEFAULT 0,
        rejection_reasons_json TEXT NOT NULL DEFAULT '[]',
        quality_json TEXT NOT NULL DEFAULT '{}',
        note TEXT,
        created_at TEXT NOT NULL
      );
      ''',
      '''
      CREATE TABLE daily_logs (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        logged_on TEXT NOT NULL,
        kind TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(user_id, logged_on)
      );
      ''',
      '''
      CREATE TABLE saved_calls (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        day TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        call TEXT NOT NULL,
        reason_code TEXT NOT NULL,
        short_reason TEXT NOT NULL,
        numbers_json TEXT NOT NULL DEFAULT '{}',
        created_at TEXT NOT NULL,
        UNIQUE(user_id, day, product_id)
      );
      ''',
      'CREATE INDEX idx_period_starts_user ON period_starts(user_id, started_on);',
      'CREATE INDEX idx_products_user ON products(user_id);',
      'CREATE INDEX idx_scans_user_date ON scans(user_id, taken_on);',
      'CREATE INDEX idx_scans_user_taken_at ON scans(user_id, taken_at);',
      'CREATE INDEX idx_scans_user_accepted ON scans(user_id, accepted, taken_at);',
      'CREATE INDEX idx_logs_user_date ON daily_logs(user_id, logged_on);',
      'CREATE INDEX idx_calls_user_day ON saved_calls(user_id, day);',
    ];
    for (final statement in statements) {
      raw.execute(statement);
    }
  }

  void _migrateV1ToV2() {
    raw.execute(
        "ALTER TABLE users ADD COLUMN breakout_week TEXT NOT NULL DEFAULT 'none';");
    raw.execute('ALTER TABLE users ADD COLUMN anchor_stats_json TEXT;');
    raw.execute('''
      UPDATE users SET breakout_week = CASE manual_breakout_week
        WHEN 1 THEN 'before_period'
        WHEN 2 THEN 'during'
        WHEN 3 THEN 'ovulation'
        ELSE 'none'
      END
      WHERE manual_breakout_week IS NOT NULL;
    ''');
    raw.execute(
        "ALTER TABLE period_starts ADD COLUMN source TEXT NOT NULL DEFAULT 'user';");
    raw.execute(
        "ALTER TABLE products ADD COLUMN actives TEXT NOT NULL DEFAULT '';");
    raw.execute('ALTER TABLE scans RENAME TO scans_v1;');
    raw.execute('''
      CREATE TABLE scans (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        taken_at TEXT NOT NULL,
        taken_on TEXT NOT NULL,
        cycle_index INTEGER,
        cycle_day INTEGER,
        cycle_length INTEGER,
        days_to_next INTEGER,
        phase TEXT NOT NULL DEFAULT 'unknown',
        confidence TEXT NOT NULL DEFAULT 'low',
        t_zone_redness REAL NOT NULL,
        left_cheek_redness REAL NOT NULL,
        right_cheek_redness REAL NOT NULL,
        t_zone_shine REAL NOT NULL,
        left_cheek_shine REAL NOT NULL,
        right_cheek_shine REAL NOT NULL,
        redness_z REAL,
        shine_z REAL,
        redness_z_by_zone_json TEXT NOT NULL DEFAULT '{}',
        zones_above_redness INTEGER NOT NULL DEFAULT 0,
        base_redness_median REAL,
        base_redness_mad REAL,
        base_shine_median REAL,
        base_shine_mad REAL,
        accepted INTEGER NOT NULL DEFAULT 0,
        rejection_reasons_json TEXT NOT NULL DEFAULT '[]',
        quality_json TEXT NOT NULL DEFAULT '{}',
        note TEXT,
        created_at TEXT NOT NULL
      );
    ''');
    raw.execute('''
      INSERT INTO scans (
        id, user_id, taken_at, taken_on, cycle_index, cycle_day, cycle_length,
        days_to_next, phase, confidence,
        t_zone_redness, left_cheek_redness, right_cheek_redness,
        t_zone_shine, left_cheek_shine, right_cheek_shine,
        redness_z, shine_z, redness_z_by_zone_json, zones_above_redness,
        base_redness_median, base_redness_mad, base_shine_median, base_shine_mad,
        accepted, rejection_reasons_json, quality_json, note, created_at
      )
      SELECT
        id, user_id, taken_at, taken_on, cycle_index, cycle_day, cycle_length,
        NULL, phase, 'low',
        t_zone_redness, left_cheek_redness, right_cheek_redness,
        t_zone_shine, left_cheek_shine, right_cheek_shine,
        CASE WHEN base_redness_median IS NULL THEN NULL ELSE redness_z END,
        CASE WHEN base_redness_median IS NULL THEN NULL ELSE shine_z END,
        redness_z_by_zone_json, zones_above_redness,
        base_redness_median, base_redness_mad, base_shine_median, base_shine_mad,
        accepted, rejection_reasons_json,
        json_object(
          'faceCentered', quality_face_centered,
          'poseDegrees', quality_pose_degrees,
          'lightingOk', quality_lighting_ok,
          'sharpness', quality_sharpness,
          'makeupWorn', quality_makeup_worn,
          'colorStats', NULL,
          'colorCastDelta', quality_color_cast_delta,
          'anchorCheck', NULL
        ),
        note, created_at
      FROM scans_v1;
    ''');
    raw.execute('DROP TABLE scans_v1;');
    raw.execute(
        'CREATE INDEX idx_scans_user_date ON scans(user_id, taken_on);');
    raw.execute(
        'CREATE INDEX idx_scans_user_taken_at ON scans(user_id, taken_at);');
    raw.execute(
        'CREATE INDEX idx_scans_user_accepted ON scans(user_id, accepted, taken_at);');
    raw.execute('''
      CREATE TABLE saved_calls (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        day TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        call TEXT NOT NULL,
        reason_code TEXT NOT NULL,
        short_reason TEXT NOT NULL,
        numbers_json TEXT NOT NULL DEFAULT '{}',
        created_at TEXT NOT NULL,
        UNIQUE(user_id, day, product_id)
      );
    ''');
    raw.execute(
        'CREATE INDEX idx_calls_user_day ON saved_calls(user_id, day);');
  }

  T transaction<T>(T Function() action) {
    raw.execute('BEGIN IMMEDIATE;');
    try {
      final result = action();
      raw.execute('COMMIT;');
      return result;
    } catch (_) {
      raw.execute('ROLLBACK;');
      rethrow;
    }
  }

  void close() => raw.dispose();
}
