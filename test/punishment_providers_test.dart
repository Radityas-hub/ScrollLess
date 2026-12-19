import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/features/punishment/providers/focus_challenge_controller.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';

class _StubUsageRepo implements UsageRepository {
  _StubUsageRepo(this.minutes);

  final int minutes;

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async {
    if (minutes <= 0) return const <UsageSnapshot>[];
    return [
      UsageSnapshot(
        packageName: 'com.instagram.android',
        foregroundDuration: Duration(minutes: minutes),
        capturedAt: end,
      ),
    ];
  }

  @override
  Future<bool> hasUsagePermission() async => true;

  @override
  Future<void> requestUsagePermission() async {}
}

class _StubRuleRepo implements LimitRuleRepository {
  @override
  Future<void> delete(String packageName) async {}

  @override
  Future<List<LimitRule>> getAll() async => const [
    LimitRule(
      packageName: 'com.instagram.android',
      appName: 'Instagram',
      dailyLimitMinutes: 30,
    ),
  ];

  @override
  Future<void> save(LimitRule rule) async {}
}

void main() {
  late Directory tempDir;
  final fixedNow = DateTime(2026, 11, 2, 14, 41);

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('punishment_providers');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ViolationAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(FocusChallengeSessionAdapter());
    }
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    await const HiveViolationRepository().clear();
    final store = await FocusChallengeStore.open();
    await store.clear();
  });

  test('punishmentSummaryProvider menggabungkan violation, reminder, focus, dan usage', () async {
    const violationRepo = HiveViolationRepository();
    await violationRepo.save(
      Violation(
        id: 'penalty:ig:2026-10-30',
        packageName: 'com.instagram.android',
        occurredAt: DateTime(2026, 10, 30, 19, 0),
        overLimitMinutes: 8,
        penaltyPoints: 10,
      ),
    );
    final focusStore = await FocusChallengeStore.open();
    await focusStore.save(
      FocusChallengeSession(
        id: 'fc-1',
        durationSeconds: 300,
        completedAt: DateTime(2026, 11, 2, 11, 0),
        activityLabel: 'Breathe & reset',
      ),
    );

    final container = ProviderContainer(
      overrides: [
        punishmentNowProvider.overrideWithValue(() => fixedNow),
        usageRepositoryProvider.overrideWithValue(_StubUsageRepo(20)),
        limitRuleRepositoryProvider.overrideWithValue(_StubRuleRepo()),
        historyListProvider.overrideWith(
          (ref) async => [
            ReminderRecord(
              id: 'ig:2026-11-02',
              packageName: 'com.instagram.android',
              notifiedAt: DateTime(2026, 11, 2, 12, 0),
              usageMinutes: 32,
              limitMinutes: 30,
              outcome: ReminderOutcome.takenBreak,
            ),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);

    final summary = await container.read(punishmentSummaryProvider.future);
    expect(summary.totalPenaltyPoints, 10);
    expect(summary.totalViolations, 1);
    expect(summary.successfulBreaksAllTime, 1);
    expect(summary.successfulBreaksToday, 1);
    expect(summary.focusChallengesCompleted, 1);
    expect(summary.currentStreakDays, 3);
    expect(summary.isTodayClean, isTrue);
  });

  test('FocusChallengeController menjalankan start, pause, resume, tick, dan menyimpan sesi selesai', () async {
    final container = ProviderContainer(
      overrides: [
        punishmentNowProvider.overrideWithValue(() => fixedNow),
        usageRepositoryProvider.overrideWithValue(_StubUsageRepo(0)),
        limitRuleRepositoryProvider.overrideWithValue(_StubRuleRepo()),
        historyListProvider.overrideWith(
          (ref) async => const <ReminderRecord>[],
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(
      focusChallengeControllerProvider.notifier,
    );

    expect(
      container.read(focusChallengeControllerProvider).formattedRemaining,
      '5:00',
    );

    controller.selectDuration(3);
    controller.selectActivity('Stretch & hydrate');
    expect(
      container.read(focusChallengeControllerProvider).formattedRemaining,
      '0:03',
    );

    controller.start();
    expect(
      container.read(focusChallengeControllerProvider).status,
      FocusChallengeStatus.running,
    );

    await controller.tick();
    expect(
      container.read(focusChallengeControllerProvider).remainingSeconds,
      2,
    );

    controller.pause();
    expect(
      container.read(focusChallengeControllerProvider).status,
      FocusChallengeStatus.paused,
    );
    await controller.tick();
    expect(
      container.read(focusChallengeControllerProvider).remainingSeconds,
      2,
    );

    controller.resume();
    await controller.tick();
    await controller.tick();

    final completed = container.read(focusChallengeControllerProvider);
    expect(completed.status, FocusChallengeStatus.completed);
    expect(completed.remainingSeconds, 0);
    expect(completed.progress, 1.0);
    expect(completed.saveError, isNull);
    expect(completed.lastCompletedSession?.activityLabel, 'Stretch & hydrate');

    final sessions = await container.read(focusChallengeListProvider.future);
    expect(sessions, hasLength(1));
    expect(sessions.single.durationSeconds, 3);

    final summary = await container.read(punishmentSummaryProvider.future);
    expect(summary.focusChallengesCompleted, 1);
    expect(summary.focusChallengesToday, 1);

    controller.reset();
    final resetState = container.read(focusChallengeControllerProvider);
    expect(resetState.status, FocusChallengeStatus.idle);
    expect(resetState.remainingSeconds, 3);
  });
}
