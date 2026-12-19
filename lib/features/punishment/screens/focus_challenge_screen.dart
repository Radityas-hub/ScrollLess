import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/providers/focus_challenge_controller.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/widgets/focus_timer_ring.dart';
import 'package:scrollless/shared/assets.dart';

/// Halaman Focus Challenge (timer hitung mundur + aktivitas mindful + riwayat).
///
/// Mendukung mode halaman penuh ([showAppBar] = true, dibuka dari Progress atau
/// tombol CTA) maupun mode tab tersemat ([showAppBar] = false).
class FocusChallengeScreen extends ConsumerWidget {
  const FocusChallengeScreen({this.showAppBar = true, super.key});

  final bool showAppBar;

  String _cueMessage(FocusChallengeStatus status) => switch (status) {
    FocusChallengeStatus.idle =>
      'Pick a short break and let your mind step away from the feed.',
    FocusChallengeStatus.running =>
      'Keep your phone resting aside. Take slow, steady breaths.',
    FocusChallengeStatus.paused =>
      'Challenge paused. Resume whenever you are ready.',
    FocusChallengeStatus.completed =>
      'Small breaks. Big progress. This focus challenge is now recorded.',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(focusChallengeControllerProvider);
    final controller = ref.read(focusChallengeControllerProvider.notifier);
    final sessions = ref.watch(focusChallengeListProvider);

    final presets = <FocusDurationPreset>[
      if (AppConfig.demoMode) demoFocusDurationPreset,
      ...focusDurationPresets,
    ];
    final isLocked =
        state.status == FocusChallengeStatus.running ||
        state.status == FocusChallengeStatus.paused;

    final body = ListView(
      key: const Key('focus-challenge-screen'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        Text('Focus Challenge', style: AppTextStyles.headlineSmall),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Take a mindful pause and reset your attention.',
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.s16),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s24),
          decoration: BoxDecoration(
            color: AppColors.surfaceDefault,
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: AppShadows.cardSubtle,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceTonal,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.spa_outlined,
                                size: 16,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                state.activityLabel,
                                key: const Key('focus-active-activity'),
                                style: AppTextStyles.labelMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          _cueMessage(state.status),
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Image.asset(
                    isLocked ? AppAssets.mascotBreak : AppAssets.mascotMain,
                    width: 64,
                    height: 64,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s24),
              FocusTimerRing(
                formattedTime: state.formattedRemaining,
                progress: state.progress,
                status: state.status,
              ),
              const SizedBox(height: AppSpacing.s24),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: state.status == FocusChallengeStatus.idle
                      ? 0
                      : state.progress,
                  minHeight: 8,
                  color: AppColors.actionPrimary,
                  backgroundColor: AppColors.progressTrack,
                ),
              ),
              if (state.status == FocusChallengeStatus.completed) ...[
                const SizedBox(height: AppSpacing.s16),
                Container(
                  key: const Key('focus-completed-banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceStatus,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.textPrimary,
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          'Challenge completed! Great job taking a real break.',
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (state.saveError != null) ...[
                const SizedBox(height: AppSpacing.s12),
                Text(
                  state.saveError!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.statusOver,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        Text('Choose duration', style: AppTextStyles.titleMedium),
        const SizedBox(height: AppSpacing.s12),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final preset in presets)
              _PresetPill(
                key: Key('focus-preset-${preset.label}'),
                label: preset.label,
                selected: state.totalSeconds == preset.seconds,
                enabled: !isLocked,
                onTap: () => controller.selectDuration(preset.seconds),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        Text('Reset activity', style: AppTextStyles.titleMedium),
        const SizedBox(height: AppSpacing.s12),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final activity in focusActivityOptions)
              _PresetPill(
                key: Key('focus-activity-$activity'),
                label: activity,
                selected: state.activityLabel == activity,
                enabled: true,
                onTap: () => controller.selectActivity(activity),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        _PrimaryActionButton(state: state, controller: controller),
        if (isLocked) ...[
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('focus-reset-button'),
                  onPressed: controller.reset,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.borderDefault),
                    minimumSize: const Size(0, AppSpacing.touchTarget),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    textStyle: AppTextStyles.labelLarge,
                  ),
                  child: const Text('Reset'),
                ),
              ),
              if (AppConfig.demoMode) ...[
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: FilledButton.tonal(
                    key: const Key('focus-demo-complete-button'),
                    onPressed: controller.completeNow,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.surfaceTonal,
                      foregroundColor: AppColors.textPrimary,
                      minimumSize: const Size(0, AppSpacing.touchTarget),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      textStyle: AppTextStyles.labelLarge,
                    ),
                    child: const Text('Finish (Demo)'),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.s24),
        _RecentFocusSessionsCard(sessions: sessions),
      ],
    );

