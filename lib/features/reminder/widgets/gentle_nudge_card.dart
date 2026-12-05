import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';

/// Kartu preview reminder untuk layar Set Daily Limit (R6).
///
/// Dumb widget: hanya menampilkan data, tidak membaca store dan tidak
/// mengirim notifikasi.
class GentleNudgeCard extends StatelessWidget {
  const GentleNudgeCard({
    super.key,
    required this.appName,
    required this.limitMinutes,
  });

  final String appName;
  final int limitMinutes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('A gentle nudge', style: AppTextStyles.titleSection),
            ),
            Text('REMINDER PREVIEW', style: AppTextStyles.labelSmall),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.surfaceDefault,
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: AppShadows.cardSubtle,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: AppSpacing.touchTarget - AppSpacing.s8,
                height: AppSpacing.touchTarget - AppSpacing.s8,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceTonal,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none,
                  size: AppSpacing.s24,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ScrollLess · At $limitMinutes min of $appName',
                      style: AppTextStyles.labelSmall,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Time for a little break?',
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Your daily limit is reached. Let\'s reset.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
