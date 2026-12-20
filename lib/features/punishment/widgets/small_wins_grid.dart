import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/models/punishment_summary.dart';

// Grid dua kali dua yang menampilkan empat ringkasan pencapaian kecil pengguna di halaman Insights.
class SmallWinsGrid extends StatelessWidget {
  const SmallWinsGrid({
    required this.summary,
    this.onTapFocusChallenges,
    this.onTapPenaltyPoints,
    this.onRetry,
    super.key,
  });

  final AsyncValue<PunishmentSummary> summary;
  final VoidCallback? onTapFocusChallenges;
  final VoidCallback? onTapPenaltyPoints;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('small-wins-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your small wins', style: AppTextStyles.titleSection),
        const SizedBox(height: AppSpacing.s12),
        summary.when(
          data: (data) => _SmallWinsCards(
            summary: data,
            onTapFocusChallenges: onTapFocusChallenges,
            onTapPenaltyPoints: onTapPenaltyPoints,
          ),
          loading: () => const _SmallWinsLoading(),
          error: (_, _) => _SmallWinsError(onRetry: onRetry),
        ),
      ],
    );
  }
}

class _SmallWinsCards extends StatelessWidget {
  const _SmallWinsCards({
    required this.summary,
    this.onTapFocusChallenges,
    this.onTapPenaltyPoints,
  });

  final PunishmentSummary summary;
  final VoidCallback? onTapFocusChallenges;
  final VoidCallback? onTapPenaltyPoints;

  @override
  Widget build(BuildContext context) {
    final streakUnit = summary.currentStreakDays == 1 ? 'day' : 'days';
    final hasPenalties = summary.totalPenaltyPoints > 0;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SmallWinTile(
                  key: const Key('small-win-streak'),
                  value: '${summary.currentStreakDays}',
                  unit: ' $streakUnit',
                  title: 'Current streak',
                  subtitle: summary.isTodayClean
                      ? 'Within your daily limit'
                      : 'Reset today · take a break',
                  icon: Icons.local_fire_department_outlined,
                  iconBgColor: AppColors.surfaceStatus,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _SmallWinTile(
                  key: const Key('small-win-breaks'),
                  value: '${summary.successfulBreaksAllTime}',
                  title: 'Successful breaks',
                  subtitle: 'All time · ${summary.successfulBreaksToday} today',
                  icon: Icons.coffee_outlined,
                  iconBgColor: AppColors.surfaceTonal,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SmallWinTile(
                  key: const Key('small-win-focus'),
                  value: '${summary.focusChallengesCompleted}',
                  title: 'Focus challenges',
                  subtitle: 'Completed · all time',
                  icon: Icons.spa_outlined,
                  iconBgColor: AppColors.surfaceTonal,
                  onTap: onTapFocusChallenges,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _SmallWinTile(
                  key: const Key('small-win-penalty'),
                  value: '${summary.totalPenaltyPoints}',
                  title: 'Penalty points',
                  subtitle: 'Total · all time',
                  icon: hasPenalties
                      ? Icons.gpp_maybe_outlined
                      : Icons.verified_user_outlined,
                  iconBgColor: hasPenalties
                      ? AppColors.statusOver.withValues(alpha: 0.14)
                      : AppColors.surfaceStatus,
                  iconColor: hasPenalties
                      ? AppColors.statusOver
                      : AppColors.textPrimary,
                  onTap: onTapPenaltyPoints,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmallWinTile extends StatelessWidget {
  const _SmallWinTile({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBgColor,
    this.unit,
    this.iconColor = AppColors.textPrimary,
    this.onTap,
    super.key,
  });

  final String value;
  final String? unit;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: value, style: AppTextStyles.headlineSmall),
                      if (unit != null)
                        TextSpan(text: unit, style: AppTextStyles.labelLarge),
                    ],
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.labelLarge),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTextStyles.bodySmall),
            ],
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Material(
        color: Colors.transparent,
        child: onTap != null
            ? InkWell(
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: onTap,
                child: content,
              )
            : content,
      ),
    );
  }
}

class _SmallWinsLoading extends StatelessWidget {
  const _SmallWinsLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: const LinearProgressIndicator(
        color: AppColors.actionPrimary,
        backgroundColor: AppColors.progressTrack,
      ),
    );
  }
}

class _SmallWinsError extends StatelessWidget {
  const _SmallWinsError({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Unable to load your progress stats.',
              style: AppTextStyles.bodyMedium,
            ),
          ),
          if (onRetry != null)
            TextButton(
              key: const Key('small-wins-retry'),
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}
