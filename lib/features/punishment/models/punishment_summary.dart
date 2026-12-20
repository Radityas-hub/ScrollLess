// Ringkasan statistik gamifikasi dan penalti yang dipakai bersama oleh halaman Insights dan Dashboard utama.
class PunishmentSummary {
  const PunishmentSummary({
    required this.currentStreakDays,
    required this.bestStreakDays,
    required this.successfulBreaksAllTime,
    required this.successfulBreaksToday,
    required this.focusChallengesCompleted,
    required this.focusChallengesToday,
    required this.totalPenaltyPoints,
    required this.totalViolations,
    required this.isTodayClean,
  });

  static const empty = PunishmentSummary(
    currentStreakDays: 0,
    bestStreakDays: 0,
    successfulBreaksAllTime: 0,
    successfulBreaksToday: 0,
    focusChallengesCompleted: 0,
    focusChallengesToday: 0,
    totalPenaltyPoints: 0,
    totalViolations: 0,
    isTodayClean: true,
  );

  final int currentStreakDays;
  final int bestStreakDays;
  final int successfulBreaksAllTime;
  final int successfulBreaksToday;
  final int focusChallengesCompleted;
  final int focusChallengesToday;
  final int totalPenaltyPoints;
  final int totalViolations;
  final bool isTodayClean;
}
