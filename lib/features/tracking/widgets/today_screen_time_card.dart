import 'package:flutter/material.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/features/tracking/widgets/screen_time_ring.dart';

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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's screen time",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: TrackingPalette.navy,
              ),
            ),
            Text(
              appCountLabel,
              key: const Key('active-app-count-label'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: TrackingPalette.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: TrackingPalette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: TrackingPalette.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  ScreenTimeRing(
                    usedMinutes: summary.totalUsedMinutes,
                    limitMinutes: summary.totalLimitMinutes,
                    progress: summary.totalUsageProgress,
                    isOverLimit: isOverLimit,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LimitStatusPill(
                          hasActiveApps: hasActiveApps,
                          isOverLimit: isOverLimit,
                        ),
                        const SizedBox(height: 12),
                        if (!hasActiveApps) ...[
                          const Text(
                            'Tracking paused',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: TrackingPalette.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Enable an app to start monitoring',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: TrackingPalette.muted,
                            ),
                          ),
                        ] else if (overTotal) ...[
                          Text(
                            TrackingPalette.formatMinutes(
                              summary.totalOverLimitDuration.inMinutes,
                            ),
                            key: const Key('summary-headline-duration'),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: TrackingPalette.dangerText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summary.totalOverLimitDuration > Duration.zero
                                ? 'over daily limit'
                                : 'daily limit reached',
                            style: const TextStyle(
                              fontSize: 13,
                              color: TrackingPalette.muted,
                            ),
                          ),
                        ] else ...[
                          Text(
                            TrackingPalette.formatMinutes(
                              summary.totalRemainingDuration.inMinutes,
                            ),
                            key: const Key('summary-headline-duration'),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: TrackingPalette.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'remaining today',
                            style: TextStyle(
                              fontSize: 13,
                              color: TrackingPalette.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (summary.apps.isNotEmpty) ...[
                const SizedBox(height: 18),
                _AppMiniGrid(apps: summary.apps, onAppTap: onAppTap),
              ],
            ],
          ),
        ),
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
      background = TrackingPalette.surfaceSoft;
      dotColor = TrackingPalette.muted;
      textColor = TrackingPalette.muted;
      label = 'Paused';
    } else if (isOverLimit) {
      background = TrackingPalette.dangerBg;
      dotColor = TrackingPalette.dangerAccent;
      textColor = TrackingPalette.dangerText;
      label = 'Over your limit';
    } else {
      background = TrackingPalette.limeSoft;
      dotColor = TrackingPalette.limeText;
      textColor = TrackingPalette.limeText;
      label = 'Within your limit';
    }

    return Container(
      key: const Key('limit-status-pill'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: textColor,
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
        const spacing = 10.0;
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
        ? TrackingPalette.muted
        : app.isOverLimit
        ? TrackingPalette.dangerAccent
        : TrackingPalette.lime;

    return Material(
      color: TrackingPalette.background,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('dashboard-app-card-${app.packageName}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: TrackingPalette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: TrackingPalette.surface,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      TrackingPalette.iconForApp(app.packageName),
                      size: 16,
                      color: TrackingPalette.navy,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      app.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: TrackingPalette.navy,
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
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: app.isOverLimit
                            ? TrackingPalette.dangerText
                            : TrackingPalette.navy,
                      ),
                    ),
                    TextSpan(
                      text: app.enabled
                          ? ' / ${app.dailyLimitMinutes} min'
                          : ' · Paused',
                      style: const TextStyle(
                        fontSize: 12,
                        color: TrackingPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: app.enabled ? app.usageProgress : 0,
                  minHeight: 6,
                  backgroundColor: TrackingPalette.track,
                  color: progressColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
