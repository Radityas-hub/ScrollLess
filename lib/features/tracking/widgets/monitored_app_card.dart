import 'package:flutter/material.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';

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
        ? TrackingPalette.muted
        : app.isOverLimit
        ? TrackingPalette.dangerAccent
        : TrackingPalette.lime;

    return Container(
      key: Key('monitored-app-card-${app.packageName}'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TrackingPalette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TrackingPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: TrackingPalette.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  TrackingPalette.iconForApp(app.packageName),
                  size: 22,
                  color: TrackingPalette.navy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.appName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: TrackingPalette.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.enabled ? 'Tracking active' : 'Tracking paused',
                      key: Key('tracking-status-${app.packageName}'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: app.enabled
                            ? TrackingPalette.limeText
                            : TrackingPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: Key('toggle-tracking-${app.packageName}'),
                value: app.enabled,
                onChanged: isUpdating ? null : onToggleEnabled,
                activeThumbColor: TrackingPalette.navy,
                activeTrackColor: TrackingPalette.lime,
                inactiveThumbColor: TrackingPalette.surface,
                inactiveTrackColor: TrackingPalette.track,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                TrackingPalette.formatMinutes(app.usedMinutes),
                key: Key('monitored-used-${app.packageName}'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: !isPaused && app.isOverLimit
                      ? TrackingPalette.dangerText
                      : TrackingPalette.navy,
                ),
              ),
              Text(
                app.isOverLimit && app.enabled
                    ? '${TrackingPalette.formatMinutes(app.overLimitDuration.inMinutes)} over limit'
                    : 'used today',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: app.isOverLimit && app.enabled
                      ? TrackingPalette.dangerText
                      : TrackingPalette.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: app.enabled ? app.usageProgress : 0,
              minHeight: 7,
              backgroundColor: TrackingPalette.track,
              color: progressColor,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Daily limit: ',
                      style: TextStyle(
                        fontSize: 13,
                        color: TrackingPalette.muted,
                      ),
                    ),
                    TextSpan(
                      text: TrackingPalette.formatMinutes(
                        app.dailyLimitMinutes,
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: TrackingPalette.navy,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: Key('edit-limit-${app.packageName}'),
                onPressed: onEditLimit,
                style: TextButton.styleFrom(
                  backgroundColor: TrackingPalette.surfaceSoft,
                  foregroundColor: TrackingPalette.navy,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                child: const Text(
                  'Edit Limit',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
