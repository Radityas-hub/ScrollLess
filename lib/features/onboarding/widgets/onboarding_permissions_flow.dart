import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_permissions_screen.dart';

// Pembungkus halaman izin onboarding dengan aksi Continue standar yang menyimpan status selesai.
// Karena StartupGate mendengarkan perubahan status tersebut, begitu proses simpan selesai layar langsung
// kembali ke rute awal yang otomatis menampilkan halaman Home.
class OnboardingPermissionsFlow extends ConsumerWidget {
  const OnboardingPermissionsFlow({required this.usageAccessCard, super.key});

  // Slot kartu izin Usage Access dari modul tracking.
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
