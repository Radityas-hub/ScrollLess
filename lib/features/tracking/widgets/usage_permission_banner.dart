import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/features/tracking/widgets/tracking_mascot.dart';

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
        backgroundColor: TrackingPalette.bannerTint,
        child: const Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Checking Usage Access...',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: TrackingPalette.navy,
                    ),
                  ),
                  SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(99)),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor: TrackingPalette.track,
                      color: TrackingPalette.limeStrong,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            TrackingMascot(size: 56),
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
                style: TextStyle(fontSize: 13, color: TrackingPalette.navy),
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
            backgroundColor: TrackingPalette.bannerTint,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ready for a\nmindful break?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: TrackingPalette.navy,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'A little pause. A better you.',
                        style: TextStyle(
                          fontSize: 13,
                          color: TrackingPalette.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: TrackingPalette.limeSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: TrackingPalette.limeText,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Usage Access active',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: TrackingPalette.limeText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const TrackingMascot(size: 74),
              ],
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
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: TrackingPalette.navy,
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
                        fontSize: 12.5,
                        color: TrackingPalette.muted,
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
                            backgroundColor: TrackingPalette.navy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          child: const Text('Buka Settings'),
                        ),
                        OutlinedButton(
                          key: const Key('refresh-permission-button'),
                          onPressed: onRefreshPermission,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: TrackingPalette.navy,
                            side: const BorderSide(
                              color: TrackingPalette.warningBorder,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          child: const Text('Cek ulang'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const TrackingMascot(size: 64),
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
    super.key,
  });

  final Color backgroundColor;
  final Color? borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: child,
    );
  }
}
