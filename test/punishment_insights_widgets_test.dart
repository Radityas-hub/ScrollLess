import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/models/punishment_summary.dart';
import 'package:scrollless/features/punishment/services/weekly_usage_service.dart';
import 'package:scrollless/features/punishment/widgets/small_wins_grid.dart';
import 'package:scrollless/features/punishment/widgets/weekly_usage_card.dart';

void main() {
  final sampleWeekly = WeeklyUsageSummary(
    days: [
      DailyUsagePoint(
        date: DateTime(2026, 10, 27),
        totalMinutes: 78,
        isToday: false,
      ),
      DailyUsagePoint(
        date: DateTime(2026, 10, 28),
        totalMinutes: 68,
        isToday: false,
      ),
      DailyUsagePoint(
        date: DateTime(2026, 10, 29),
        totalMinutes: 59,
        isToday: false,
      ),
      DailyUsagePoint(
        date: DateTime(2026, 10, 30),
        totalMinutes: 55,
        isToday: false,
      ),
      DailyUsagePoint(
        date: DateTime(2026, 10, 31),
        totalMinutes: 51,
        isToday: false,
      ),
      DailyUsagePoint(
        date: DateTime(2026, 11, 1),
        totalMinutes: 48,
        isToday: false,
      ),
      DailyUsagePoint(
        date: DateTime(2026, 11, 2),
        totalMinutes: 47,
        isToday: true,
      ),
    ],
    dailyAverageMinutes: 58,
    combinedDailyLimitMinutes: 60,
  );

  group('WeeklyUsageCard', () {
    testWidgets('menampilkan rata-rata harian, limit, dan 7 batang', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: WeeklyUsageCard(weeklyUsage: AsyncData(sampleWeekly)),
          ),
        ),
      );

      expect(find.text('Weekly usage'), findsOneWidget);
      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.textContaining('58'), findsOneWidget);
      expect(find.text('60 min limit'), findsOneWidget);
      expect(find.text('78'), findsOneWidget);
      expect(find.text('47'), findsOneWidget);
      expect(find.textContaining('Monday is today, so far'), findsOneWidget);
    });

    testWidgets('menampilkan loading dan error state dengan aksi retry', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: WeeklyUsageCard(
              weeklyUsage: const AsyncLoading(),
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: WeeklyUsageCard(
              weeklyUsage: AsyncError(StateError('fail'), StackTrace.empty),
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('weekly-usage-retry')));
      expect(retried, isTrue);
    });
  });

  group('SmallWinsGrid', () {
    testWidgets('menampilkan 4 metrik dan merespons tap Focus & Penalty', (
      tester,
    ) async {
      var tappedFocus = false;
      var tappedPenalty = false;

      const summary = PunishmentSummary(
        currentStreakDays: 5,
        bestStreakDays: 5,
        successfulBreaksAllTime: 24,
        successfulBreaksToday: 3,
        focusChallengesCompleted: 12,
        focusChallengesToday: 2,
        totalPenaltyPoints: 10,
        totalViolations: 1,
        isTodayClean: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SmallWinsGrid(
                summary: const AsyncData(summary),
                onTapFocusChallenges: () => tappedFocus = true,
                onTapPenaltyPoints: () => tappedPenalty = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Your small wins'), findsOneWidget);
      expect(find.text('Current streak'), findsOneWidget);
      expect(find.text('Successful breaks'), findsOneWidget);
      expect(find.text('All time · 3 today'), findsOneWidget);
      expect(find.text('Focus challenges'), findsOneWidget);
      expect(find.text('Penalty points'), findsOneWidget);

      await tester.tap(find.byKey(const Key('small-win-focus')));
      await tester.tap(find.byKey(const Key('small-win-penalty')));
      expect(tappedFocus, isTrue);
      expect(tappedPenalty, isTrue);
    });
  });
}
