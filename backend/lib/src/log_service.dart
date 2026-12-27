import 'errors.dart';
import 'models.dart';
import 'security.dart';
import 'store.dart';
import 'validation.dart';

class LogService {
  LogService(this.store);

  final Store store;

  List<DailyLog> listLogs(
    String userId, {
    DateTime? from,
    DateTime? to,
    int limit = 100,
  }) {
    return store.listLogs(userId, from: from, to: to, limit: limit);
  }

  ({DailyLog log, bool created}) upsertLog(
    User user,
    Map<String, dynamic> body,
  ) {
    final kind = validateLogKind(body['kind']);
    final loggedOn =
        optionalDateOnly(body, 'loggedOn') ?? dateOnly(DateTime.now());
    if (loggedOn.year < 1900) {
      throw ApiException.badRequest(
        'loggedOn must be after 1900.',
        code: 'validation_error',
      );
    }
    if (loggedOn.isAfter(dateOnly(DateTime.now()))) {
      throw ApiException.badRequest(
        'loggedOn cannot be in the future.',
        code: 'validation_error',
      );
    }
    final note = optionalString(body, 'note', maxLength: 280);
    final now = DateTime.now().toUtc();
    final existing = store.findLogForDate(user.id, loggedOn);
    if (existing != null) {
      final updated = existing.copyWith(kind: kind, note: note, updatedAt: now);
      return (log: store.updateLog(updated), created: false);
    }
    final log = DailyLog(
      id: generateId('log'),
      userId: user.id,
      loggedOn: loggedOn,
      kind: kind,
      note: note,
      createdAt: now,
      updatedAt: now,
    );
    return (log: store.insertLog(log), created: true);
  }

  void deleteLogOn(User user, DateTime date) {
    final existing = store.findLogForDate(user.id, date);
    if (existing == null || !store.deleteLog(user.id, existing.id)) {
      throw ApiException.notFound('Log not found.');
    }
  }
}
