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

class _ThrowingUsageRepository implements UsageRepository {
  @override
  Future<bool> hasUsagePermission() async => true;

  @override
  Future<void> requestUsagePermission() async {}

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async => throw StateError('usage_stats tidak tersedia');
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

    test('dua aplikasi melewati limit → dua pending', () {
      const tiktokRule = LimitRule(
        packageName: 'com.zhiliaoapp.musically',
        appName: 'TikTok',
        dailyLimitMinutes: 20,
      );
      final tiktokUsage = UsageSnapshot(
        packageName: 'com.zhiliaoapp.musically',
        foregroundDuration: const Duration(minutes: 25),
        capturedAt: now,
      );

      final pending = findOverLimits(
        rules: const [rule, tiktokRule],
        usage: [snapshot(32), tiktokUsage],
      );

      expect(pending.map((e) => e.appName), ['Instagram', 'TikTok']);
    });
  });

  group('runBackgroundLimitCheck', () {
    late Directory tempDir;
    late ReminderHistoryStore history;
    late List<String> notifiedApps;
    late List<int> notifiedIds;
    int? lastUsage;
    int? lastLimit;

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
      await (await Hive.openBox(reminderMetaBoxName)).clear();
      notifiedApps = [];
      notifiedIds = [];
      lastUsage = null;
      lastLimit = null;
    });

    tearDownAll(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    Future<void> fakeNotify({
      required int id,
      required String appName,
      required int usageMinutes,
      required int limitMinutes,
    }) async {
      notifiedApps.add(appName);
      notifiedIds.add(id);
      lastUsage = usageMinutes;
      lastLimit = limitMinutes;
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

    test('notify menerima usage aktual dan limit', () async {
      await runWith(rules: const [rule], usage: [snapshot(34)]);

      expect(lastUsage, 34);
      expect(lastLimit, 30);
    });

    test('run ulang hari sama → tidak notify lagi', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);
      await runWith(rules: const [rule], usage: [snapshot(45)]);

      expect(notifiedApps, ['Instagram']);
      expect(history.listDesc(), hasLength(1));
    });

    test('mencapai 2x limit → notif lagi dan record level 2', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);
      await runWith(rules: const [rule], usage: [snapshot(60)]);

      expect(notifiedApps, ['Instagram', 'Instagram']);
      expect(notifiedIds.toSet(), hasLength(2));
      expect(history.listDesc(), hasLength(2));
      expect(
        history.getById(
          ReminderRecord.idFor(packageName: packageName, date: now),
        ),
        isNotNull,
      );
      expect(
        history.getById(
          ReminderRecord.idForLevel(
            packageName: packageName,
            date: now,
            level: 2,
          ),
        ),
        isNotNull,
      );
    });

    test('belum mencapai 2x limit → tidak notif lagi', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);
      await runWith(rules: const [rule], usage: [snapshot(59)]);

      expect(notifiedApps, ['Instagram']);
      expect(history.listDesc(), hasLength(1));
    });

    test('interval mengikuti limit aplikasi: limit 20 → 20, 40, 60', () async {
      const rule20 = LimitRule(
        packageName: packageName,
        appName: 'Instagram',
        dailyLimitMinutes: 20,
      );

      await runWith(rules: const [rule20], usage: [snapshot(25)]);
      await runWith(rules: const [rule20], usage: [snapshot(45)]);
      await runWith(rules: const [rule20], usage: [snapshot(65)]);

      expect(notifiedApps, hasLength(3));
      expect(notifiedIds.toSet(), hasLength(3));
      expect(history.listDesc(), hasLength(3));
      for (final level in [1, 2, 3]) {
        expect(
          history.getById(
            ReminderRecord.idForLevel(
              packageName: packageName,
              date: now,
              level: level,
            ),
          ),
          isNotNull,
        );
      }
    });

    test('usage melompati satu level → satu notif di level terbaru', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);
      await runWith(rules: const [rule], usage: [snapshot(95)]);

      expect(notifiedApps, ['Instagram', 'Instagram']);
      expect(
        history.getById(
          ReminderRecord.idForLevel(
            packageName: packageName,
            date: now,
            level: 3,
          ),
        ),
        isNotNull,
      );
      expect(
        history.getById(
          ReminderRecord.idForLevel(
            packageName: packageName,
            date: now,
            level: 2,
          ),
        ),
        isNull,
      );
    });

    test('under-limit → no-op', () async {
      await runWith(rules: const [rule], usage: [snapshot(10)]);

      expect(notifiedApps, isEmpty);
      expect(history.listDesc(), isEmpty);
    });

    test('sukses → lastCheckedIso ditulis', () async {
      await runWith(rules: const [rule], usage: [snapshot(32)]);

      final meta = await Hive.openBox(reminderMetaBoxName);
      expect(meta.get(lastCheckedKey), now.toIso8601String());
    });

    test(
      'rules kosong → berhenti awal, tanpa record dan tanpa lastChecked',
      () async {
        await runWith(rules: const [], usage: [snapshot(32)]);

        final meta = await Hive.openBox(reminderMetaBoxName);
        expect(notifiedApps, isEmpty);
        expect(history.listDesc(), isEmpty);
        expect(meta.get(lastCheckedKey), isNull);
      },
    );

    test('gagal baca usage → skip diam-diam', () async {
      await runBackgroundLimitCheck(
        usageRepository: _ThrowingUsageRepository(),
        limitRuleRepository: _FakeLimitRuleRepository(const [rule]),
        history: history,
        now: now,
        notify: fakeNotify,
      );

      final meta = await Hive.openBox(reminderMetaBoxName);
      expect(notifiedApps, isEmpty);
      expect(history.listDesc(), isEmpty);
      expect(meta.get(lastCheckedKey), isNull);
    });

    test(
      'notifikasi gagal → record tetap tersimpan, run ulang tidak mencoba lagi',
      () async {
        Future<void> throwingNotify({
          required int id,
          required String appName,
          required int usageMinutes,
          required int limitMinutes,
        }) async {
          throw StateError('notifikasi diblokir');
        }

        await runBackgroundLimitCheck(
          usageRepository: _FakeUsageRepository([snapshot(32)]),
          limitRuleRepository: _FakeLimitRuleRepository(const [rule]),
          history: history,
          now: now,
          notify: throwingNotify,
        );
        expect(history.listDesc(), hasLength(1));

        await runWith(rules: const [rule], usage: [snapshot(40)]);
        expect(notifiedApps, isEmpty);
        expect(history.listDesc(), hasLength(1));
      },
    );

    test(
      'izin notifikasi mati → tanpa record, lastChecked tetap ditulis',
      () async {
        await runBackgroundLimitCheck(
          usageRepository: _FakeUsageRepository([snapshot(32)]),
          limitRuleRepository: _FakeLimitRuleRepository(const [rule]),
          history: history,
          now: now,
          notify: fakeNotify,
          notificationsEnabled: false,
        );

        final meta = await Hive.openBox(reminderMetaBoxName);
        expect(notifiedApps, isEmpty);
        expect(history.listDesc(), isEmpty);
        expect(meta.get(lastCheckedKey), now.toIso8601String());
      },
    );

    test('izin dinyalakan lagi → cek berikutnya mengirim', () async {
      await runBackgroundLimitCheck(
        usageRepository: _FakeUsageRepository([snapshot(32)]),
        limitRuleRepository: _FakeLimitRuleRepository(const [rule]),
        history: history,
        now: now,
        notify: fakeNotify,
        notificationsEnabled: false,
      );

      await runWith(rules: const [rule], usage: [snapshot(35)]);

      expect(notifiedApps, ['Instagram']);
      expect(history.listDesc(), hasLength(1));
    });

    test('outcome demoSimulated tersimpan apa adanya', () async {
      await runBackgroundLimitCheck(
        usageRepository: _FakeUsageRepository([snapshot(32)]),
        limitRuleRepository: _FakeLimitRuleRepository(const [rule]),
        history: history,
        now: now,
        notify: fakeNotify,
        outcome: ReminderOutcome.demoSimulated,
      );

      expect(history.listDesc().single.outcome, ReminderOutcome.demoSimulated);
    });
  });
}
