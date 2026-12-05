import 'package:flutter/material.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/gentle_nudge_card.dart';
import 'package:scrollless/features/reminder/widgets/limit_reached_dialog.dart';

/// Layar Set Daily Limit (kerangka minimal).
///
/// Bagian pengaturan limit sengaja belum diisi; itu area Dev 1. Yang sudah
/// terpasang adalah kartu preview "A gentle nudge" dari modul reminder.
class SetDailyLimitScreen extends StatelessWidget {
  const SetDailyLimitScreen({
    super.key,
    required this.appName,
    required this.packageName,
    this.limitMinutes = 30,
    this.onTestNotification,
  });

  final String appName;
  final String packageName;
  final int limitMinutes;

  /// Hook untuk widget test; produksi memakai NotificationService.
  final Future<void> Function()? onTestNotification;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: AppSpacing.s16,
        ),
        children: [
          Text('Set Daily Limit', style: AppTextStyles.headlineSmall),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Make a little room for life beyond the feed.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.s24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: AppColors.surfaceTonal,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Text(
              'Pengaturan limit untuk $appName ($packageName) akan dilanjutkan di sini.',
              style: AppTextStyles.bodyMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          GentleNudgeCard(appName: appName, limitMinutes: limitMinutes),
          const SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showBlockPreview(context),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Preview'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.borderDefault),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                    ),
                    textStyle: AppTextStyles.labelMedium,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _sendTestNotification,
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: const Text('Test Notif'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.borderDefault),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                    ),
                    textStyle: AppTextStyles.labelMedium,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBlockPreview(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => LimitReachedDialog(
        appName: appName,
        usageMinutes: limitMinutes,
        limitMinutes: limitMinutes,
        isPreview: true,
      ),
    );
  }

  Future<void> _sendTestNotification() async {
    if (onTestNotification != null) {
      await onTestNotification!();
      return;
    }

    final service = NotificationService.instance;
    if (!await service.areNotificationsEnabled()) {
      final granted = await service.requestPermission();
      if (!granted) return;
    }

    // Notifikasi uji: tidak menulis history dan memakai id tetap agar
    // penekanan berulang hanya memperbarui notifikasi yang sama.
    await service.showLimitExceeded(
      id: 9001,
      appName: appName,
      usageMinutes: limitMinutes + 5,
      limitMinutes: limitMinutes,
    );
  }
}
