import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/theme/app_theme.dart';

/// Satu baris snapshot reminder, dipakai kartu Insights dan layar kalender.
class ReminderHistoryRow extends StatelessWidget {
  const ReminderHistoryRow({
    required this.record,
    this.timestampLabel,
    super.key,
  });

  final ReminderRecord record;

  /// Di kalender, tanggal sudah ada di header sehingga cukup jam.
  final String? timestampLabel;

  @override
  Widget build(BuildContext context) {
    final over = record.usageMinutes > record.limitMinutes;
    final ratio = record.limitMinutes <= 0
        ? 1.0
        : (record.usageMinutes / record.limitMinutes)
              .clamp(0.0, 1.0)
              .toDouble();
    final outcome = _OutcomeStyle.of(record.outcome);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceStatus,
                  borderRadius: BorderRadius.circular(AppSpacing.s12),
                ),
                child: const Icon(
                  Icons.phone_android,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  reminderAppName(record.packageName),
                  style: AppTextStyles.titleMedium,
                ),
              ),
              Text(
                '${record.usageMinutes}/${record.limitMinutes}',
                style: AppTextStyles.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              key: ValueKey('history-bar-${record.id}'),
              value: ratio,
              minHeight: AppSpacing.s8,
              backgroundColor: AppColors.progressTrack,
              color: over ? AppColors.statusOver : AppColors.statusWithin,
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              Expanded(
                child: Text(
                  timestampLabel ?? formatReminderTimestamp(record.notifiedAt),
                  style: AppTextStyles.bodySmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: outcome.background,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(outcome.icon, size: 12, color: outcome.foreground),
                    const SizedBox(width: AppSpacing.s4),
                    Text(
                      outcome.label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: outcome.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String reminderAppName(String packageName) {
  for (final app in supportedApps) {
    if (app.packageName == packageName) return app.name;
  }
  return packageName;
}

String formatReminderTimestamp(DateTime value) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(value.year, value.month, value.day);
  final days = today.difference(date).inDays;
  final time = DateFormat('HH:mm').format(value);

  if (days == 0) return 'Today, $time';
  if (days == 1) return 'Yesterday, $time';
  return DateFormat('d MMM, HH:mm').format(value);
}

/// Warna titik di kalender: hijau untuk Taken Break, merah untuk Continued,
/// abu untuk Reminder sent/Demo.
Color reminderOutcomeDotColor(ReminderOutcome outcome) {
  switch (outcome) {
    case ReminderOutcome.takenBreak:
      return AppColors.statusWithin;
    case ReminderOutcome.continued:
      return AppColors.statusOver;
    case ReminderOutcome.shown:
    case ReminderOutcome.demoSimulated:
      return AppColors.textSecondary;
  }
}

class _OutcomeStyle {
  const _OutcomeStyle({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;

  static _OutcomeStyle of(ReminderOutcome outcome) {
    switch (outcome) {
      case ReminderOutcome.takenBreak:
        return const _OutcomeStyle(
          label: 'Taken Break',
          icon: Icons.check,
          background: AppColors.surfaceStatus,
          foreground: AppColors.textPrimary,
        );
      case ReminderOutcome.continued:
        return const _OutcomeStyle(
          label: 'Continued Anyway',
          icon: Icons.arrow_forward,
          background: AppColors.surfaceTonal,
          foreground: AppColors.textPrimary,
        );
      case ReminderOutcome.shown:
        return const _OutcomeStyle(
          label: 'Reminder sent',
          icon: Icons.notifications_none,
          background: AppColors.progressTrack,
          foreground: AppColors.textSecondary,
        );
      case ReminderOutcome.demoSimulated:
        return const _OutcomeStyle(
          label: 'Demo',
          icon: Icons.science_outlined,
          background: AppColors.borderSubtle,
          foreground: AppColors.textSecondary,
        );
    }
  }
}
