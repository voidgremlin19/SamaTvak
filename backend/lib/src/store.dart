import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

import 'database.dart';
import 'models.dart';
import 'validation.dart';

class Store {
  Store(this.db);

  final AppDatabase db;

  Database get _raw => db.raw;

  User? findUserByEmail(String email) {
    final rows =
        _raw.select('SELECT * FROM users WHERE email = ? LIMIT 1;', [email]);
    if (rows.isEmpty) return null;
    return _userFromRow(rows.first);
  }

  User? findUserById(String id) {
    final rows = _raw.select('SELECT * FROM users WHERE id = ? LIMIT 1;', [id]);
    if (rows.isEmpty) return null;
    return _userFromRow(rows.first);
  }

  User insertUser(User user) {
    _raw.execute(
      '''
      INSERT INTO users (
        id, email, password_hash, password_salt, name, skin_type,
        cycle_length, period_length, hormonal_contraception, breakout_week,
        anchor_stats_json, reminders_enabled, enable_fun_memes, token_version,
        created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        user.id,
        user.email,
        user.passwordHash,
        user.passwordSalt,
        user.name,
        user.skinType,
        user.cycleLength,
        user.periodLength,
        user.hormonalContraception ? 1 : 0,
        user.breakoutWeek,
        user.anchorStats == null
            ? null
            : jsonEncode(user.anchorStats!.toJson()),
        user.remindersEnabled ? 1 : 0,
        user.enableFunMemes ? 1 : 0,
        user.tokenVersion,
        user.createdAt.toUtc().toIso8601String(),
        user.updatedAt.toUtc().toIso8601String(),
      ],
    );
    return user;
  }

  User updateUser(User user) {
    _raw.execute(
      '''
      UPDATE users SET
        password_hash = ?, password_salt = ?, name = ?, skin_type = ?,
        cycle_length = ?, period_length = ?, hormonal_contraception = ?,
        breakout_week = ?, anchor_stats_json = ?, reminders_enabled = ?,
        enable_fun_memes = ?, token_version = ?, updated_at = ?
      WHERE id = ?;
      ''',
      [
        user.passwordHash,
        user.passwordSalt,
        user.name,
        user.skinType,
        user.cycleLength,
        user.periodLength,
        user.hormonalContraception ? 1 : 0,
        user.breakoutWeek,
        user.anchorStats == null
            ? null
            : jsonEncode(user.anchorStats!.toJson()),
        user.remindersEnabled ? 1 : 0,
        user.enableFunMemes ? 1 : 0,
        user.tokenVersion,
        user.updatedAt.toUtc().toIso8601String(),
        user.id,
      ],
    );
    return findUserById(user.id)!;
  }

  void deleteUser(String id) {
    _raw.execute('DELETE FROM users WHERE id = ?;', [id]);
  }

  List<PeriodStart> listPeriodStarts(String userId) {
    final rows = _raw.select(
      'SELECT * FROM period_starts WHERE user_id = ? ORDER BY started_on ASC;',
      [userId],
    );
    return rows.map(_periodFromRow).toList();
  }

  List<DateTime> periodStartDates(String userId) {
    return listPeriodStarts(userId).map((period) => period.startedOn).toList();
  }

  PeriodStart? findPeriodStartByDate(String userId, DateTime date) {
    final rows = _raw.select(
      'SELECT * FROM period_starts WHERE user_id = ? AND started_on = ? LIMIT 1;',
      [userId, formatDateOnly(date)],
    );
    return rows.isEmpty ? null : _periodFromRow(rows.first);
  }

  PeriodStart insertPeriodStart(PeriodStart period) {
    _raw.execute(
      '''
      INSERT INTO period_starts (id, user_id, started_on, source, created_at)
      VALUES (?, ?, ?, ?, ?);
      ''',
      [
        period.id,
        period.userId,
        formatDateOnly(period.startedOn),
        period.source,
        period.createdAt.toUtc().toIso8601String(),
      ],
    );
    return period;
  }

  bool deletePeriodStart(String userId, String id) {
    _raw.execute(
      'DELETE FROM period_starts WHERE user_id = ? AND id = ?;',
      [userId, id],
    );
    return _raw.updatedRows > 0;
  }

  List<Product> listProducts(String userId) {
    final rows = _raw.select(
      'SELECT * FROM products WHERE user_id = ? ORDER BY created_at ASC, rowid ASC;',
      [userId],
    );
    return rows.map(_productFromRow).toList();
  }

  Product? findProduct(String userId, String id) {
    final rows = _raw.select(
      'SELECT * FROM products WHERE user_id = ? AND id = ? LIMIT 1;',
      [userId, id],
    );
    return rows.isEmpty ? null : _productFromRow(rows.first);
  }

  Product insertProduct(Product product) {
    _raw.execute(
      '''
      INSERT INTO products (
        id, user_id, name, product_class, actives, is_active, started_on,
        created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        product.id,
        product.userId,
        product.name,
        product.productClass,
        product.actives,
        product.isActive ? 1 : 0,
        product.startedOn == null ? null : formatDateOnly(product.startedOn!),
        product.createdAt.toUtc().toIso8601String(),
        product.updatedAt.toUtc().toIso8601String(),
      ],
    );
    return product;
  }

