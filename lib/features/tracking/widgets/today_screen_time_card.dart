import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/features/tracking/widgets/screen_time_ring.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

// Bagian Today's screen time di Dashboard yang berisi kartu cincin total pemakaian dan dua kartu mini untuk masing-masing aplikasi.
class TodayScreenTimeCard extends StatelessWidget {
  const TodayScreenTimeCard({required this.summary, this.onAppTap, super.key});

  final DailyTrackingSummary summary;
  final ValueChanged<AppTrackingStatus>? onAppTap;

  @override
  Widget build(BuildContext context) {
    final activeCount = summary.activeAppCount;
    final appCountLabel = activeCount == 1 ? '1 app' : '$activeCount apps';
    final hasActiveApps = activeCount > 0;
    final isOverLimit = hasActiveApps && !summary.isWithinAllLimits;
    final overTotal =
        hasActiveApps &&
        summary.totalUsedDuration >= summary.totalLimitDuration;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                "Today's screen time",
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTextStyles.font,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              appCountLabel,
              key: const Key('active-app-count-label'),
              style: const TextStyle(
                fontFamily: AppTextStyles.font,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceDefault,
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: AppShadows.cardSubtle,
          ),
          child: Row(
            children: [
              ScreenTimeRing(
                usedMinutes: summary.totalUsedMinutes,
                limitMinutes: summary.totalLimitMinutes,
                progress: summary.totalUsageProgress,
                isOverLimit: isOverLimit,
              ),
              const SizedBox(width: 19),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LimitStatusPill(
                      hasActiveApps: hasActiveApps,
                      isOverLimit: isOverLimit,
                    ),
                    const SizedBox(height: 6),
                    if (!hasActiveApps) ...[
                      const Text(
                        'Tracking paused',
                        style: TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Enable an app to start monitoring',
                        style: TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ] else if (overTotal) ...[
                      Text(
                        TrackingPalette.formatMinutes(
                          summary.totalOverLimitDuration.inMinutes,
                        ),
                        key: const Key('summary-headline-duration'),
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: TrackingPalette.dangerText,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary.totalOverLimitDuration > Duration.zero
                            ? 'over daily limit'
                            : 'daily limit reached',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ] else ...[
                      Text(
                        TrackingPalette.formatMinutes(
                          summary.totalRemainingDuration.inMinutes,
                        ),
                        key: const Key('summary-headline-duration'),
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'remaining today',
                        style: TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (summary.apps.isNotEmpty) ...[
          const SizedBox(height: 12),
          _AppMiniGrid(apps: summary.apps, onAppTap: onAppTap),
        ],
      ],
    );
  }
}

class _LimitStatusPill extends StatelessWidget {
  const _LimitStatusPill({
    required this.hasActiveApps,
    required this.isOverLimit,
  });

  final bool hasActiveApps;
  final bool isOverLimit;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color dotColor;
    final Color textColor;
    final String label;

    if (!hasActiveApps) {
      background = AppColors.surfaceStatus;
      dotColor = AppColors.textSecondary;
      textColor = AppColors.textSecondary;
      label = 'Paused';
    } else if (isOverLimit) {
      background = TrackingPalette.dangerBg;
      dotColor = TrackingPalette.dangerAccent;
      textColor = TrackingPalette.dangerText;
      label = 'Over your limit';
    } else {
      background = AppColors.surfaceStatus;
      dotColor = AppColors.textPrimary;
      textColor = AppColors.textPrimary;
      label = 'Within your limit';
    }

    return Container(
      key: const Key('limit-status-pill'),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTextStyles.font,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppMiniGrid extends StatelessWidget {
  const _AppMiniGrid({required this.apps, this.onAppTap});

  final List<AppTrackingStatus> apps;
  final ValueChanged<AppTrackingStatus>? onAppTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final itemWidth = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final app in apps)
              SizedBox(
                width: itemWidth,
                child: _AppMiniCard(
                  app: app,
                  onTap: onAppTap == null ? null : () => onAppTap!(app),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AppMiniCard extends StatelessWidget {
  const _AppMiniCard({required this.app, this.onTap});

  final AppTrackingStatus app;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final progressColor = !app.enabled
        ? AppColors.textSecondary
        : app.isOverLimit
        ? TrackingPalette.dangerAccent
        : AppColors.actionPrimary;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          key: Key('dashboard-app-card-${app.packageName}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TrackedAppLogo(
                      packageName: app.packageName,
                      appName: app.appName,
                      size: 26,
                      borderRadius: 7,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        app.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${app.usedMinutes} min',
                        style: TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: app.isOverLimit && app.enabled
                              ? TrackingPalette.dangerText
                              : AppColors.textPrimary,
                        ),
                      ),
                      TextSpan(
                        text: app.enabled
                            ? ' / ${app.dailyLimitMinutes} min'
                            : ' · Paused',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: app.enabled ? app.usageProgress : 0,
                    minHeight: 5,
                    backgroundColor: AppColors.progressTrack,
                    color: progressColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
