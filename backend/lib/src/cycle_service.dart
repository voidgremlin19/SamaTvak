import 'package:ritu_engine/ritu_engine.dart' as engine;

import 'errors.dart';
import 'models.dart';
import 'security.dart';
import 'store.dart';
import 'validation.dart';

class CycleService {
  CycleService(this.store);

  final Store store;

  engine.CycleStatus statusFor(
    User user,
    List<DateTime> starts,
    DateTime onDate,
  ) {
    final date = dateOnly(onDate);
    return engine.computeCycleStatus(
      config: engine.CycleConfig(
        periodStarts: starts,
        hormonalContraception: user.hormonalContraception,
        defaultCycleLength: user.cycleLength,
      ),
      onDate: date,
    );
  }

  int? effectiveCycleLength(User user, List<DateTime> starts) {
    if (user.hormonalContraception) return null;
    return engine.averageCycleLength(starts) ?? user.cycleLength;
  }

  Map<String, Object?> snapshot(User user, {DateTime? onDate}) {
    final starts = store.periodStartDates(user.id);
    final date = dateOnly(onDate ?? DateTime.now());
    final status = statusFor(user, starts, date);
    final effective = effectiveCycleLength(user, starts);
    DateTime? nextStart;
    DateTime? nextEnd;
    if (!user.hormonalContraception && starts.isNotEmpty && effective != null) {
      nextStart = dateOnly(starts.last).add(Duration(days: effective));
      nextEnd = nextStart.add(Duration(days: user.periodLength - 1));
    }
    return {
      'cycleDay': status.cycleDay,
      'cycleLength': status.cycleLength,
      'phase': status.phase.name,
      'confidence': status.confidence.name,
      'daysUntilPredictedPeriod': status.daysUntilPredictedPeriod,
      'isLate': status.isLate,
      'label': status.label,
      'isLearning': status.isLearning,
      'hormonalContraception': user.hormonalContraception,
      'effectiveCycleLength': effective,
      'nextPredictedStart':
          nextStart == null ? null : formatDateOnly(nextStart),
      'nextPredictedEnd': nextEnd == null ? null : formatDateOnly(nextEnd),
      'loggedPeriodStarts': starts.map(formatDateOnly).toList(),
    };
  }

  List<DateTime> predictedStarts(User user, List<DateTime> starts,
      {DateTime? now}) {
    if (user.hormonalContraception || starts.isEmpty) return const [];
    final effective = engine.averageCycleLength(starts) ?? user.cycleLength;
    if (effective <= 0) return const [];
    final today = dateOnly(now ?? DateTime.now());
    final sorted = starts.map(dateOnly).toList()..sort();
    final last = sorted.last;
    final second = last.add(Duration(days: effective));
    DateTime next;
    if (second.isBefore(today)) {
      final diffDays = today.difference(last).inDays;
      var cycles = (diffDays / effective).ceil();
      if (cycles < 1) cycles = 1;
      next = last.add(Duration(days: effective * cycles));
    } else {
      next = second;
    }
    final horizon = today.add(const Duration(days: 400));
    final result = <DateTime>[];
    var guard = 0;
    while (!next.isAfter(horizon) && guard < 500) {
      result.add(next);
      next = next.add(Duration(days: effective));
      guard++;
    }
    return result;
  }

  Map<String, Object?> periods(User user) {
    final starts = store.listPeriodStarts(user.id);
    final dates = starts.map((period) => period.startedOn).toList();
    final predicted = predictedStarts(user, dates);
    return {
      'starts': starts.map((period) => period.toJson()).toList(),
      'predictedStarts': predicted.map(formatDateOnly).toList(),
      'periodLength': user.periodLength,
      'effectiveCycleLength': effectiveCycleLength(user, dates),
      'hormonalContraception': user.hormonalContraception,
    };
  }

