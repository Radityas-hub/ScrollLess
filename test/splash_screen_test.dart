import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/screens/splash_screen.dart';

void main() {
  testWidgets('SplashScreen menampilkan maskot, wordmark, dan tagline', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SplashScreen()),
    );

    expect(find.byKey(const Key('splash-screen')), findsOneWidget);
    expect(find.text('ScrollLess'), findsOneWidget);
    expect(find.text('Scroll less. Live more.'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('SplashGate menampilkan SplashScreen lalu berpindah ke child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SplashGate(
          duration: Duration(milliseconds: 300),
          child: Scaffold(body: Text('NEXT_SCREEN')),
        ),
      ),
    );

    expect(find.byKey(const Key('splash-screen')), findsOneWidget);
    expect(find.text('NEXT_SCREEN'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.byKey(const Key('splash-screen')), findsNothing);
    expect(find.text('NEXT_SCREEN'), findsOneWidget);
  });
}
