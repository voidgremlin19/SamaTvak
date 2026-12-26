import 'dart:io';

import 'package:samatvak_backend/samatvak_backend.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late String path;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('samatvak-migration-');
    path = '${tempDir.path}/v1.db';
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  void createV1Database() {
    final db = sqlite3.open(path);
    db.execute('PRAGMA user_version = 1;');
    db.execute('''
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
        manual_breakout_week INTEGER,
        reminders_enabled INTEGER NOT NULL DEFAULT 1,
        enable_fun_memes INTEGER NOT NULL DEFAULT 1,
        token_version INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE period_starts (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        started_on TEXT NOT NULL,
        created_at TEXT NOT NULL,
        UNIQUE(user_id, started_on)
      );
    ''');
    db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        product_class TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 0,
        started_on TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE scans (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        taken_at TEXT NOT NULL,
        taken_on TEXT NOT NULL,
        cycle_index INTEGER,
        cycle_day INTEGER,
        cycle_length INTEGER,
        phase TEXT NOT NULL,
        t_zone_redness REAL NOT NULL,
        left_cheek_redness REAL NOT NULL,
        right_cheek_redness REAL NOT NULL,
        t_zone_shine REAL NOT NULL,
        left_cheek_shine REAL NOT NULL,
        right_cheek_shine REAL NOT NULL,
        redness_z REAL,
        shine_z REAL,
        redness_z_by_zone_json TEXT NOT NULL,
        zones_above_redness INTEGER NOT NULL DEFAULT 0,
        base_redness_median REAL,
        base_redness_mad REAL,
        base_shine_median REAL,
        base_shine_mad REAL,
        accepted INTEGER NOT NULL DEFAULT 0,
        rejection_reasons_json TEXT NOT NULL DEFAULT '[]',
        quality_face_centered INTEGER NOT NULL DEFAULT 0,
        quality_pose_degrees REAL NOT NULL DEFAULT 0,
        quality_lighting_ok INTEGER NOT NULL DEFAULT 0,
        quality_sharpness REAL NOT NULL DEFAULT 0,
        quality_makeup_worn INTEGER NOT NULL DEFAULT 0,
        quality_color_cast_delta REAL,
        note TEXT,
        created_at TEXT NOT NULL
      );
    ''');
    db.execute('''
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
    ''');

    const now = '2026-01-10T08:00:00.000Z';
    for (final entry in [
      ('u-1', 1),
      ('u-2', 2),
      ('u-3', 3),
      ('u-4', null),
    ]) {
      final id = entry.$1;
      db.execute(
        '''
        INSERT INTO users (
          id, email, password_hash, password_salt, name, skin_type,
          cycle_length, period_length, hormonal_contraception,
          manual_breakout_week, reminders_enabled, enable_fun_memes,
          token_version, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        ''',
        [
          id,
          '$id@example.com',
          'old-hash',
          'old-salt',
          'User $id',
          'Combination',
          28,
          5,
          0,
          entry.$2,
          1,
          1,
          0,
          now,
          now,
        ],
      );
    }
    db.execute(
      '''
      INSERT INTO period_starts (id, user_id, started_on, created_at)
      VALUES ('ps-1', 'u-1', '2026-01-01', ?);
      ''',
      [now],
    );
    db.execute(
      '''
      INSERT INTO products (
        id, user_id, name, product_class, is_active, started_on,
        created_at, updated_at
      ) VALUES ('p-1', 'u-1', 'Cream', 'moisturizer', 1, '2026-01-02', ?, ?);
      ''',
      [now, now],
    );
    db.execute(
      '''
      INSERT INTO scans (
        id, user_id, taken_at, taken_on, cycle_index, cycle_day, cycle_length,
        phase, t_zone_redness, left_cheek_redness, right_cheek_redness,
        t_zone_shine, left_cheek_shine, right_cheek_shine,
        redness_z, shine_z, redness_z_by_zone_json, zones_above_redness,
        base_redness_median, base_redness_mad, base_shine_median,
        base_shine_mad, accepted, rejection_reasons_json,
        quality_face_centered, quality_pose_degrees, quality_lighting_ok,
        quality_sharpness, quality_makeup_worn, quality_color_cast_delta,
        note, created_at
      ) VALUES (
        ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
        ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
      );
      ''',
      [
        'sc-1',
        'u-1',
        '2026-01-05T08:00:00.000Z',
        '2026-01-05',
        0,
        5,
        28,
        'menstrual',
        10.0,
        10.5,
        9.5,
        0.2,
        0.2,
        0.2,
        0.5,
        0.4,
        '{"t_zone":0.5,"left_cheek":0.4,"right_cheek":0.3}',
        1,
        null,
        null,
        null,
        null,
        1,
        '[]',
        1,
        1.5,
        1,
        0.8,
        0,
        2.5,
        'old scan',
        now,
      ],
    );
    db.execute(
      '''
      INSERT INTO scans (
        id, user_id, taken_at, taken_on, cycle_index, cycle_day, cycle_length,
        phase, t_zone_redness, left_cheek_redness, right_cheek_redness,
        t_zone_shine, left_cheek_shine, right_cheek_shine,
        redness_z, shine_z, redness_z_by_zone_json, zones_above_redness,
        base_redness_median, base_redness_mad, base_shine_median,
        base_shine_mad, accepted, rejection_reasons_json,
        quality_face_centered, quality_pose_degrees, quality_lighting_ok,
        quality_sharpness, quality_makeup_worn, quality_color_cast_delta,
        note, created_at
      ) VALUES (
        ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
        ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
      );
      ''',
      [
        'sc-2',
        'u-1',
        '2026-01-06T08:00:00.000Z',
        '2026-01-06',
        0,
        6,
        28,
        'menstrual',
        12.0,
        12.5,
        11.5,
        0.25,
        0.25,
        0.25,
        2.0,
        1.0,
        '{"t_zone":2.0,"left_cheek":2.5,"right_cheek":1.5}',
        2,
        10.0,
        0.5,
        0.2,
        0.01,
        1,
        '[]',
        1,
        2.0,
        1,
        0.9,
        0,
        2.5,
        null,
        now,
      ],
    );
    db.execute(
      '''
      INSERT INTO daily_logs (
        id, user_id, logged_on, kind, note, created_at, updated_at
      ) VALUES ('log-1', 'u-1', '2026-01-05', 'stress', 'Old note', ?, ?);
      ''',
      [now, now],
    );
    db.dispose();
  }

  test('migrates schema v1 to v2 while preserving and mapping existing data',
      () {
    createV1Database();

    final db = AppDatabase.open(path: path);
    expect(
      (db.raw.select('PRAGMA user_version;').first.values.first as int),
      kSchemaVersion,
    );
    final store = Store(db);

    expect(store.findUserById('u-1')!.breakoutWeek, 'before_period');
    expect(store.findUserById('u-2')!.breakoutWeek, 'during');
    expect(store.findUserById('u-3')!.breakoutWeek, 'ovulation');
    expect(store.findUserById('u-4')!.breakoutWeek, 'none');
    expect(store.findUserById('u-1')!.anchorStats, isNull);
    expect(store.findUserById('u-1')!.name, 'User u-1');

    final periods = store.listPeriodStarts('u-1');
    expect(periods, hasLength(1));
    expect(periods.single.source, 'user');
    expect(formatDateOnly(periods.single.startedOn), '2026-01-01');

    final products = store.listProducts('u-1');
    expect(products, hasLength(1));
    expect(products.single.actives, '');
    expect(products.single.isActive, isTrue);

    final logs = store.listLogs('u-1');
    expect(logs, hasLength(1));
    expect(logs.single.kind, 'stress');
    expect(logs.single.note, 'Old note');

    final scan1 = store.findScan('u-1', 'sc-1')!;
    expect(scan1.rednessZ, isNull);
    expect(scan1.shineZ, isNull);
    expect(scan1.daysToNext, isNull);
    expect(scan1.confidence, 'low');
    expect(scan1.phase, 'menstrual');
    expect(scan1.baseline, isNull);
    expect(scan1.rednessZByZone['t_zone'], 0.5);
    expect(scan1.rednessZByZone['left_cheek'], 0.4);
    expect(scan1.zonesAboveRedness, 1);
    expect(scan1.accepted, isTrue);
    expect(scan1.rejectionReasons, isEmpty);
    expect(scan1.quality.faceCentered, isTrue);
    expect(scan1.quality.poseDegrees, 1.5);
    expect(scan1.quality.lightingOk, isTrue);
    expect(scan1.quality.sharpness, 0.8);
    expect(scan1.quality.makeupWorn, isFalse);
    expect(scan1.quality.colorCastDelta, 2.5);
    expect(scan1.quality.colorStats, isNull);
    expect(scan1.quality.anchorCheck, isNull);
    expect(scan1.note, 'old scan');

    final scan2 = store.findScan('u-1', 'sc-2')!;
    expect(scan2.rednessZ, 2.0);
    expect(scan2.shineZ, 1.0);
    expect(scan2.daysToNext, isNull);
    expect(scan2.confidence, 'low');
    expect(scan2.baseline!.rednessMedian, 10.0);
    expect(scan2.baseline!.rednessMad, 0.5);
    expect(scan2.baseline!.shineMedian, 0.2);
    expect(scan2.baseline!.shineMad, 0.01);
    expect(scan2.quality.colorStats, isNull);
    expect(scan2.quality.anchorCheck, isNull);
    expect(scan2.zonesAboveRedness, 2);

    final now = DateTime.utc(2026, 1, 11);
    store.replaceCallsForDay('u-1', DateTime(2026, 1, 10), [
      SavedCall(
        id: 'call-1',
        userId: 'u-1',
        day: DateTime(2026, 1, 10),
        productId: 'p-1',
        productName: 'Cream',
        call: 'use',
        reasonCode: 'default',
        shortReason: 'Default.',
        numbers: const {'cycleDay': 10},
        createdAt: now,
      ),
    ]);
    final calls = store.listCalls('u-1');
    expect(calls, hasLength(1));
    expect(calls.single.productId, 'p-1');
    expect(calls.single.numbers['cycleDay'], 10);

    db.close();
    final reopened = AppDatabase.open(path: path);
    expect(
      (reopened.raw.select('PRAGMA user_version;').first.values.first as int),
      2,
    );
    expect(Store(reopened).findUserById('u-1')!.breakoutWeek, 'before_period');
    expect(Store(reopened).listCalls('u-1'), hasLength(1));
    reopened.close();
  });
}
