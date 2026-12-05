import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/widgets/reminder_history_card.dart';

ReminderRecord _record({
  required String id,
  required String packageName,
  required int usage,
  required int limit,
  required ReminderOutcome outcome,
}) {
  return ReminderRecord(
    id: id,
    packageName: packageName,
    notifiedAt: DateTime.now(),
    usageMinutes: usage,
    limitMinutes: limit,
    outcome: outcome,
  );
}

Widget _wrap(List<ReminderRecord> records) {
  return ProviderScope(
    overrides: [historyListProvider.overrideWith((ref) async => records)],
    child: MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: ReminderHistoryCard(),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('menampilkan snapshot over-limit dan within-limit', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap([
        _record(
          id: 'ig',
          packageName: 'com.instagram.android',
          usage: 32,
          limit: 30,
          outcome: ReminderOutcome.continued,
        ),
        _record(
          id: 'tt',
          packageName: 'com.zhiliaoapp.musically',
          usage: 28,
          limit: 30,
          outcome: ReminderOutcome.takenBreak,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('TikTok'), findsOneWidget);
    expect(find.text('32/30'), findsOneWidget);
    expect(find.text('28/30'), findsOneWidget);
    expect(find.text('Continued Anyway'), findsOneWidget);
    expect(find.text('Taken Break'), findsOneWidget);
    expect(find.text('View calendar'), findsOneWidget);

    final over = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('history-bar-ig')),
    );
    final within = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('history-bar-tt')),
    );
    expect(over.color, AppColors.statusOver);
    expect(within.color, AppColors.statusWithin);
  });

  testWidgets('empty state saat tidak ada record', (tester) async {
    await tester.pumpWidget(_wrap(const []));
    await tester.pumpAndSettle();

    expect(find.text('No reminders yet'), findsOneWidget);
    expect(find.text('Reminder history'), findsOneWidget);
    expect(find.text('View calendar'), findsNothing);
  });

  testWidgets('membatasi 5 terbaru dan menampilkan total', (tester) async {
    final records = List.generate(
      7,
      (index) => _record(
        id: 'r$index',
        packageName: 'com.instagram.android',
        usage: 29,
        limit: 30,
        outcome: ReminderOutcome.takenBreak,
      ),
    );

    await tester.pumpWidget(_wrap(records));
    await tester.pumpAndSettle();

    expect(find.text('Showing latest 5 of 7'), findsOneWidget);
    expect(find.text('Taken Break'), findsNWidgets(5));
  });

  testWidgets('outcome shown memakai label Reminder sent', (tester) async {
    await tester.pumpWidget(
      _wrap([
        _record(
          id: 'shown',
          packageName: 'com.instagram.android',
          usage: 31,
          limit: 30,
          outcome: ReminderOutcome.shown,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reminder sent'), findsOneWidget);
  });
}
