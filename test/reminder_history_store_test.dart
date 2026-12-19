import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/reminder/services/reminder_outcome_recorder.dart';

void main() {
  late Directory tempDir;
  late ReminderHistoryStore store;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('reminder_history_test');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(ReminderRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(ReminderOutcomeAdapter());
    }
    store = await ReminderHistoryStore.open();
  });

  setUp(() => store.clear());

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  ReminderRecord record({
    required String id,
    required int usageMinutes,
    DateTime? notifiedAt,
  }) {
    return ReminderRecord(
      id: id,
      packageName: 'com.instagram.android',
      notifiedAt: notifiedAt ?? DateTime(2026, 11, 22, 14, 32),
      usageMinutes: usageMinutes,
      limitMinutes: 30,
    );
  }

  test('idFor deterministik per package + tanggal', () {
    expect(
      ReminderRecord.idFor(
        packageName: 'com.instagram.android',
        date: DateTime(2026, 11, 22, 23, 59),
      ),
      'com.instagram.android:2026-11-22',
    );
  });

  test('save id sama = overwrite, bukan duplikat', () async {
    const id = 'com.instagram.android:2026-11-22';
    await store.save(record(id: id, usageMinutes: 31));
    await store.save(record(id: id, usageMinutes: 32));

    final list = store.listDesc();
    expect(list, hasLength(1));
    expect(list.single.usageMinutes, 32);
  });

  test('listDesc terurut terbaru dulu', () async {
    await store.save(
      record(
        id: 'a:2026-11-20',
        usageMinutes: 35,
        notifiedAt: DateTime(2026, 11, 20, 20, 15),
      ),
    );
    await store.save(
      record(
        id: 'a:2026-11-22',
        usageMinutes: 32,
        notifiedAt: DateTime(2026, 11, 22, 14, 32),
      ),
    );

    final list = store.listDesc();
    expect(list.map((e) => e.id), ['a:2026-11-22', 'a:2026-11-20']);
  });

  test('getById null bila belum ada, terisi setelah save', () async {
    const id = 'com.instagram.android:2026-11-22';
    expect(store.getById(id), isNull);

    await store.save(record(id: id, usageMinutes: 31));
    expect(store.getById(id)?.usageMinutes, 31);
  });

  test('clear mengosongkan riwayat', () async {
    await store.save(record(id: 'a:2026-11-22', usageMinutes: 31));
    await store.clear();

    expect(store.listDesc(), isEmpty);
  });

  test('outcome default adalah shown', () async {
    await store.save(record(id: 'a:2026-11-22', usageMinutes: 31));

    expect(store.listDesc().single.outcome, ReminderOutcome.shown);
  });

  test('idFor mem-pad bulan dan tanggal satu digit', () {
    expect(
      ReminderRecord.idFor(
        packageName: 'com.tiktok',
        date: DateTime(2026, 1, 5, 8),
      ),
      'com.tiktok:2026-01-05',
    );
  });

  test('idForLevel: level 1 memakai id dasar, level 2 ber-suffix', () {
    final date = DateTime(2026, 11, 22, 23, 59);
    const pkg = 'com.instagram.android';
    final base = ReminderRecord.idFor(packageName: pkg, date: date);

    expect(
      ReminderRecord.idForLevel(packageName: pkg, date: date, level: 1),
      base,
    );
    expect(
      ReminderRecord.idForLevel(packageName: pkg, date: date, level: 2),
      '$base:2',
    );
  });

  test('levelFromId membaca level dan menolak id asing', () {
    final date = DateTime(2026, 11, 22);
    const pkg = 'com.instagram.android';
    final base = ReminderRecord.idFor(packageName: pkg, date: date);

    expect(
      ReminderRecord.levelFromId(id: base, packageName: pkg, date: date),
      1,
    );
    expect(
      ReminderRecord.levelFromId(id: '$base:3', packageName: pkg, date: date),
      3,
    );
    expect(
      ReminderRecord.levelFromId(
        id: 'com.zhiliaoapp.musically:2026-11-22',
        packageName: pkg,
        date: date,
      ),
      0,
    );
  });

  test('latestLevelForDate mengembalikan level tertinggi hari itu', () async {
    final date = DateTime(2026, 11, 22, 14, 32);
    const pkg = 'com.instagram.android';
    await store.save(
      record(
        id: ReminderRecord.idFor(packageName: pkg, date: date),
        usageMinutes: 31,
      ),
    );
    await store.save(
      record(
        id: ReminderRecord.idForLevel(packageName: pkg, date: date, level: 2),
        usageMinutes: 61,
      ),
    );
    await store.save(
      record(
        id: ReminderRecord.idForLevel(packageName: pkg, date: date, level: 4),
        usageMinutes: 121,
      ),
    );

    expect(store.latestLevelForDate(packageName: pkg, date: date), 4);
    expect(
      store.latestLevelForDate(packageName: pkg, date: DateTime(2026, 11, 21)),
      0,
    );
  });

  test('updateOutcome mengubah outcome tanpa mengubah data lain', () async {
    const id = 'com.instagram.android:2026-11-22';
    await store.save(record(id: id, usageMinutes: 31));

    final updated = await store.updateOutcome(id, ReminderOutcome.takenBreak);

    expect(updated, isTrue);
    final saved = store.getById(id)!;
    expect(saved.outcome, ReminderOutcome.takenBreak);
    expect(saved.usageMinutes, 31);
    expect(saved.limitMinutes, 30);
    expect(saved.notifiedAt, DateTime(2026, 11, 22, 14, 32));
  });

  test('updateOutcome untuk id tak dikenal tidak membuat record', () async {
    final updated = await store.updateOutcome(
      'com.instagram.android:2026-11-23',
      ReminderOutcome.continued,
    );

    expect(updated, isFalse);
    expect(store.listDesc(), isEmpty);
  });

  test('updateOutcomeForDate memakai id tanggal terkait', () async {
    final date = DateTime(2026, 11, 22, 14, 32);
    final id = ReminderRecord.idFor(
      packageName: 'com.instagram.android',
      date: date,
    );
    await store.save(record(id: id, usageMinutes: 31));

    final updated = await store.updateOutcomeForDate(
      packageName: 'com.instagram.android',
      date: date,
      outcome: ReminderOutcome.continued,
    );

    expect(updated, isTrue);
    expect(store.getById(id)?.outcome, ReminderOutcome.continued);
  });

  test('recorder mencatat outcome untuk record hari ini', () async {
    final now = DateTime(2026, 11, 22, 15);
    final id = ReminderRecord.idFor(
      packageName: 'com.instagram.android',
      date: now,
    );
    await store.save(record(id: id, usageMinutes: 31));

    const recorder = ReminderOutcomeRecorder();
    final recorded = await recorder.record(
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.takenBreak,
      now: now,
    );

    expect(recorded, isTrue);
    expect(store.getById(id)?.outcome, ReminderOutcome.takenBreak);
  });

  test(
    'recorder dengan recordId hanya mengubah record milestone itu',
    () async {
      final now = DateTime(2026, 11, 22, 15);
      const pkg = 'com.instagram.android';
      final base = ReminderRecord.idFor(packageName: pkg, date: now);
      final level2 = ReminderRecord.idForLevel(
        packageName: pkg,
        date: now,
        level: 2,
      );
      await store.save(record(id: base, usageMinutes: 31, notifiedAt: now));
      await store.save(record(id: level2, usageMinutes: 61, notifiedAt: now));

      const recorder = ReminderOutcomeRecorder();
      final recorded = await recorder.record(
        recordId: level2,
        packageName: pkg,
        outcome: ReminderOutcome.continued,
        now: now,
      );

      expect(recorded, isTrue);
      expect(store.getById(level2)?.outcome, ReminderOutcome.continued);
      expect(store.getById(base)?.outcome, ReminderOutcome.shown);
    },
  );
}
