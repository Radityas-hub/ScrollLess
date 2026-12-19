import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';
import 'package:scrollless/features/punishment/services/punishment_reminder_bridge.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/reminder/services/reminder_outcome_recorder.dart';

void main() {
  late Directory tempDir;
  late ReminderHistoryStore historyStore;
  const violationRepo = HiveViolationRepository();
  final now = DateTime(2026, 11, 2, 15, 0);

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('punishment_bridge');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ViolationAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(ReminderRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(ReminderOutcomeAdapter());
    }
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    historyStore = await ReminderHistoryStore.open();
    await historyStore.clear();
    await violationRepo.clear();
  });

  test('memilih Continue Anyway mencatat outcome dan menambahkan +10 penalty secara idempotent', () async {
    final id = ReminderRecord.idFor(
      packageName: 'com.instagram.android',
      date: now,
    );
    await historyStore.save(
      ReminderRecord(
        id: id,
        packageName: 'com.instagram.android',
        notifiedAt: now,
        usageMinutes: 36,
        limitMinutes: 30,
      ),
    );

    final recorder = ReminderOutcomeRecorder(
      onRecorded: (record) =>
          handleRecordedReminderOutcome(record, clock: () => now),
    );

    final first = await recorder.record(
      recordId: id,
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.continued,
      now: now,
    );
    final second = await recorder.record(
      recordId: id,
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.continued,
      now: now,
    );

    expect(first, isTrue);
    expect(second, isTrue);
    expect(historyStore.getById(id)?.outcome, ReminderOutcome.continued);

    final violations = await violationRepo.getAll();
    expect(violations, hasLength(1));
    expect(violations.single.id, PenaltyService.violationIdForRecord(id));
    expect(violations.single.penaltyPoints, 10);
    expect(violations.single.overLimitMinutes, 6);
  });

  test(
    'memilih Take a Break memperbarui outcome tanpa membuat Violation',
    () async {
      final id = ReminderRecord.idFor(
        packageName: 'com.zhiliaoapp.musically',
        date: now,
      );
      await historyStore.save(
        ReminderRecord(
          id: id,
          packageName: 'com.zhiliaoapp.musically',
          notifiedAt: now,
          usageMinutes: 31,
          limitMinutes: 30,
        ),
      );

      final recorder = ReminderOutcomeRecorder(
        onRecorded: (record) =>
            handleRecordedReminderOutcome(record, clock: () => now),
      );

      final updated = await recorder.record(
        recordId: id,
        packageName: 'com.zhiliaoapp.musically',
        outcome: ReminderOutcome.takenBreak,
        now: now,
      );

      expect(updated, isTrue);
      expect(historyStore.getById(id)?.outcome, ReminderOutcome.takenBreak);
      expect(await violationRepo.getAll(), isEmpty);
    },
  );
}