  Map<String, Object?> calendarMonth(User user, int year, int month,
      {DateTime? now}) {
    if (year < 1900 || year > 2200 || month < 1 || month > 12) {
      throw ApiException.badRequest(
        'year must be 1900..2200 and month must be 1..12.',
        code: 'validation_error',
      );
    }
    final starts = store.periodStartDates(user.id).map(dateOnly).toList()
      ..sort();
    final effective = effectiveCycleLength(user, starts);
    final firstOfMonth = DateTime(year, month, 1);
    final lastOfMonth = DateTime(year, month + 1, 0);
    final today = dateOnly(now ?? DateTime.now());

    final loggedDays = <String>{};
    for (final start in starts) {
      for (var offset = 0; offset < user.periodLength; offset++) {
        final day = start.add(Duration(days: offset));
        if (!day.isBefore(firstOfMonth) && !day.isAfter(lastOfMonth)) {
          loggedDays.add(formatDateOnly(day));
        }
      }
    }

    final predictedDays = <String>{};
    if (!user.hormonalContraception && starts.isNotEmpty && effective != null) {
      final lastStart = starts.last;
      final target =
          firstOfMonth.subtract(Duration(days: user.periodLength - 1));
      var cycles = target.isAfter(lastStart)
          ? (target.difference(lastStart).inDays / effective).ceil()
          : 1;
      if (cycles < 1) cycles = 1;
      var next = lastStart.add(Duration(days: effective * cycles));
      var guard = 0;
      while (!next.isAfter(lastOfMonth) && guard < 500) {
        for (var offset = 0; offset < user.periodLength; offset++) {
          final day = next.add(Duration(days: offset));
          if (!day.isBefore(firstOfMonth) &&
              !day.isAfter(lastOfMonth) &&
              !day.isBefore(today)) {
            final key = formatDateOnly(day);
            if (!loggedDays.contains(key)) predictedDays.add(key);
          }
        }
        next = next.add(Duration(days: effective));
        guard++;
      }
    }

    final todayKey = formatDateOnly(today);
    final days = <Map<String, Object?>>[];
    for (var dayNum = 1; dayNum <= lastOfMonth.day; dayNum++) {
      final day = DateTime(year, month, dayNum);
      final key = formatDateOnly(day);
      int? cycleDay;
      var phase = 'unknown';
      if (!user.hormonalContraception &&
          starts.isNotEmpty &&
          effective != null) {
        DateTime? lastStart;
        for (final start in starts) {
          if (!start.isAfter(day)) lastStart = start;
        }
        if (lastStart != null) {
          cycleDay = day.difference(lastStart).inDays + 1;
          phase =
              engine.phaseForDay(day: cycleDay, cycleLength: effective).name;
        }
      }
      days.add({
        'date': key,
        'cycleDay': cycleDay,
        'phase': phase,
        'isLoggedPeriod': loggedDays.contains(key),
        'isPredictedPeriod': predictedDays.contains(key),
        'isToday': key == todayKey,
      });
    }
    return {
      'year': year,
      'month': month,
      'effectiveCycleLength': effective,
      'periodLength': user.periodLength,
      'days': days,
      'loggedStarts': starts.map(formatDateOnly).toList(),
    };
  }

  ({PeriodStart period, bool created}) addPeriodStart(
    User user,
    Map<String, dynamic> body,
  ) {
    final startedOn = parseDateOnly(body['startedOn'], 'startedOn');
    final source = validateCycleSource(body['source']);
    final today = dateOnly(DateTime.now());
    if (startedOn.isAfter(today)) {
      throw ApiException.badRequest(
        'startedOn cannot be in the future.',
        code: 'validation_error',
      );
    }
    if (startedOn.year < 1900) {
      throw ApiException.badRequest(
        'startedOn must be after 1900.',
        code: 'validation_error',
      );
    }
    final existing = store.findPeriodStartByDate(user.id, startedOn);
    if (existing != null) {
      return (period: existing, created: false);
    }
    final now = DateTime.now().toUtc();
    final period = PeriodStart(
      id: generateId('ps'),
      userId: user.id,
      startedOn: startedOn,
      source: source,
      createdAt: now,
    );
    store.insertPeriodStart(period);
    return (period: period, created: true);
  }

  void deletePeriodStart(User user, String id) {
    final deleted = store.deletePeriodStart(user.id, id);
    if (!deleted) {
      throw ApiException.notFound('Period start not found.');
    }
  }
}
