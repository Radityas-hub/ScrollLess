import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/widgets/notification_permission_card.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/shared/assets.dart';

// Halaman pengaturan izin saat pertama kali memakai aplikasi.
// Layar ini dipakai bersama lintas modul: kartu izin Usage Access dikirim lewat parameter usageAccessCard
// supaya modul pengingat tidak perlu menyalin logika dari modul tracking, dan tombol Continue baru aktif
// setelah kedua izin benar-benar diberikan.
class OnboardingPermissionsScreen extends ConsumerStatefulWidget {
  const OnboardingPermissionsScreen({
    required this.usageAccessCard,
    super.key,
    this.onContinue,
    this.onBack,
  });

  // Slot kartu untuk izin Usage Access dari modul tracking.
  final Widget usageAccessCard;
  final VoidCallback? onContinue;
  final VoidCallback? onBack;

  @override
  ConsumerState<OnboardingPermissionsScreen> createState() =>
      _OnboardingPermissionsScreenState();
}

class _OnboardingPermissionsScreenState
    extends ConsumerState<OnboardingPermissionsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Begitu pengguna kembali dari pengaturan Android atau dialog izin sistem, kita cek ulang kedua izinnya.
    unawaited(ref.read(usagePermissionProvider.notifier).refresh());
    unawaited(ref.read(notificationPermissionProvider.notifier).refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usageGranted = ref.watch(usagePermissionProvider).value ?? false;
    final notificationGranted =
        ref.watch(notificationPermissionProvider).value ?? false;
    final canContinue = usageGranted && notificationGranted;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _CornerBlobs()),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.gutter,
                      AppSpacing.s8,
                      AppSpacing.gutter,
                      AppSpacing.s8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('ScrollLess', style: AppTextStyles.wordmark),
                        const SizedBox(height: AppSpacing.s4),
                        Center(
                          child: Image.asset(
                            AppAssets.mascotMain,
                            height: 132,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          'Let’s set things up',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          'ScrollLess needs two permissions to help you build '
                          'healthier scrolling habits.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        widget.usageAccessCard,
                        const SizedBox(height: AppSpacing.s16),
                        const NotificationPermissionCard(),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.gutter,
                    AppSpacing.s8,
                    AppSpacing.gutter,
                    AppSpacing.s24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Enable both permissions to continue.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      FilledButton(
                        key: const Key('onboarding-continue'),
                        onPressed: canContinue
                            ? (widget.onContinue ??
                                  () => Navigator.of(context).maybePop())
                            : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSpacing.ctaHeight,
                          ),
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: AppColors.textPrimary,
                          disabledBackgroundColor: AppColors.actionDisabled,
                          disabledForegroundColor: AppColors.textDisabled,
                          textStyle: AppTextStyles.labelLarge,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                        child: const Text('Continue'),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      TextButton(
                        key: const Key('onboarding-back'),
                        onPressed:
                            widget.onBack ??
                            () => Navigator.of(context).maybePop(),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          minimumSize: const Size.fromHeight(
                            AppSpacing.touchTarget,
                          ),
                          textStyle: AppTextStyles.titleMedium,
                        ),
                        child: const Text('Back'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Aksen latar berwarna krem dengan dua lingkaran lembut di sudut kanan atas dan kiri bawah.
class _CornerBlobs extends StatelessWidget {
  const _CornerBlobs();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: const [
          Positioned(top: -96, right: -88, child: _Blob(size: 248)),
          Positioned(bottom: -72, left: -96, child: _Blob(size: 232)),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.surfaceTonal,
        shape: BoxShape.circle,
      ),
    );
  }
}
