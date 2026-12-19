import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/home/screens/home_screen.dart';
import 'package:scrollless/features/onboarding/screens/splash_screen.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_intro_flow.dart';
import 'package:scrollless/features/onboarding/widgets/startup_gate.dart';

class ScrollLessApp extends StatelessWidget {
  const ScrollLessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ScrollLess',
      theme: AppTheme.light,
      home: SplashGate(
        child: StartupGate(
          onboardingBuilder: (_) => const OnboardingIntroFlow(),
          homeBuilder: (_) => const HomeScreen(),
        ),
      ),
    );
  }
}
