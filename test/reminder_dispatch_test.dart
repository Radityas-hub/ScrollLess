import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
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
  const packageName = 'com.instagram.android';
  final now = DateTime(2026, 11, 22, 14, 32);

  const rule = LimitRule(
    packageName: packageName,
    appName: 'Instagram',
    dailyLimitMinutes: 30,
  );

  UsageSnapshot snapshot(int minutes) => UsageSnapshot(
    packageName: packageName,
    foregroundDuration: Duration(minutes: minutes),
    capturedAt: now,
  );

  group('findOverLimits', () {
    test('over-limit → 1 pending', () {
      final pending = findOverLimits(
        rules: const [rule],
        usage: [snapshot(32)],
      );
      expect(pending, hasLength(1));
      expect(pending.single.usageMinutes, 32);
      expect(pending.single.limitMinutes, 30);
    });

    test('under-limit dan tepat-limit → kosong', () {
      expect(
        findOverLimits(rules: const [rule], usage: [snapshot(28)]),
        isEmpty,
      );
      expect(
        findOverLimits(rules: const [rule], usage: [snapshot(30)]),
        isEmpty,
      );
    });

    test('rule disabled dan snapshot hilang → dilewati', () {
      const disabled = LimitRule(
        packageName: packageName,
        appName: 'Instagram',
        dailyLimitMinutes: 30,
        enabled: false,
      );
      expect(
        findOverLimits(rules: const [disabled], usage: [snapshot(99)]),
        isEmpty,
      );
      expect(findOverLimits(rules: const [rule], usage: const []), isEmpty);
    });
  });

  group('runBackgroundLimitCheck', () {
    late Directory tempDir;
    late ReminderHistoryStore history;
    late List<String> notifiedApps;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('reminder_dispatch');
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(2)) {
        Hive.registerAdapter(ReminderRecordAdapter());
      }
      if (!Hive.isAdapterRegistered(3)) {
        Hive.registerAdapter(ReminderOutcomeAdapter());
      }
      history = await ReminderHistoryStore.open();
    });

    setUp(() async {
      await history.clear();
      notifiedApps = [];
    });

    tearDownAll(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    Future<void> fakeNotify({
      required int id,
      required String appName,
      required int limitMinutes,
    }) async {
      notifiedApps.add(appName);
    }

    Future<void> runWith({
      required List<LimitRule> rules,
      required List<UsageSnapshot> usage,
    }) {
      return runBackgroundLimitCheck(
        usageRepository: _FakeUsageRepository(usage),
        limitRuleRepository: _FakeLimitRuleRepository(rules),
        history: history,
        now: now,
        notify: fakeNotify,
      );
    }

    test('over-limit → 1 notify + 1 record', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);

      expect(notifiedApps, ['Instagram']);
      expect(history.listDesc(), hasLength(1));
    });

    test('run ulang hari sama → tidak notify lagi', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);
      await runWith(rules: const [rule], usage: [snapshot(45)]);

      expect(notifiedApps, ['Instagram']);
      expect(history.listDesc(), hasLength(1));
    });

    test('under-limit → no-op', () async {
      await runWith(rules: const [rule], usage: [snapshot(10)]);

      expect(notifiedApps, isEmpty);
      expect(history.listDesc(), isEmpty);
    });
  });
}
