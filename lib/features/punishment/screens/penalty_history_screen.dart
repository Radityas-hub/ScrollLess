import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/screens/focus_challenge_screen.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';
import 'package:scrollless/features/punishment/widgets/penalty_history_card.dart';
import 'package:scrollless/shared/assets.dart';

// Halaman lengkap riwayat penalti yang menampilkan total poin, penjelasan aturan gamifikasi yang adil,
// dan daftar kronologis seluruh pelanggaran yang pernah tercatat.
class PenaltyHistoryScreen extends ConsumerWidget {
  const PenaltyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final violationsAsync = ref.watch(violationListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Penalty History', style: AppTextStyles.titleSection),
      ),
      body: SafeArea(
        child: ListView(
          key: const Key('penalty-history-screen'),
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            _PenaltySummaryHero(violations: violationsAsync),
            const SizedBox(height: AppSpacing.s16),
            _FairRulesBanner(
              onStartFocus: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FocusChallengeScreen(),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Text('Recorded violations', style: AppTextStyles.titleSection),
            const SizedBox(height: AppSpacing.s12),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: AppColors.surfaceDefault,
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: AppShadows.cardSubtle,
              ),
              child: violationsAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.s12,
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 36,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(height: AppSpacing.s8),
                          Text(
                            'Clean record!',
                            style: AppTextStyles.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                            'No confirmed violations recorded yet. Keep pausing mindfully.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: AppSpacing.s24,
                            color: AppColors.borderSubtle,
                          ),
                        PenaltyHistoryRow(violation: items[i]),
                      ],
                    ],
                  );
                },
                loading: () => const LinearProgressIndicator(
                  color: AppColors.actionPrimary,
                  backgroundColor: AppColors.progressTrack,
                ),
                error: (_, _) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Unable to read penalty history from local storage.',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(violationListProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PenaltySummaryHero extends StatelessWidget {
  const _PenaltySummaryHero({required this.violations});

  final AsyncValue<List<Violation>> violations;

  @override
  Widget build(BuildContext context) {
    final items = violations.value ?? const <Violation>[];
    final totalPoints = PenaltyService.totalPoints(items);
    final isClean = totalPoints == 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s4,
                  ),
                  decoration: BoxDecoration(
                    color: isClean
                        ? AppColors.surfaceStatus
                        : AppColors.statusOver.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    isClean ? 'Clean record' : '${items.length} violations',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isClean
                          ? AppColors.textPrimary
                          : AppColors.statusOver,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$totalPoints',
                        style: AppTextStyles.headlineMedium,
                      ),
                      const TextSpan(
                        text: ' penalty points',
                        style: AppTextStyles.labelLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  isClean
                      ? 'Great restraint — zero penalty points so far.'
                      : 'Each confirmed continue-over-limit adds +${PenaltyService.pointsPerViolation} pts.',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Image.asset(
            isClean ? AppAssets.mascotMain : AppAssets.mascotBreak,
            width: 76,
            height: 76,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _FairRulesBanner extends StatelessWidget {
  const _FairRulesBanner({required this.onStartFocus});

  final VoidCallback onStartFocus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceTonal,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How penalty points work', style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Your first limit alert is always a gentle reminder. Choosing '
            '"Continue Anyway" adds +${PenaltyService.pointsPerViolation} '
            'penalty points once per milestone without endless duplicate '
            'penalties. Take a short Focus Challenge to reset your habit.',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s12),
          FilledButton.icon(
            key: const Key('penalty-screen-start-focus'),
            onPressed: onStartFocus,
            icon: const Icon(Icons.spa_outlined, size: 18),
            label: const Text('Start Focus Challenge'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              minimumSize: const Size(0, 44),
              textStyle: AppTextStyles.labelLarge,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
