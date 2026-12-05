import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/reminder_dialog_trigger.dart';

void main() {
  final now = DateTime(2026, 12, 5, 10);

  ReminderRecord record({
    required String packageName,
    DateTime? at,
    ReminderOutcome outcome = ReminderOutcome.shown,
  }) {
    final date = at ?? now;
    return ReminderRecord(
      id: ReminderRecord.idFor(packageName: packageName, date: date),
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

  test('daftar kosong → null', () {
    expect(pendingOutcomeRecord(records: const [], now: now), isNull);
  });
}