  Product updateProduct(Product product) {
    _raw.execute(
      '''
      UPDATE products SET
        name = ?, product_class = ?, actives = ?, is_active = ?, started_on = ?,
        updated_at = ?
      WHERE user_id = ? AND id = ?;
      ''',
      [
        product.name,
        product.productClass,
        product.actives,
        product.isActive ? 1 : 0,
        product.startedOn == null ? null : formatDateOnly(product.startedOn!),
        product.updatedAt.toUtc().toIso8601String(),
        product.userId,
        product.id,
      ],
    );
    return findProduct(product.userId, product.id)!;
  }

  bool deleteProduct(String userId, String id) {
    _raw.execute(
        'DELETE FROM products WHERE user_id = ? AND id = ?;', [userId, id]);
    return _raw.updatedRows > 0;
  }

  void insertScan(Scan scan) {
    _raw.execute(
      '''
      INSERT INTO scans (
        id, user_id, taken_at, taken_on, cycle_index, cycle_day, cycle_length,
        days_to_next, phase, confidence,
        t_zone_redness, left_cheek_redness, right_cheek_redness,
        t_zone_shine, left_cheek_shine, right_cheek_shine,
        redness_z, shine_z, redness_z_by_zone_json, zones_above_redness,
        base_redness_median, base_redness_mad, base_shine_median, base_shine_mad,
        accepted, rejection_reasons_json, quality_json, note, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        scan.id,
        scan.userId,
        scan.takenAt.toUtc().toIso8601String(),
        formatDateOnly(scan.takenOn),
        scan.cycleIndex,
        scan.cycleDay,
        scan.cycleLength,
        scan.daysToNext,
        scan.phase,
        scan.confidence,
        scan.tZoneRedness,
        scan.leftCheekRedness,
        scan.rightCheekRedness,
        scan.tZoneShine,
        scan.leftCheekShine,
        scan.rightCheekShine,
        scan.rednessZ,
        scan.shineZ,
        jsonEncode(scan.rednessZByZone),
        scan.zonesAboveRedness,
        scan.baseline?.rednessMedian,
        scan.baseline?.rednessMad,
        scan.baseline?.shineMedian,
        scan.baseline?.shineMad,
        scan.accepted ? 1 : 0,
        jsonEncode(scan.rejectionReasons),
        jsonEncode(scan.quality.toJson()),
        scan.note,
        scan.createdAt.toUtc().toIso8601String(),
      ],
    );
  }

  Scan? findScan(String userId, String id) {
    final rows = _raw.select(
      'SELECT * FROM scans WHERE user_id = ? AND id = ? LIMIT 1;',
      [userId, id],
    );
    return rows.isEmpty ? null : _scanFromRow(rows.first);
  }

  List<Scan> listScans(
    String userId, {
    DateTime? from,
    DateTime? to,
    bool? accepted,
    int limit = 100,
    int offset = 0,
  }) {
    final where = <String>['user_id = ?'];
    final params = <Object?>[userId];
    if (from != null) {
      where.add('taken_on >= ?');
      params.add(formatDateOnly(from));
    }
    if (to != null) {
      where.add('taken_on <= ?');
      params.add(formatDateOnly(to));
    }
    if (accepted != null) {
      where.add('accepted = ?');
      params.add(accepted ? 1 : 0);
    }
    final safeLimit = limit.clamp(1, 500);
    final safeOffset = offset < 0 ? 0 : offset;
    final rows = _raw.select(
      'SELECT * FROM scans WHERE ${where.join(' AND ')} ORDER BY taken_at DESC, created_at DESC, rowid DESC LIMIT ? OFFSET ?;',
      [...params, safeLimit, safeOffset],
    );
    return rows.map(_scanFromRow).toList();
  }

  List<Scan> allScans(String userId) {
    final rows = _raw.select(
      'SELECT * FROM scans WHERE user_id = ? ORDER BY taken_at DESC, created_at DESC, rowid DESC;',
      [userId],
    );
    return rows.map(_scanFromRow).toList();
  }

  List<Scan> allAcceptedScans(String userId) {
    final rows = _raw.select(
      '''
      SELECT * FROM scans
      WHERE user_id = ? AND accepted = 1
      ORDER BY taken_on ASC, taken_at ASC, created_at ASC, rowid ASC;
      ''',
      [userId],
    );
    return rows.map(_scanFromRow).toList();
  }

  List<Scan> recentAcceptedScansBefore(
    String userId,
    DateTime takenAt, {
    int limit = 13,
  }) {
    final safeLimit = limit.clamp(1, 50);
    final rows = _raw.select(
      '''
      SELECT * FROM scans
      WHERE user_id = ? AND accepted = 1 AND taken_at <= ?
      ORDER BY taken_at DESC, created_at DESC, rowid DESC LIMIT ?;
      ''',
      [userId, takenAt.toUtc().toIso8601String(), safeLimit],
    );
    return rows.map(_scanFromRow).toList();
  }

  bool deleteScan(String userId, String id) {
    _raw.execute(
        'DELETE FROM scans WHERE user_id = ? AND id = ?;', [userId, id]);
    return _raw.updatedRows > 0;
  }

  DailyLog? findLogForDate(String userId, DateTime date) {
    final rows = _raw.select(
      'SELECT * FROM daily_logs WHERE user_id = ? AND logged_on = ? LIMIT 1;',
      [userId, formatDateOnly(date)],
    );
    return rows.isEmpty ? null : _logFromRow(rows.first);
  }

  DailyLog? findLogById(String userId, String id) {
    final rows = _raw.select(
      'SELECT * FROM daily_logs WHERE user_id = ? AND id = ? LIMIT 1;',
      [userId, id],
    );
    return rows.isEmpty ? null : _logFromRow(rows.first);
  }

  DailyLog insertLog(DailyLog log) {
    _raw.execute(
      '''
      INSERT INTO daily_logs (id, user_id, logged_on, kind, note, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        log.id,
        log.userId,
        formatDateOnly(log.loggedOn),
        log.kind,
        log.note,
        log.createdAt.toUtc().toIso8601String(),
        log.updatedAt.toUtc().toIso8601String(),
      ],
    );
    return log;
  }

