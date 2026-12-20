import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/features/punishment/models/punishment_summary.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

// Fungsi murni ini menghitung streak harian, jeda yang berhasil, sesi fokus, dan total poin penalti
// langsung dari kumpulan data lokal secara konsisten.
PunishmentSummary calculatePunishmentSummary({
  required List<Violation> violations,
  required List<ReminderRecord> reminders,
  required List<FocusChallengeSession> focusSessions,
  required DateTime now,
  Iterable<DateTime> activeDays = const <DateTime>[],
  bool includeDemo = false,
}) {
  final today = _dateOnly(now);

  final validReminders = reminders
      .where((r) => includeDemo || r.outcome != ReminderOutcome.demoSimulated)
      .toList(growable: false);

  final validSessions = focusSessions
      .where((s) => includeDemo || !s.isDemoSimulated)
      .toList(growable: false);

  var breaksAllTime = 0;
  var breaksToday = 0;
  for (final record in validReminders) {
    if (record.outcome != ReminderOutcome.takenBreak) continue;
    breaksAllTime++;
    if (_dateOnly(record.notifiedAt) == today) {
      breaksToday++;
    }
  }

  var focusToday = 0;
  for (final session in validSessions) {
    if (_dateOnly(session.completedAt) == today) {
      focusToday++;
    }
  }

  final violationDays = <DateTime>{
    for (final v in violations) _dateOnly(v.occurredAt),
  };

  final activityDays = <DateTime>{
    for (final d in activeDays) _dateOnly(d),
    for (final r in validReminders) _dateOnly(r.notifiedAt),
    for (final s in validSessions) _dateOnly(s.completedAt),
    ...violationDays,
  }..removeWhere((day) => day.isAfter(today));

  final isTodayClean = !violationDays.contains(today);

  var currentStreak = 0;
  var bestStreak = 0;

  if (activityDays.isNotEmpty) {
    var earliest = activityDays.first;
    for (final day in activityDays) {
      if (day.isBefore(earliest)) earliest = day;
    }

    var running = 0;
    var cursor = earliest;
    while (!cursor.isAfter(today)) {
      if (violationDays.contains(cursor)) {
        running = 0;
      } else {
        running++;
        if (running > bestStreak) bestStreak = running;
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    currentStreak = isTodayClean ? running : 0;
  }

  return PunishmentSummary(
    currentStreakDays: currentStreak,
    bestStreakDays: bestStreak,
    successfulBreaksAllTime: breaksAllTime,
    successfulBreaksToday: breaksToday,
    focusChallengesCompleted: validSessions.length,
    focusChallengesToday: focusToday,
    totalPenaltyPoints: PenaltyService.totalPoints(violations),
    totalViolations: violations.length,
    isTodayClean: isTodayClean,
  );
}
