import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

class _FakeUsageRepository implements UsageRepository {
  _FakeUsageRepository(this.snapshots);

  final List<UsageSnapshot> snapshots;

  @override
  Future<bool> hasUsagePermission() async => true;

  @override
  Future<void> requestUsagePermission() async {}

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async => snapshots;
}

class _FakeLimitRuleRepository implements LimitRuleRepository {
  _FakeLimitRuleRepository(this.rules);

  final List<LimitRule> rules;

  @override
  Future<List<LimitRule>> getAll() async => rules;

  @override
  Future<void> save(LimitRule rule) async {}

  @override
  Future<void> delete(String packageName) async {}
}

void main() {
  final now = DateTime(2026, 11, 22, 14, 32);

  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('reminder_providers');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(ReminderRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(ReminderOutcomeAdapter());
    }
  });

  tearDownAll(() => Hive.close());

  test('permission default false di test env (plugin tak tersedia)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await expectLater(
      container.read(notificationPermissionProvider.future),
      completion(isFalse),
    );
    await container.read(notificationPermissionProvider.notifier).request();
    expect(container.read(notificationPermissionProvider).hasError, isFalse);
  });

  test('historyList membaca store desc (via override)', () async {
    final store = await ReminderHistoryStore.open();
    await store.clear();
    await store.save(
      ReminderRecord(
        id: 'a:2026-11-20',
        packageName: 'a',
        notifiedAt: DateTime(2026, 11, 20, 20, 15),
        usageMinutes: 35,
        limitMinutes: 30,
      ),
    );
    await store.save(
      ReminderRecord(
        id: 'a:2026-11-22',
        packageName: 'a',
        notifiedAt: DateTime(2026, 11, 22, 14, 32),
        usageMinutes: 32,
        limitMinutes: 30,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        reminderHistoryStoreProvider.overrideWith((ref) async => store),
      ],
    );
    addTearDown(container.dispose);

    final list = await container.read(historyListProvider.future);
    expect(list.map((e) => e.id), ['a:2026-11-22', 'a:2026-11-20']);
  });

  test('lastChecked null sebelum ada check', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(await container.read(lastCheckedProvider.future), isNull);
  });

  test('runBackgroundLimitCheck mencatat lastChecked', () async {
    const rule = LimitRule(
      packageName: 'com.instagram.android',
      appName: 'Instagram',
      dailyLimitMinutes: 30,
    );
    final history = await ReminderHistoryStore.open();
    await history.clear();

    await runBackgroundLimitCheck(
      usageRepository: _FakeUsageRepository([
        UsageSnapshot(
          packageName: 'com.instagram.android',
          foregroundDuration: const Duration(minutes: 32),
          capturedAt: now,
        ),
      ]),
      limitRuleRepository: _FakeLimitRuleRepository(const [rule]),
      history: history,
      now: now,
      notify: ({
        required int id,
        required String appName,
        required int usageMinutes,
        required int limitMinutes,
      }) async {},
    );

    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(await container.read(lastCheckedProvider.future), now);
  });
}
