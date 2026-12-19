import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/screens/progress_screen.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';

void main() {
  testWidgets('prototipe Progress: placeholder + kartu history', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ProgressScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your Progress'), findsOneWidget);
    expect(
      find.byKey(const Key('progress-placeholder-weekly')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('progress-placeholder-wins')), findsOneWidget);
    expect(find.text('Small steps. Real progress.'), findsOneWidget);
    expect(find.text('Every mindful pause counts.'), findsOneWidget);
    expect(find.text('Reminder history'), findsOneWidget);
    expect(find.text('No reminders yet'), findsOneWidget);
  });
}
