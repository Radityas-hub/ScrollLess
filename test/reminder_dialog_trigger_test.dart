import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/reminder_dialog_trigger.dart';

void main() {
  final now = DateTime(2026, 12, 5, 10);

  ReminderRecord record({
    required String packageName,
    DateTime? at,
    ReminderOutcome outcome = ReminderOutcome.shown,
    int level = 1,
  }) {
    final date = at ?? now;
    return ReminderRecord(
      id: ReminderRecord.idForLevel(
        packageName: packageName,
        date: date,
        level: level,
      ),
      packageName: packageName,
      notifiedAt: date,
      usageMinutes: 32,
      limitMinutes: 30,
      outcome: outcome,
    );
  }

  test('record hari ini dengan outcome shown → dipilih', () {
    final reminder = record(packageName: 'com.instagram.android');

    expect(pendingOutcomeRecord(records: [reminder], now: now), same(reminder));
  });

  test('record yang sudah dipilih → null', () {
    final reminder = record(
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.takenBreak,
    );

    expect(pendingOutcomeRecord(records: [reminder], now: now), isNull);
  });

  test('record kemarin → null', () {
    final reminder = record(
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 4, 22),
    );

    expect(pendingOutcomeRecord(records: [reminder], now: now), isNull);
  });

  test('outcome demoSimulated tidak memicu dialog', () {
    final reminder = record(
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.demoSimulated,
    );

    expect(pendingOutcomeRecord(records: [reminder], now: now), isNull);
  });

  test('memilih record pertama yang belum dipilih', () {
    final done = record(
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.continued,
    );
    final pending = record(packageName: 'com.zhiliaoapp.musically');

    expect(
      pendingOutcomeRecord(records: [done, pending], now: now),
      same(pending),
    );
  });

  test('record level 2 hari ini dengan outcome shown → dipilih', () {
    final reminder = record(packageName: 'com.instagram.android', level: 2);

    expect(pendingOutcomeRecord(records: [reminder], now: now), same(reminder));
  });

  test('record milestone lama yang digantikan record lebih baru tidak memicu dialog', () {
    final older = record(
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 5, 9),
    );
    final newer = record(
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 5, 10),
      level: 2,
      outcome: ReminderOutcome.takenBreak,
    );

    expect(pendingOutcomeRecord(records: [newer, older], now: now), isNull);
  });

  test('record level 2 yang lebih baru dipilih daripada level 1', () {
    final older = record(
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 5, 9),
    );
    final newer = record(
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 5, 10),
      level: 2,
    );

    expect(
      pendingOutcomeRecord(records: [newer, older], now: now),
      same(newer),
    );
  });

  test('daftar kosong → null', () {
    expect(pendingOutcomeRecord(records: const [], now: now), isNull);
  });
}
