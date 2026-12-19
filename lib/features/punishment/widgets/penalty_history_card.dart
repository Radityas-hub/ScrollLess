import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/theme/app_theme.dart';

String resolveTrackedAppName(String packageName) {
  for (final app in supportedApps) {
    if (app.packageName == packageName) return app.name;
  }
  return packageName;
}

/// Satu baris pelanggaran berpoin yang dipakai bersama oleh kartu ringkasan
/// dan halaman penuh Penalty History.
class PenaltyHistoryRow extends StatelessWidget {
  const PenaltyHistoryRow({required this.violation, super.key});

  final Violation violation;

  @override
  Widget build(BuildContext context) {
    final appName = resolveTrackedAppName(violation.packageName);
    final timeStr = DateFormat('d MMM yyyy · HH:mm')
        .format(violation.occurredAt);
    final subtitle = violation.overLimitMinutes > 0
        ? '$timeStr · +${violation.overLimitMinutes} min over'
        : timeStr;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.statusOver.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: AppColors.statusOver,
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(appName, style: AppTextStyles.labelLarge),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s4,
          ),
          decoration: BoxDecoration(
            color: AppColors.statusOver.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            '+${violation.penaltyPoints} pts',
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.statusOver,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu ringkasan Penalty History (5 pelanggaran terbaru) pada tab Progress.
class PenaltyHistoryCard extends StatelessWidget {
  const PenaltyHistoryCard({
    required this.violations,
    this.onViewAll,
    this.onRetry,
    super.key,
  });

  static const _maxItems = 5;

  final AsyncValue<List<Violation>> violations;
  final VoidCallback? onViewAll;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('penalty-history-card'),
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
                  'Penalty history',
                  style: AppTextStyles.titleSection,
                ),
              ),
              if (onViewAll != null)
                TextButton(
                  key: const Key('penalty-history-view-all'),
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    textStyle: AppTextStyles.labelMedium,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('View all'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          violations.when(
            data: (items) {
              if (items.isEmpty) {
                return const _EmptyPenaltyState();
              }
              final visible = items.take(_maxItems).toList(growable: false);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: AppSpacing.s24,
                        color: AppColors.borderSubtle,
                      ),
                    PenaltyHistoryRow(violation: visible[i]),
                  ],
                  if (items.length > _maxItems) ...[
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      'Showing latest $_maxItems of ${items.length}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.s8),
              child: LinearProgressIndicator(
                color: AppColors.actionPrimary,
                backgroundColor: AppColors.progressTrack,
              ),
            ),
            error: (_, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    'Unable to load penalty history.',
                    style: AppTextStyles.bodyMedium,
                  ),
                ),
                if (onRetry != null)
                  TextButton(
                    key: const Key('penalty-history-retry'),
                    onPressed: onRetry,
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPenaltyState extends StatelessWidget {
  const _EmptyPenaltyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceStatus,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No penalty points yet', style: AppTextStyles.labelLarge),
                const SizedBox(height: 2),
                Text(
                  'Stay within your daily limits or take a break when reminded.',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
