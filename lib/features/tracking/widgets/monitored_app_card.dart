import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

// Kartu setiap aplikasi di halaman Monitored Apps yang memuat sakelar pemantauan, durasi hari ini, dan tombol Edit Limit.
class MonitoredAppCard extends StatelessWidget {
  const MonitoredAppCard({
    required this.app,
    required this.onToggleEnabled,
    required this.onEditLimit,
    this.isUpdating = false,
    super.key,
  });

  final AppTrackingStatus app;
  final ValueChanged<bool> onToggleEnabled;
  final VoidCallback onEditLimit;
  final bool isUpdating;

  @override
  Widget build(BuildContext context) {
    final isPaused = !app.enabled;
    final progressColor = isPaused
        ? AppColors.textSecondary
        : app.isOverLimit
        ? TrackingPalette.dangerAccent
        : AppColors.actionPrimary;

    return Container(
      key: Key('monitored-app-card-${app.packageName}'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TrackedAppLogo(
                packageName: app.packageName,
                appName: app.appName,
                size: 44,
                borderRadius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.appName,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                    Text(
                      app.enabled ? 'Tracking active' : 'Tracking paused',
                      key: Key('tracking-status-${app.packageName}'),
                      style: const TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: Key('toggle-tracking-${app.packageName}'),
                value: app.enabled,
                onChanged: isUpdating ? null : onToggleEnabled,
                activeThumbColor: AppColors.textPrimary,
                activeTrackColor: AppColors.actionPrimary,
                inactiveThumbColor: AppColors.surfaceDefault,
                inactiveTrackColor: AppColors.stepInactive,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${app.usedMinutes}',
                      style: TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: !isPaused && app.isOverLimit
                            ? TrackingPalette.dangerText
                            : AppColors.textPrimary,
                      ),
                    ),
                    TextSpan(
                      text: ' min',
                      style: TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: !isPaused && app.isOverLimit
                            ? TrackingPalette.dangerText
                            : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                key: Key('monitored-used-${app.packageName}'),
              ),
              Text(
                app.isOverLimit && app.enabled
                    ? '${TrackingPalette.formatMinutes(app.overLimitDuration.inMinutes)} over limit'
                    : 'used today',
                style: TextStyle(
                  fontFamily: AppTextStyles.font,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: app.isOverLimit && app.enabled
                      ? TrackingPalette.dangerText
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: app.enabled ? app.usageProgress : 0,
              minHeight: 6,
              backgroundColor: AppColors.progressTrack,
              color: progressColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Daily limit ',
                      style: TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    TextSpan(
                      text: TrackingPalette.formatMinutes(
                        app.dailyLimitMinutes,
                      ),
                      style: const TextStyle(
                        fontFamily: AppTextStyles.font,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: Key('edit-limit-${app.packageName}'),
                onPressed: onEditLimit,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.surfaceTonal,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                child: const Text(
                  'Edit Limit',
                  style: TextStyle(
                    fontFamily: AppTextStyles.font,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
