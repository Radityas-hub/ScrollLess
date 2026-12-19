import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/models/punishment_summary.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/screens/progress_screen.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';
import 'package:scrollless/features/punishment/services/weekly_usage_service.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';

class _InMemoryViolationRepository implements ViolationRepository {
  final Map<String, Violation> _items = <String, Violation>{};

  @override
  Future<void> clear() async => _items.clear();

  @override
  Future<List<Violation>> getAll() async {
    final list = _items.values.toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return list;
  }

  @override
  Future<Violation?> getById(String id) async => _items[id];

  @override
  Future<void> save(Violation violation) async {
    _items[violation.id] = violation;
  }
}

void main() {
  late Directory tempDir;
  late FocusChallengeStore demoStore;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('progress_demo_ui');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(FocusChallengeSessionAdapter());
    }
    demoStore = await FocusChallengeStore.open(boxName: 'demo_ui_focus');
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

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

  const sampleSummary = PunishmentSummary(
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

  final sampleViolations = [
    Violation(
      id: 'penalty:ig:2026-11-01',
      packageName: 'com.instagram.android',
      occurredAt: DateTime(2026, 11, 1, 20, 15),
      overLimitMinutes: 7,
      penaltyPoints: 10,
    ),
  ];

  testWidgets(
    'ProgressScreen menampilkan Weekly usage, Small wins, Penalty & Reminder history',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            weeklyUsageProvider.overrideWith((ref) async => sampleWeekly),
            punishmentSummaryProvider.overrideWith(
              (ref) async => sampleSummary,
            ),
            violationListProvider.overrideWith((ref) async => sampleViolations),
            focusChallengeListProvider.overrideWith(
              (ref) async => const <FocusChallengeSession>[],
            ),
            historyListProvider.overrideWith(
              (ref) async => const <ReminderRecord>[],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: ProgressScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Progress'), findsOneWidget);
      expect(find.byKey(const Key('weekly-usage-card')), findsOneWidget);
      expect(find.byKey(const Key('small-wins-section')), findsOneWidget);
      expect(find.byKey(const Key('penalty-history-card')), findsOneWidget);
      expect(find.text('Start Focus Challenge'), findsOneWidget);
      expect(find.text('Reminder history'), findsOneWidget);
      expect(find.text('Small steps. Real progress.'), findsOneWidget);
      expect(find.text('Every mindful pause counts.'), findsOneWidget);
      expect(find.byKey(const Key('punishment-demo-card')), findsNothing);
    },
  );

  testWidgets('navigasi ke FocusChallengeScreen dan PenaltyHistoryScreen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          weeklyUsageProvider.overrideWith((ref) async => sampleWeekly),
          punishmentSummaryProvider.overrideWith((ref) async => sampleSummary),
          violationListProvider.overrideWith((ref) async => sampleViolations),
          focusChallengeListProvider.overrideWith(
            (ref) async => const <FocusChallengeSession>[],
          ),
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ProgressScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('progress-start-focus-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('focus-challenge-screen')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('penalty-history-view-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('penalty-history-screen')), findsOneWidget);
  });

  testWidgets(
    'Demo Mode menampilkan panel simulasi dan menambah penalty live',
    (tester) async {
      final demoRepo = _InMemoryViolationRepository();
      await tester.binding.setSurfaceSize(const Size(390, 1900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            violationRepositoryProvider.overrideWithValue(demoRepo),
            focusChallengeStoreProvider.overrideWith((ref) async => demoStore),
            weeklyUsageProvider.overrideWith((ref) async => sampleWeekly),
            historyListProvider.overrideWith(
              (ref) async => const <ReminderRecord>[],
            ),
            punishmentNowProvider.overrideWithValue(
              () => DateTime(2026, 11, 2, 16, 0),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: ProgressScreen(demoModeOverride: true)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('punishment-demo-card')), findsOneWidget);
      expect(find.text('No penalty points yet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('demo-simulate-violation')));
      await tester.pumpAndSettle();

      expect(find.text('+10 pts'), findsOneWidget);
    },
  );
}
