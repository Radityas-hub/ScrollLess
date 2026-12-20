import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/screens/set_daily_limit_screen.dart';

void main() {
  testWidgets(
    'menampilkan header Figma, kontrol limit, dan kartu gentle nudge',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const SetDailyLimitScreen(
            appName: 'Instagram',
            packageName: 'com.instagram.android',
          ),
        ),
      );

      expect(find.text('Set Daily Limit'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('Current limit · 30 min / day'), findsOneWidget);
      expect(find.text('Your daily limit'), findsOneWidget);
      expect(find.text('Resets at midnight'), findsOneWidget);
      expect(find.byKey(const Key('selected-limit-label')), findsOneWidget);
      expect(find.text('Custom time'), findsOneWidget);
      expect(find.text('A gentle nudge'), findsOneWidget);
      expect(find.text('ScrollLess · At 30 min of Instagram'), findsOneWidget);
    },
  );

  testWidgets('mengubah preset memperbarui preview nudge dan menyimpan limit', (
    tester,
  ) async {
    int? savedMinutes;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SetDailyLimitScreen(
          appName: 'Instagram',
          packageName: 'com.instagram.android',
          onSaveLimit: (minutes) async => savedMinutes = minutes,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('limit-preset-45')));
    await tester.pumpAndSettle();

    expect(find.text('ScrollLess · At 45 min of Instagram'), findsOneWidget);

    final saveButton = find.byKey(const Key('save-limit-button'));
    await tester.scrollUntilVisible(saveButton, 150);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(savedMinutes, 45);
  });

  testWidgets('Preview Popup membuka dialog mode preview dan bisa ditutup', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SetDailyLimitScreen(
          appName: 'Instagram',
          packageName: 'com.instagram.android',
        ),
      ),
    );

    final previewButton = find.text('Preview');
    await tester.scrollUntilVisible(previewButton, 150);
    await tester.tap(previewButton);
    await tester.pumpAndSettle();

    expect(find.text('Take a Break'), findsOneWidget);
    expect(find.text('Continue Anyway'), findsOneWidget);

    await tester.tap(find.text('Continue Anyway'));
    await tester.pumpAndSettle();

    expect(find.text('Take a Break'), findsNothing);
  });

  testWidgets('Test Notification memanggil hook tanpa membuka dialog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    var called = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SetDailyLimitScreen(
          appName: 'Instagram',
          packageName: 'com.instagram.android',
          onTestNotification: () async => called++,
        ),
      ),
    );

    final testNotifButton = find.text('Test Notif');
    await tester.scrollUntilVisible(testNotifButton, 150);
    await tester.tap(testNotifButton);
    await tester.pumpAndSettle();

    expect(called, 1);
    expect(find.text('Take a Break'), findsNothing);
  });
}
