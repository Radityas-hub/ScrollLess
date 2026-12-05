import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/screens/reminder_history_calendar_screen.dart';

ReminderRecord _record({
  required String id,
  required String packageName,
  required DateTime at,
  required int usage,
  required int limit,
  required ReminderOutcome outcome,
}) {
  return ReminderRecord(
    id: id,
    packageName: packageName,
    notifiedAt: at,
    usageMinutes: usage,
    limitMinutes: limit,
    outcome: outcome,
  );
}

List<ReminderRecord> _records() {
  return [
    _record(
      id: 'dec5',
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 5, 20, 15),
      usage: 28,
      limit: 30,
      outcome: ReminderOutcome.takenBreak,
    ),
    _record(
      id: 'dec4',
      packageName: 'com.zhiliaoapp.musically',
      at: DateTime(2026, 12, 4, 18, 40),
      usage: 32,
      limit: 30,
      outcome: ReminderOutcome.continued,
    ),
    _record(
      id: 'dec3',
      packageName: 'com.instagram.android',
      at: DateTime(2026, 12, 3, 21, 10),
      usage: 31,
      limit: 30,
      outcome: ReminderOutcome.shown,
    ),
    _record(
      id: 'dec2',
      packageName: 'com.zhiliaoapp.musically',
      at: DateTime(2026, 12, 2, 12, 5),
      usage: 30,
      limit: 30,
      outcome: ReminderOutcome.demoSimulated,
    ),
    _record(
      id: 'nov30',
      packageName: 'com.instagram.android',
      at: DateTime(2026, 11, 30, 9, 30),
      usage: 26,
      limit: 30,
      outcome: ReminderOutcome.takenBreak,
    ),
  ];
}

void main() {
  Future<void> pumpCalendar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyListProvider.overrideWith((ref) async => _records()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: ReminderHistoryCalendarScreen(now: DateTime(2026, 12, 5)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan bulan, hari ini, dan record hari terpilih', (
    tester,
  ) async {
    await pumpCalendar(tester);

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.textContaining('5 December'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('Taken Break'), findsNWidgets(2));
    expect(find.text('28/30'), findsOneWidget);
  });

  testWidgets(
    'tap tanggal menampilkan record hari itu, hari kosong punya empty state',
    (tester) async {
      await pumpCalendar(tester);

      await tester.tap(find.byKey(const ValueKey('calendar-day-2026-12-04')));
      await tester.pumpAndSettle();

      expect(find.textContaining('4 December'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);
      expect(find.text('Continued Anyway'), findsOneWidget);
      expect(find.text('32/30'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('calendar-day-2026-12-06')));
      await tester.pumpAndSettle();

      expect(find.text('No reminders on this day'), findsOneWidget);
    },
  );

  testWidgets('pindah ke bulan sebelumnya memilih hari yang punya record', (
    tester,
  ) async {
    await pumpCalendar(tester);

    await tester.tap(find.byKey(const Key('calendar-prev')));
    await tester.pumpAndSettle();

    expect(find.text('November 2026'), findsOneWidget);
    expect(find.textContaining('30 November'), findsOneWidget);
    expect(find.text('26/30'), findsOneWidget);
  });

  testWidgets('tombol bulan berikutnya mati saat sudah di bulan berjalan', (
    tester,
  ) async {
    await pumpCalendar(tester);

    final next = tester.widget<IconButton>(
      find.byKey(const Key('calendar-next')),
    );
    expect(next.onPressed, isNull);
  });
}
