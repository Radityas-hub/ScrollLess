import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_intro_screen.dart';

// Penghubung alur tiga slide pengenalan awal dengan provider status onboarding.
// Kalau halaman izin diberikan lewat permissionsBuilder, menekan Get Started atau Skip akan melanjutkan
// ke layar pengaturan izin tersebut; kalau tidak, onboarding langsung ditandai selesai agar StartupGate masuk ke Home.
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
