import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_intro_screen.dart';

/// Alur Onboarding 3 slide yang terhubung dengan [onboardingCompletedProvider].
///
/// Bila [permissionsBuilder] diberikan (mis. setelah kartu Usage Access Dev 1
/// terintegrasi), tombol `Get Started`/`Skip` berpindah ke layar izin tersebut;
/// bila tidak, langsung menandai onboarding selesai sehingga [StartupGate]
/// masuk ke Home.
class OnboardingIntroFlow extends ConsumerWidget {
  const OnboardingIntroFlow({this.permissionsBuilder, super.key});

  final WidgetBuilder? permissionsBuilder;

  void _finish(BuildContext context, WidgetRef ref) {
    final nextBuilder = permissionsBuilder;
    if (nextBuilder != null) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: nextBuilder));
      return;
    }
    ref.read(onboardingCompletedProvider.notifier).complete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OnboardingIntroScreen(onComplete: () => _finish(context, ref));
  }
}
