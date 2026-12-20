import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/home/screens/home_screen.dart';
import 'package:scrollless/features/onboarding/screens/splash_screen.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_intro_flow.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_permissions_flow.dart';
import 'package:scrollless/features/onboarding/widgets/startup_gate.dart';
import 'package:scrollless/features/tracking/widgets/usage_access_permission_card.dart';

// Root aplikasi ScrollLess: Splash -> cek status onboarding di StartupGate ->
// intro 3 slide + halaman izin (Usage Access Dev 1 & Notifikasi Dev 2) -> Home.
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
          onboardingBuilder: (_) => OnboardingIntroFlow(
            permissionsBuilder: (_) => const OnboardingPermissionsFlow(
              usageAccessCard: UsageAccessPermissionCard(),
            ),
          ),
          homeBuilder: (_) => const HomeScreen(),
        ),
      ),
    );
  }
}
