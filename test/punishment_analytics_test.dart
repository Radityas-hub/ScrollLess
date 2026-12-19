import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/features/punishment/services/daily_streak_calculator.dart';
import 'package:scrollless/features/punishment/services/weekly_usage_service.dart';

class _FakeUsageRepo implements UsageRepository {
  _FakeUsageRepo(this.minutesByDayAndPkg, {this.throwOnRead = false});

  final Map<DateTime, Map<String, int>> minutesByDayAndPkg;
  final bool throwOnRead;

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async {
    if (throwOnRead) throw StateError('usage error');
    final dayKey = DateTime(start.year, start.month, start.day);
    final entries = minutesByDayAndPkg[dayKey];
    if (entries == null) return const <UsageSnapshot>[];
    return entries.entries
        .map(
          (e) => UsageSnapshot(
            packageName: e.key,
            foregroundDuration: Duration(minutes: e.value),
            capturedAt: end,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<bool> hasUsagePermission() async => true;

  @override
  Future<void> requestUsagePermission() async {}
}

class _FakeRuleRepo implements LimitRuleRepository {
  _FakeRuleRepo(this.rules, {this.throwOnRead = false});

  final List<LimitRule> rules;
  final bool throwOnRead;

  @override
  Future<void> delete(String packageName) async {}

  @override
  Future<List<LimitRule>> getAll() async {
    if (throwOnRead) throw StateError('rule error');
    return rules;
  }

  @override
  Future<void> save(LimitRule rule) async {}
}

void main() {
  final now = DateTime(2026, 11, 2, 14, 41);

  group('calculatePunishmentSummary', () {
    test('pengguna baru tanpa aktivitas mengembalikan streak 0 dan bersih', () {
      final summary = calculatePunishmentSummary(
        violations: const <Violation>[],
        reminders: const <ReminderRecord>[],
        focusSessions: const <FocusChallengeSession>[],
        now: now,
      );

      expect(summary.currentStreakDays, 0);
      expect(summary.bestStreakDays, 0);
      expect(summary.successfulBreaksAllTime, 0);
      expect(summary.successfulBreaksToday, 0);
      expect(summary.focusChallengesCompleted, 0);
      expect(summary.totalPenaltyPoints, 0);
      expect(summary.isTodayClean, isTrue);
    });

    test('menghitung streak 5 hari bersih berturut-turut', () {
      final summary = calculatePunishmentSummary(
        violations: const <Violation>[],
        reminders: [
          ReminderRecord(
            id: 'ig:2026-10-29',
            packageName: 'com.instagram.android',
            notifiedAt: DateTime(2026, 10, 29, 20, 0),
            usageMinutes: 31,
            limitMinutes: 30,
            outcome: ReminderOutcome.takenBreak,
          ),
          ReminderRecord(
            id: 'ig:2026-11-02',
            packageName: 'com.instagram.android',
            notifiedAt: DateTime(2026, 11, 2, 13, 0),
            usageMinutes: 31,
            limitMinutes: 30,
            outcome: ReminderOutcome.takenBreak,
          ),
        ],
        focusSessions: [
          FocusChallengeSession(
            id: 'fc-1',
            durationSeconds: 300,
            completedAt: DateTime(2026, 11, 2, 14, 0),
            activityLabel: 'Breathe & reset',
          ),
        ],
        now: now,
      );

      expect(summary.currentStreakDays, 5);
      expect(summary.bestStreakDays, 5);
      expect(summary.successfulBreaksAllTime, 2);
      expect(summary.successfulBreaksToday, 1);
      expect(summary.focusChallengesCompleted, 1);
      expect(summary.focusChallengesToday, 1);
      expect(summary.totalPenaltyPoints, 0);
    });

    test(
      'pelanggaran hari ini mereset currentStreak ke 0 tapi menjaga bestStreak',
      () {
        final summary = calculatePunishmentSummary(
          violations: [
            Violation(
              id: 'penalty:ig:2026-11-02',
              packageName: 'com.instagram.android',
              occurredAt: DateTime(2026, 11, 2, 12, 0),
              overLimitMinutes: 6,
              penaltyPoints: 10,
            ),
          ],
          reminders: const <ReminderRecord>[],
          focusSessions: [
            FocusChallengeSession(
              id: 'fc-old',
              durationSeconds: 300,
              completedAt: DateTime(2026, 10, 30, 10, 0),
              activityLabel: 'Breathe & reset',
            ),
          ],
          now: now,
        );

        expect(summary.currentStreakDays, 0);
        expect(summary.bestStreakDays, 3);
        expect(summary.totalPenaltyPoints, 10);
        expect(summary.totalViolations, 1);
        expect(summary.isTodayClean, isFalse);
      },
    );

    test('pelanggaran 2 hari lalu menghasilkan streak 2 hari berjalan', () {
      final summary = calculatePunishmentSummary(
        violations: [
          Violation(
            id: 'penalty:ig:2026-10-31',
            packageName: 'com.instagram.android',
            occurredAt: DateTime(2026, 10, 31, 21, 0),
            overLimitMinutes: 5,
            penaltyPoints: 10,
          ),
        ],
        reminders: const <ReminderRecord>[],
        focusSessions: const <FocusChallengeSession>[],
        now: now,
      );

      expect(summary.currentStreakDays, 2);
      expect(summary.bestStreakDays, 2);
      expect(summary.isTodayClean, isTrue);
    });

    test('mengabaikan record dan sesi demo secara default', () {
      final summary = calculatePunishmentSummary(
        violations: const <Violation>[],
        reminders: [
          ReminderRecord(
            id: 'demo:1',
            packageName: 'com.instagram.android',
            notifiedAt: now,
            usageMinutes: 32,
            limitMinutes: 30,
            outcome: ReminderOutcome.demoSimulated,
          ),
        ],
        focusSessions: [
          FocusChallengeSession(
            id: 'fc-demo',
            durationSeconds: 30,
            completedAt: now,
            activityLabel: 'Breathe & reset',
            isDemoSimulated: true,
          ),
        ],
        now: now,
      );

      expect(summary.currentStreakDays, 0);
      expect(summary.focusChallengesCompleted, 0);
    });
  });

  group('WeeklyUsageService', () {
    test('menghitung 7 hari terakhir, rata-rata, dan limit gabungan', () async {
      final usageMap = <DateTime, Map<String, int>>{
        DateTime(2026, 10, 27): {
          'com.instagram.android': 48,
          'com.zhiliaoapp.musically': 30,
        }, // 78
        DateTime(2026, 10, 28): {
          'com.instagram.android': 40,
          'com.zhiliaoapp.musically': 28,
        }, // 68
        DateTime(2026, 10, 29): {'com.instagram.android': 59}, // 59
        DateTime(2026, 10, 30): {'com.instagram.android': 55}, // 55
        DateTime(2026, 10, 31): {'com.instagram.android': 51}, // 51
        DateTime(2026, 11, 1): {'com.instagram.android': 48}, // 48
        DateTime(2026, 11, 2): {
          'com.instagram.android': 28,
          'com.zhiliaoapp.musically': 19,
          'com.unrelated.app': 99, // harus diabaikan
        }, // 47
      };
      final service = WeeklyUsageService(
        usageRepository: _FakeUsageRepo(usageMap),
        limitRuleRepository: _FakeRuleRepo(const [
          LimitRule(
            packageName: 'com.instagram.android',
            appName: 'Instagram',
            dailyLimitMinutes: 30,
          ),
          LimitRule(
            packageName: 'com.zhiliaoapp.musically',
            appName: 'TikTok',
            dailyLimitMinutes: 30,
          ),
        ]),
      );

      final result = await service.loadLast7Days(now: now);

      expect(result.days, hasLength(7));
      expect(result.days.map((d) => d.totalMinutes), [
        78,
        68,
        59,
        55,
        51,
        48,
        47,
      ]);
      expect(result.days.last.isToday, isTrue);
      expect(result.days.first.isToday, isFalse);
      expect(result.dailyAverageMinutes, 58);
      expect(result.combinedDailyLimitMinutes, 60);
      expect(result.hasAnyUsage, isTrue);
    });

    test(
      'fallback aman saat repository gagal membaca atau belum ada rule',
      () async {
        final service = WeeklyUsageService(
          usageRepository: _FakeUsageRepo(const {}, throwOnRead: true),
          limitRuleRepository: _FakeRuleRepo(const [], throwOnRead: true),
        );

        final result = await service.loadLast7Days(now: now);

        expect(result.days, hasLength(7));
        expect(result.dailyAverageMinutes, 0);
        expect(result.combinedDailyLimitMinutes, 60);
        expect(result.hasAnyUsage, isFalse);
      },
    );
  });
}
