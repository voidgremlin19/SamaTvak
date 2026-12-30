import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../notifications/reminder_service.dart';

String describeError(Object error) {
  if (error is RituApiException) return error.message;
  return 'Something went wrong. Please try again.';
}

class RituController extends ChangeNotifier {
  RituController({
    required this.backend,
    required this.sessionStore,
    ReminderService? reminders,
  }) : reminders = reminders ?? const NoopReminderService();

  final RituBackend backend;
  final SessionStore sessionStore;
  final ReminderService reminders;
  bool? _reminderSyncState;

  String? _token;
  UserProfile? user;
  TodayData? today;
  CurveData? curve;
  List<Product> products = const [];
  PeriodsData? periods;
  List<DailyLog> recentLogs = const [];

  bool _initialized = false;
  bool _loading = false;
  String? _error;
  Future<void>? _restoreFuture;
  Future<void>? _refreshFuture;
  bool _disposed = false;

  bool get initialized => _initialized;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get hasSession => _token != null && _token!.isNotEmpty;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> restoreSession() {
    if (_initialized) return Future.value();
    return _restoreFuture ??= _doRestore();
  }

  Future<void> _doRestore() async {
    try {
      final stored = await sessionStore.readToken();
      if (stored == null || stored.trim().isEmpty) {
        _initialized = true;
        _notify();
        return;
      }
      _token = stored;
      backend.setToken(stored);
      await refreshAll();
    } catch (_) {
      _error = 'Could not restore your session. Please sign in again.';
    } finally {
      _initialized = true;
      _notify();
    }
  }

  Future<void> _applySession(AuthSessionData session) async {
    _token = session.token;
    backend.setToken(session.token);
    user = session.user;
    await sessionStore.writeToken(session.token);
  }

  Future<void> login({required String email, required String password}) async {
    final session = await backend.login(email: email, password: password);
    await _applySession(session);
    _notify();
    await refreshAll();
  }

  Future<void> register({
    required String email,
    required String password,
    String? name,
  }) async {
    final session = await backend.register(
      email: email,
      password: password,
      name: name,
    );
    await _applySession(session);
    _notify();
    await refreshAll();
  }

  Future<void> logout() async {
    try {
      await backend.logout();
    } catch (_) {
      // Local sign-out still proceeds if the token already expired.
    }
    await _clearSession();
    _notify();
  }

  Future<void> deleteAccount() async {
    await backend.deleteAccount();
    await _clearSession();
    _notify();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final session = await backend.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    await _applySession(session);
    _notify();
  }

  Future<void> _clearSession() async {
    _token = null;
    backend.setToken(null);
    user = null;
    today = null;
    curve = null;
    products = const [];
    periods = null;
    recentLogs = const [];
    _error = null;
    _reminderSyncState = null;
    try {
      await reminders.sync(enabled: false);
    } catch (_) {
      // Reminder cleanup must never block sign-out.
    }
    try {
      await sessionStore.clearToken();
    } catch (_) {
      // Ignore storage errors during sign-out.
    }
  }

  Future<void> refreshAll() {
    if (_refreshFuture != null) return _refreshFuture!;
    final future = _refresh();
    _refreshFuture = future;
    return future;
  }

  Future<void> _refresh() async {
    if (!hasSession) return;
    _loading = true;
    _notify();
    try {
      await _loadAll();
    } finally {
      _loading = false;
      _refreshFuture = null;
      _notify();
    }
  }

  Future<void> _loadAll() async {
    try {
      final results = await Future.wait<Object>([
        backend.fetchProfile(),
        backend.fetchToday(),
        backend.fetchCurve(),
        backend.fetchProducts(),
        backend.fetchPeriods(),
        backend.fetchLogs(limit: 20),
      ]);
      user = results[0] as UserProfile;
      today = results[1] as TodayData;
      curve = results[2] as CurveData;
      products = results[3] as List<Product>;
      periods = results[4] as PeriodsData;
      recentLogs = results[5] as List<DailyLog>;
      _error = null;
      await _syncReminders(user?.remindersEnabled ?? false);
    } on RituApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearSession();
      } else {
        _error = error.message;
      }
    } catch (_) {
      _error = 'Could not load your data. Check your connection and try again.';
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on RituApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearSession();
        _notify();
      }
      rethrow;
    }
  }

  Future<void> _syncReminders(
    bool enabled, {
    bool requestPermission = false,
  }) async {
    if (!requestPermission && _reminderSyncState == enabled) return;
    _reminderSyncState = enabled;
    await reminders.sync(
      enabled: enabled,
      requestPermission: requestPermission,
    );
  }

  Future<void> updateProfile(Map<String, Object?> fields) async {
    await _guard(() async {
      user = await backend.updateProfile(fields);
    });
    if (fields.containsKey('remindersEnabled')) {
      _reminderSyncState = null;
      await _syncReminders(
        user?.remindersEnabled ?? false,
        requestPermission: true,
      );
    }
    await refreshAll();
  }

  Future<Map<String, dynamic>> exportData() => _guard(backend.exportData);

  Future<AddPeriodResult> addPeriod(String startedOn) async {
    final result = await _guard(() => backend.addPeriod(startedOn));
    await refreshAll();
    return result;
  }

  Future<void> deletePeriod(String id) async {
    await _guard(() => backend.deletePeriod(id));
    await refreshAll();
  }

  Future<CalendarData> fetchCalendar(int year, int month) =>
      _guard(() => backend.fetchCalendar(year, month));

  Future<Product> addProduct({
    required String name,
    required String productClass,
    required String actives,
    required bool isActive,
    String? startedOn,
  }) async {
    final product = await _guard(
      () => backend.addProduct(
        name: name,
        productClass: productClass,
        actives: actives,
        isActive: isActive,
        startedOn: startedOn,
      ),
    );
    await refreshAll();
    return product;
  }

  Future<Product> updateProduct(String id, Map<String, Object?> fields) async {
    final product = await _guard(() => backend.updateProduct(id, fields));
    await refreshAll();
    return product;
  }

  Future<void> deleteProduct(String id) async {
    await _guard(() => backend.deleteProduct(id));
    await refreshAll();
  }

  Future<ScanRecord> submitScan(ScanMetricsPayload payload) async {
    final scan = await _guard(() => backend.submitScan(payload));
    await refreshAll();
    return scan;
  }

  Future<LogSaveResult> saveLog({
    required String kind,
    String? note,
    String? loggedOn,
  }) async {
    final result = await _guard(
      () => backend.saveLog(kind: kind, note: note, loggedOn: loggedOn),
    );
    await refreshAll();
    return result;
  }
}
