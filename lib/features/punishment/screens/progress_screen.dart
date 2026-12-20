import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/screens/focus_challenge_screen.dart';
import 'package:scrollless/features/punishment/screens/penalty_history_screen.dart';
import 'package:scrollless/features/punishment/services/demo_punishment_service.dart';
import 'package:scrollless/features/punishment/widgets/penalty_history_card.dart';
import 'package:scrollless/features/punishment/widgets/punishment_demo_card.dart';
import 'package:scrollless/features/punishment/widgets/small_wins_grid.dart';
import 'package:scrollless/features/punishment/widgets/weekly_usage_card.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/widgets/reminder_history_card.dart';
import 'package:scrollless/shared/assets.dart';

// Halaman Insights atau Your Progress untuk memantau perkembangan kebiasaan pengguna.
// Di sini kita menampilkan grafik tujuh hari terakhir, grid pencapaian kecil, pintu masuk Focus Challenge,
// riwayat penalti, serta riwayat pengingat dari modul Reminder.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({this.demoModeOverride, super.key});

  // Parameter opsional ini dipakai dalam pengujian widget supaya mode demo bisa diuji secara terpisah.
  final bool? demoModeOverride;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen>
    with WidgetsBindingObserver {
  bool get _isDemoMode => widget.demoModeOverride ?? AppConfig.demoMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  Future<void> _refreshAll() async {
    ref.invalidate(violationListProvider);
    ref.invalidate(focusChallengeListProvider);
    ref.invalidate(weeklyUsageProvider);
    ref.invalidate(punishmentSummaryProvider);
    ref.invalidate(historyListProvider);
  }

  void _openFocusChallenge() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FocusChallengeScreen()),
    );
  }

  void _openPenaltyHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PenaltyHistoryScreen()),
    );
  }

  Future<DemoPunishmentService> _demoService() async {
    final violationRepo = ref.read(violationRepositoryProvider);
    final focusStore = await ref.read(focusChallengeStoreProvider.future);
    return DemoPunishmentService(
      violationRepository: violationRepo,
      focusStore: focusStore,
    );
  }

  Future<void> _simulateViolation() async {
    final service = await _demoService();
    await service.simulateContinuedViolation(
      now: ref.read(punishmentNowProvider)(),
    );
    await _refreshAll();
  }

  Future<void> _simulateFocus() async {
    final service = await _demoService();
    await service.simulateCompletedFocus(
      now: ref.read(punishmentNowProvider)(),
    );
    await _refreshAll();
  }

  Future<void> _resetDemo() async {
    final service = await _demoService();
    await service.resetDemoData();
    await _refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    final weeklyUsage = ref.watch(weeklyUsageProvider);
    final summary = ref.watch(punishmentSummaryProvider);
    final violations = ref.watch(violationListProvider);

    return RefreshIndicator(
      color: AppColors.textPrimary,
      backgroundColor: AppColors.actionPrimary,
      onRefresh: _refreshAll,
      child: ListView(
        key: const Key('progress-screen'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: AppSpacing.s16,
        ),
        children: [
          Text('Your Progress', style: AppTextStyles.headlineSmall),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Little by little, your habits are changing.',
            style: AppTextStyles.bodyMedium,
          ),
          if (_isDemoMode) ...[
            const SizedBox(height: AppSpacing.s16),
            PunishmentDemoCard(
              onSimulateViolation: _simulateViolation,
              onSimulateFocus: _simulateFocus,
              onResetDemo: _resetDemo,
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          WeeklyUsageCard(
            weeklyUsage: weeklyUsage,
            onRetry: () => ref.invalidate(weeklyUsageProvider),
          ),
          const SizedBox(height: AppSpacing.s24),
          SmallWinsGrid(
            summary: summary,
            onTapFocusChallenges: _openFocusChallenge,
            onTapPenaltyPoints: _openPenaltyHistory,
            onRetry: () {
              ref.invalidate(violationListProvider);
              ref.invalidate(focusChallengeListProvider);
              ref.invalidate(punishmentSummaryProvider);
            },
          ),
          const SizedBox(height: AppSpacing.s16),
          FilledButton.icon(
            key: const Key('progress-start-focus-button'),
            onPressed: _openFocusChallenge,
            icon: const Icon(Icons.spa_outlined, size: 20),
            label: const Text('Start Focus Challenge'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.ctaHeight),
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              textStyle: AppTextStyles.labelLarge,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          PenaltyHistoryCard(
            violations: violations,
            onViewAll: _openPenaltyHistory,
            onRetry: () => ref.invalidate(violationListProvider),
          ),
          const SizedBox(height: AppSpacing.s16),
          const ReminderHistoryCard(),
          const SizedBox(height: AppSpacing.s16),
          const _MotivationBanner(),
        ],
      ),
    );
  }
}

class _MotivationBanner extends StatelessWidget {
  const _MotivationBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 104),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceTonal,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s16,
                0,
                AppSpacing.s16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Small steps. Real progress.',
                    style: AppTextStyles.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'Every mindful pause counts.',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 112,
            height: 104,
            child: Image.asset(
              AppAssets.mascotMain,
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
            ),
          ),
        ],
      ),
    );
  }
}
