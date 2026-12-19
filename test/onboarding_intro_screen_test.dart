import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_intro_screen.dart';

void main() {
  testWidgets(
    'navigasi 3 slide Onboarding: Next, Back, hingga Get Started memanggil onComplete',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: OnboardingIntroScreen(onComplete: () => completed = true),
        ),
      );

      // Slide 1
      expect(find.text('Stop endless\nscrolling.'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-intro-back')), findsNothing);

      // Pindah ke Slide 2
      await tester.tap(find.byKey(const Key('onboarding-intro-primary')));
      await tester.pumpAndSettle();
      expect(find.text('Track your screen\ntime'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-intro-back')), findsOneWidget);

      // Uji Back kembali ke Slide 1
      await tester.tap(find.byKey(const Key('onboarding-intro-back')));
      await tester.pumpAndSettle();
      expect(find.text('Stop endless\nscrolling.'), findsOneWidget);

      // Lanjut ke Slide 2 -> Slide 3
      await tester.tap(find.byKey(const Key('onboarding-intro-primary')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding-intro-primary')));
      await tester.pumpAndSettle();

      expect(find.text('Take breaks that\nactually help'), findsOneWidget);
      expect(find.text('5:00'), findsOneWidget);
      expect(find.text('Focus challenge'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(completed, isFalse);

      // Get Started menyelesaikan onboarding
      await tester.tap(find.byKey(const Key('onboarding-intro-primary')));
      await tester.pump();
      expect(completed, isTrue);
    },
  );

  testWidgets('tombol Skip langsung memanggil onComplete dari Slide 1', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: OnboardingIntroScreen(onComplete: () => completed = true),
      ),
    );

    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pump();

    expect(completed, isTrue);
  });
}
