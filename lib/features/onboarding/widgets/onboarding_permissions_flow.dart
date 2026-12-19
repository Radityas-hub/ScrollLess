import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_permissions_screen.dart';

/// Layar onboarding dengan aksi Continue standar: simpan flag selesai.
///
/// StartupGate mendengarkan flag tersebut, jadi begitu [complete] selesai,
/// layar otomatis berganti ke Home tanpa Navigator tambahan.
class OnboardingPermissionsFlow extends ConsumerWidget {
  const OnboardingPermissionsFlow({required this.usageAccessCard, super.key});

  /// Slot kartu "Usage Access Permission" (Dev 1).
  final Widget usageAccessCard;

  Future<void> _completeOnboarding(BuildContext context, WidgetRef ref) async {
    await ref.read(onboardingCompletedProvider.notifier).complete();
    if (context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OnboardingPermissionsScreen(
      usageAccessCard: usageAccessCard,
      onContinue: () => unawaited(_completeOnboarding(context, ref)),
    );
  }
}