  DailyLog updateLog(DailyLog log) {
    _raw.execute(
      '''
      UPDATE daily_logs SET kind = ?, note = ?, updated_at = ?
      WHERE user_id = ? AND id = ?;
      ''',
      [
        log.kind,
        log.note,
        log.updatedAt.toUtc().toIso8601String(),
        log.userId,
        log.id,
      ],
    );
    return findLogById(log.userId, log.id)!;
  }

  List<DailyLog> listLogs(
    String userId, {
    DateTime? from,
    DateTime? to,
    int limit = 100,
  }) {
    final where = <String>['user_id = ?'];
    final params = <Object?>[userId];
    if (from != null) {
      where.add('logged_on >= ?');
      params.add(formatDateOnly(from));
    }
    if (to != null) {
      where.add('logged_on <= ?');
      params.add(formatDateOnly(to));
    }
    final rows = _raw.select(
      'SELECT * FROM daily_logs WHERE ${where.join(' AND ')} ORDER BY logged_on DESC LIMIT ?;',
      [...params, limit.clamp(1, 500)],
    );
    return rows.map(_logFromRow).toList();
  }

  bool deleteLog(String userId, String id) {
    _raw.execute(
        'DELETE FROM daily_logs WHERE user_id = ? AND id = ?;', [userId, id]);
    return _raw.updatedRows > 0;
  }

