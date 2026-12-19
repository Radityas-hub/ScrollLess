import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/screens/reminder_history_calendar_screen.dart';
import 'package:scrollless/features/reminder/widgets/reminder_history_row.dart';

/// Kartu Reminder History (R8) di Insights.
///
/// Menampilkan 5 snapshot terbaru; daftar lengkap dibuka sebagai kalender.
/// Hanya membaca [historyListProvider], tidak menyentuh UsageStats atau
/// Violation.
class ReminderHistoryCard extends ConsumerWidget {
  const ReminderHistoryCard({super.key});

  static const _maxItems = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyListProvider);
    final records = history.value ?? const <ReminderRecord>[];

    return Container(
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
              Expanded(
                child: Text(
                  'Reminder history',
                  style: AppTextStyles.titleSection,
                ),
              ),
              if (records.isNotEmpty)
                TextButton(
                  key: const Key('history-view-calendar'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReminderHistoryCalendarScreen(),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    textStyle: AppTextStyles.labelMedium,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('View calendar'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          history.when(
            data: (records) {
              if (records.isEmpty) return const _EmptyHistory();

              final visible = records.take(_maxItems).toList(growable: false);
              return Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: AppSpacing.s24,
                        color: AppColors.borderSubtle,
                      ),
                    ReminderHistoryRow(record: visible[i]),
                  ],
                  if (records.length > _maxItems) ...[
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      'Showing latest $_maxItems of ${records.length}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ],
              );
            },
            loading: () => const SizedBox(
              height: 72,
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.actionPrimary,
                ),
              ),
            ),
            error: (_, _) => _HistoryError(
              onRetry: () => ref.invalidate(historyListProvider),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
      child: Column(
        children: [
          Container(
            width: AppSpacing.touchTarget,
            height: AppSpacing.touchTarget,
            decoration: BoxDecoration(
              color: AppColors.surfaceStatus,
              borderRadius: BorderRadius.circular(AppSpacing.s12),
            ),
            child: const Icon(
              Icons.notifications_none,
              size: AppSpacing.s24,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'No reminders yet',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'When a limit is reached, the reminder will appear here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HistoryError extends StatelessWidget {
  const _HistoryError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text('Couldn’t load history.', style: AppTextStyles.bodySmall),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}