    if (!showAppBar) return body;

    return Scaffold(
      appBar: AppBar(title: Text('Focus', style: AppTextStyles.titleSection)),
      body: SafeArea(child: body),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({required this.state, required this.controller});

  final FocusChallengeState state;
  final FocusChallengeController controller;

  @override
  Widget build(BuildContext context) {
    if (state.status == FocusChallengeStatus.running) {
      return FilledButton.icon(
        key: const Key('focus-primary-button'),
        onPressed: controller.pause,
        icon: const Icon(Icons.pause_rounded, size: 20),
        label: const Text('Pause'),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.ctaHeight),
          backgroundColor: AppColors.textPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: AppTextStyles.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      );
    }

    final (label, icon, onPressed) = switch (state.status) {
      FocusChallengeStatus.idle => (
        'Start Focus Challenge',
        Icons.spa_outlined,
        controller.start,
      ),
      FocusChallengeStatus.paused => (
        'Resume Challenge',
        Icons.play_arrow_rounded,
        controller.resume,
      ),
      FocusChallengeStatus.completed => (
        'Start Another Challenge',
        Icons.refresh_rounded,
        controller.start,
      ),
      FocusChallengeStatus.running => (
        'Pause',
        Icons.pause_rounded,
        controller.pause,
      ),
    };

    return FilledButton.icon(
      key: const Key('focus-primary-button'),
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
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
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? AppColors.actionPrimary
        : (enabled ? AppColors.surfaceDefault : AppColors.actionDisabled);
    final fgColor = enabled ? AppColors.textPrimary : AppColors.textDisabled;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: selected
                ? null
                : Border.all(color: AppColors.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 16, color: fgColor),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: AppTextStyles.labelLarge.copyWith(color: fgColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentFocusSessionsCard extends StatelessWidget {
  const _RecentFocusSessionsCard({required this.sessions});

  final AsyncValue<List<FocusChallengeSession>> sessions;

  static const _maxItems = 5;

  String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    final rem = seconds % 60;
    return rem == 0 ? '$minutes min' : '${minutes}m ${rem}s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('recent-focus-sessions-card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent focus sessions', style: AppTextStyles.titleSection),
          const SizedBox(height: AppSpacing.s8),
          sessions.when(
            data: (items) {
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                  child: Text(
                    'No focus challenges completed yet. Start your first mindful pause above.',
                    style: AppTextStyles.bodyMedium,
                  ),
                );
              }
              final visible = items.take(_maxItems).toList(growable: false);
              return Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: AppSpacing.s24,
                        color: AppColors.borderSubtle,
                      ),
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceStatus,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.spa_outlined,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                visible[i].activityLabel,
                                style: AppTextStyles.labelLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('d MMM yyyy · HH:mm')
                                    .format(visible[i].completedAt),
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: AppSpacing.s4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceTonal,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            _formatDuration(visible[i].durationSeconds),
                            style: AppTextStyles.labelMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
            loading: () => const LinearProgressIndicator(
              color: AppColors.actionPrimary,
              backgroundColor: AppColors.progressTrack,
            ),
            error: (_, _) => Text(
              'Unable to load focus session history.',
              style: AppTextStyles.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