  List<DailyLog> allLogs(String userId) {
    final rows = _raw.select(
      'SELECT * FROM daily_logs WHERE user_id = ? ORDER BY logged_on DESC;',
      [userId],
    );
    return rows.map(_logFromRow).toList();
  }

  void replaceCallsForDay(String userId, DateTime day, List<SavedCall> calls) {
    final key = formatDateOnly(day);
    _raw.execute(
      'DELETE FROM saved_calls WHERE user_id = ? AND day = ?;',
      [userId, key],
    );
    for (final call in calls) {
      _raw.execute(
        '''
        INSERT INTO saved_calls (
          id, user_id, day, product_id, product_name, call, reason_code,
          short_reason, numbers_json, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        ''',
        [
          call.id,
          call.userId,
          formatDateOnly(call.day),
          call.productId,
          call.productName,
          call.call,
          call.reasonCode,
          call.shortReason,
          jsonEncode(call.numbers),
          call.createdAt.toUtc().toIso8601String(),
        ],
      );
    }
  }

  List<SavedCall> listCalls(
    String userId, {
    DateTime? from,
    DateTime? to,
    int limit = 500,
  }) {
    final where = <String>['user_id = ?'];
    final params = <Object?>[userId];
    if (from != null) {
      where.add('day >= ?');
      params.add(formatDateOnly(from));
    }
    if (to != null) {
      where.add('day <= ?');
      params.add(formatDateOnly(to));
    }
    final rows = _raw.select(
      'SELECT * FROM saved_calls WHERE ${where.join(' AND ')} ORDER BY day DESC, created_at ASC, rowid ASC LIMIT ?;',
      [...params, limit.clamp(1, 1000)],
    );
    return rows.map(_callFromRow).toList();
  }

  List<SavedCall> allCalls(String userId) {
    final rows = _raw.select(
      'SELECT * FROM saved_calls WHERE user_id = ? ORDER BY day DESC, created_at ASC, rowid ASC;',
      [userId],
    );
    return rows.map(_callFromRow).toList();
  }

  User _userFromRow(Row row) => User(
        id: readString(row, 'id'),
        email: readString(row, 'email'),
        passwordHash: readString(row, 'password_hash'),
        passwordSalt: readString(row, 'password_salt'),
        name: readString(row, 'name'),
        skinType: readString(row, 'skin_type'),
        cycleLength: readInt(row, 'cycle_length'),
        periodLength: readInt(row, 'period_length'),
        breakoutWeek: readString(row, 'breakout_week'),
        anchorStats: ColorStats.tryFromJson(
          readJsonObject(readNullableString(row, 'anchor_stats_json')),
        ),
        hormonalContraception: readBool(row, 'hormonal_contraception'),
        remindersEnabled: readBool(row, 'reminders_enabled'),
        enableFunMemes: readBool(row, 'enable_fun_memes'),
        tokenVersion: readInt(row, 'token_version'),
        createdAt: readDateTime(row, 'created_at'),
        updatedAt: readDateTime(row, 'updated_at'),
      );

