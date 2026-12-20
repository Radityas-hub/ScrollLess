import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/screens/splash_screen.dart';

// Gerbang pembuka yang memilih apakah pengguna diarahkan ke onboarding atau langsung masuk ke halaman Home.
// Jika pembacaan data dari Hive mengalami kendala, kita tetap membuka Home supaya pengguna tidak terjebak di layar awal.
class StartupGate extends ConsumerWidget {
  const StartupGate({
    required this.onboardingBuilder,
    required this.homeBuilder,
    super.key,
  });

  final WidgetBuilder onboardingBuilder;
  final WidgetBuilder homeBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(onboardingCompletedProvider)
        .when(
          data: (completed) =>
              completed ? homeBuilder(context) : onboardingBuilder(context),
          loading: () => const SplashScreen(),
          error: (_, _) => homeBuilder(context),
        );
  }
}
