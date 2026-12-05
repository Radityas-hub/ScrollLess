import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/limit_reached_dialog.dart';

void main() {
  Future<void> openDialog(
    WidgetTester tester, {
    bool isPreview = false,
    VoidCallback? onTakeBreak,
    VoidCallback? onContinue,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => LimitReachedDialog(
                      appName: 'Instagram',
                      usageMinutes: 32,
                      limitMinutes: 30,
                      isPreview: isPreview,
                      onTakeBreak: onTakeBreak,
                      onContinue: onContinue,
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan data dan kedua tombol', (tester) async {
    await openDialog(tester);

    expect(find.text('Whoa, thumb workout again? 👀'), findsOneWidget);
    expect(find.text('You\'ve reached your\nlimit!'), findsOneWidget);
    expect(
      find.text('You\'ve spent 32 minutes on Instagram today.'),
      findsOneWidget,
    );
    expect(find.text('Instagram — 32/30 min'), findsOneWidget);
    expect(find.text('Your thumb deserves a little break.'), findsOneWidget);
    expect(find.text('Take a Break'), findsOneWidget);
    expect(find.text('Continue Anyway'), findsOneWidget);
  });

  testWidgets('Take a Break memanggil callback lalu menutup dialog', (
    tester,
  ) async {
    var called = 0;
    await openDialog(tester, onTakeBreak: () => called++);

    await tester.tap(find.text('Take a Break'));
    await tester.pumpAndSettle();

    expect(called, 1);
    expect(find.text('Take a Break'), findsNothing);
  });

  testWidgets('Continue Anyway memanggil callback lalu menutup dialog', (
    tester,
  ) async {
    var called = 0;
    await openDialog(tester, onContinue: () => called++);

    await tester.tap(find.text('Continue Anyway'));
    await tester.pumpAndSettle();

    expect(called, 1);
    expect(find.text('Continue Anyway'), findsNothing);
  });

  testWidgets('mode preview hanya menutup tanpa callback', (tester) async {
    var takeBreak = 0;
    var continueCount = 0;
    await openDialog(
      tester,
      isPreview: true,
      onTakeBreak: () => takeBreak++,
      onContinue: () => continueCount++,
    );

    await tester.tap(find.text('Take a Break'));
    await tester.pumpAndSettle();

    expect(takeBreak, 0);
    expect(continueCount, 0);
    expect(find.text('Take a Break'), findsNothing);
  });
}