  PeriodStart _periodFromRow(Row row) => PeriodStart(
        id: readString(row, 'id'),
        userId: readString(row, 'user_id'),
        startedOn: readDateOnlyRow(row, 'started_on'),
        source: readString(row, 'source'),
        createdAt: readDateTime(row, 'created_at'),
      );

  Product _productFromRow(Row row) => Product(
        id: readString(row, 'id'),
        userId: readString(row, 'user_id'),
        name: readString(row, 'name'),
        productClass: readString(row, 'product_class'),
        actives: readString(row, 'actives'),
        isActive: readBool(row, 'is_active'),
        startedOn: readNullableDateOnlyRow(row, 'started_on'),
        createdAt: readDateTime(row, 'created_at'),
        updatedAt: readDateTime(row, 'updated_at'),
      );

  Scan _scanFromRow(Row row) {
    final rednessMedian = readNullableDouble(row, 'base_redness_median');
    final baseline = rednessMedian == null
        ? null
        : ScanBaseline(
            rednessMedian: rednessMedian,
            rednessMad: readDouble(row, 'base_redness_mad'),
            shineMedian: readDouble(row, 'base_shine_median'),
            shineMad: readDouble(row, 'base_shine_mad'),
          );
    return Scan(
      id: readString(row, 'id'),
      userId: readString(row, 'user_id'),
      takenAt: readDateTime(row, 'taken_at'),
      takenOn: readDateOnlyRow(row, 'taken_on'),
      cycleIndex: readNullableInt(row, 'cycle_index'),
      cycleDay: readNullableInt(row, 'cycle_day'),
      cycleLength: readNullableInt(row, 'cycle_length'),
      daysToNext: readNullableInt(row, 'days_to_next'),
      phase: readString(row, 'phase'),
      confidence: readString(row, 'confidence'),
      tZoneRedness: readDouble(row, 't_zone_redness'),
      leftCheekRedness: readDouble(row, 'left_cheek_redness'),
      rightCheekRedness: readDouble(row, 'right_cheek_redness'),
      tZoneShine: readDouble(row, 't_zone_shine'),
      leftCheekShine: readDouble(row, 'left_cheek_shine'),
      rightCheekShine: readDouble(row, 'right_cheek_shine'),
      rednessZ: readNullableDouble(row, 'redness_z'),
      shineZ: readNullableDouble(row, 'shine_z'),
      rednessZByZone: readZoneMap(readString(row, 'redness_z_by_zone_json')),
      zonesAboveRedness: readInt(row, 'zones_above_redness'),
      baseline: baseline,
      accepted: readBool(row, 'accepted'),
      rejectionReasons:
          readStringList(readString(row, 'rejection_reasons_json')),
      quality: ScanQuality.fromJson(
        readJsonObject(readString(row, 'quality_json')),
      ),
      note: readNullableString(row, 'note'),
      createdAt: readDateTime(row, 'created_at'),
    );
  }

  DailyLog _logFromRow(Row row) => DailyLog(
        id: readString(row, 'id'),
        userId: readString(row, 'user_id'),
        loggedOn: readDateOnlyRow(row, 'logged_on'),
        kind: readString(row, 'kind'),
        note: readNullableString(row, 'note'),
        createdAt: readDateTime(row, 'created_at'),
        updatedAt: readDateTime(row, 'updated_at'),
      );

  SavedCall _callFromRow(Row row) => SavedCall(
        id: readString(row, 'id'),
        userId: readString(row, 'user_id'),
        day: readDateOnlyRow(row, 'day'),
        productId: readString(row, 'product_id'),
        productName: readString(row, 'product_name'),
        call: readString(row, 'call'),
        reasonCode: readString(row, 'reason_code'),
        shortReason: readString(row, 'short_reason'),
        numbers: readJsonObject(readString(row, 'numbers_json')),
        createdAt: readDateTime(row, 'created_at'),
      );
}
