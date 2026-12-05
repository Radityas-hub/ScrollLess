import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/screens/set_daily_limit_screen.dart';

void main() {
  testWidgets('menampilkan header dan kartu gentle nudge', (tester) async {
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
    expect(
      find.textContaining('Pengaturan limit untuk Instagram'),
      findsOneWidget,
    );
    expect(find.text('A gentle nudge'), findsOneWidget);
    expect(find.text('ScrollLess · At 30 min of Instagram'), findsOneWidget);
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

    await tester.tap(find.text('Preview'));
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

    await tester.tap(find.text('Test Notif'));
    await tester.pumpAndSettle();

    expect(called, 1);
    expect(find.text('Take a Break'), findsNothing);
  });
}
