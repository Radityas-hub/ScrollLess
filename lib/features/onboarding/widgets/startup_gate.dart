import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/screens/splash_screen.dart';

/// Memilih layar awal berdasarkan flag "onboarding selesai".
///
/// Flag belum ada → onboarding; sudah ada → Home. Bila pembacaan Hive gagal,
/// aplikasi tetap membuka Home (fail-open) agar pengguna tidak terkunci.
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
