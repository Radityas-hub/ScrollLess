import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/shared/assets.dart';

// Banner di bagian atas Dashboard yang menampilkan sapaan maskot ketika izin Usage Access sudah aktif,
// atau pesan pengingat beserta tombol menuju pengaturan Android kalau izinnya belum diberikan.
class UsagePermissionBanner extends StatelessWidget {
  const UsagePermissionBanner({
    required this.permission,
    required this.onRequestPermission,
    required this.onRefreshPermission,
    super.key,
  });

  final AsyncValue<bool> permission;
  final VoidCallback onRequestPermission;
  final VoidCallback onRefreshPermission;

  @override
  Widget build(BuildContext context) {
    return permission.when(
      loading: () => _BannerShell(
        backgroundColor: AppColors.surfaceTonal,
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ready for a\nmindful break?',
                    style: TextStyle(
                      fontFamily: AppTextStyles.font,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(99)),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      backgroundColor: AppColors.progressTrack,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Image.asset(
              AppAssets.mascotMain,
              width: 112,
              height: 104,
              fit: BoxFit.contain,
            ),
          ],
        ),
      ),
      error: (error, stackTrace) => _BannerShell(
        backgroundColor: TrackingPalette.warningBg,
        borderColor: TrackingPalette.warningBorder,
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: TrackingPalette.warningText,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Status izin gagal dibaca. Coba lagi dari perangkat Android.',
                style: AppTextStyles.bodySmall,
              ),
            ),
            TextButton(
              key: const Key('refresh-permission-button'),
              onPressed: onRefreshPermission,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
      data: (granted) {
        if (granted) {
          return _BannerShell(
            key: const Key('usage-permission-granted-banner'),
            backgroundColor: AppColors.surfaceTonal,
            padding: const EdgeInsets.fromLTRB(18, 12, 4, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 108),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ready for a\nmindful break?',
                          style: TextStyle(
                            fontFamily: AppTextStyles.font,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'A little pause. A better you.',
                          style: TextStyle(
                            fontFamily: AppTextStyles.font,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    AppAssets.mascotMain,
                    width: 120,
                    height: 108,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
          );
        }

        return _BannerShell(
          key: const Key('usage-permission-required-banner'),
          backgroundColor: TrackingPalette.warningBg,
          borderColor: TrackingPalette.warningBorder,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: TrackingPalette.warningText,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Usage Access belum aktif',
                            style: TextStyle(
                              fontFamily: AppTextStyles.font,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Aktifkan izin Usage Access di Android Settings agar '
                      'durasi Instagram dan TikTok dapat dibaca.',
                      style: TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          key: const Key('open-usage-settings-button'),
                          onPressed: onRequestPermission,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.textPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                          child: const Text('Buka Settings'),
                        ),
                        OutlinedButton(
                          key: const Key('refresh-permission-button'),
                          onPressed: onRefreshPermission,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(
                              color: TrackingPalette.warningBorder,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                          child: const Text('Cek ulang'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Image.asset(
                AppAssets.mascotMain,
                width: 76,
                height: 76,
                fit: BoxFit.contain,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BannerShell extends StatelessWidget {
  const _BannerShell({
    required this.backgroundColor,
    required this.child,
    this.borderColor,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });

  final Color backgroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.banner),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: child,
    );
  }
}
