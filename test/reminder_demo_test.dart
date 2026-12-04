import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/demo_repositories.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

void main() {
  final now = DateTime(2026, 11, 22, 14, 32);

  test('DEMO_MODE mati secara default (tanpa --dart-define)', () {
    expect(AppConfig.demoMode, isFalse);
  });

  test('repo demo mengembalikan data kalengan 32/30', () async {
    final usage = await DemoUsageRepository().getUsage(
      start: now.subtract(const Duration(hours: 1)),
      end: now,
    );
    final rules = await DemoLimitRuleRepository().getAll();

    expect(usage.single.foregroundDuration.inMinutes, 32);
    expect(rules.single.dailyLimitMinutes, 30);
  });

  group('dispatch jalur demo', () {
    late Directory tempDir;
    late ReminderHistoryStore history;
    late List<String> notified;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('reminder_demo');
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
      notified = [];
    });

    tearDownAll(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('simulasi memicu notify + record bertanda demoSimulated', () async {
      await runBackgroundLimitCheck(
        usageRepository: DemoUsageRepository(),
        limitRuleRepository: DemoLimitRuleRepository(),
        history: history,
        now: now,
        outcome: ReminderOutcome.demoSimulated,
        notify:
            ({
              required int id,
              required String appName,
              required int usageMinutes,
              required int limitMinutes,
            }) async {
              notified.add(appName);
            },
      );

      expect(notified, ['Instagram']);
      final records = history.listDesc();
      expect(records, hasLength(1));
      expect(records.single.outcome, ReminderOutcome.demoSimulated);
      expect(records.single.usageMinutes, 32);
    });
  });
}
