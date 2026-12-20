import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/screens/set_daily_limit_screen.dart';
import 'package:scrollless/features/tracking/widgets/monitored_app_card.dart';
import 'package:scrollless/shared/assets.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

// Halaman Monitored Apps untuk tab kedua yang menampilkan daftar aplikasi yang sedang dipantau.
// Layar ini bisa dipasang langsung sebagai tab maupun dibuka terpisah lewat Navigator.
class MonitoredAppsScreen extends ConsumerStatefulWidget {
  const MonitoredAppsScreen({
    this.showAppBar = true,
    this.onEditLimit,
    super.key,
  });

  final bool showAppBar;
  final ValueChanged<AppTrackingStatus>? onEditLimit;

  @override
  ConsumerState<MonitoredAppsScreen> createState() =>
      _MonitoredAppsScreenState();
}

class _MonitoredAppsScreenState extends ConsumerState<MonitoredAppsScreen> {
  final Set<String> _updatingPackages = <String>{};

  Future<void> _refresh() {
    return ref.read(trackingSummaryProvider.notifier).refresh();
  }

  Future<void> _handleToggle(AppTrackingStatus app, bool enabled) async {
    setState(() => _updatingPackages.add(app.packageName));
    try {
      await ref
          .read(limitRulesProvider.notifier)
          .setTrackingEnabled(packageName: app.packageName, enabled: enabled);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui status ${app.appName}.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _updatingPackages.remove(app.packageName));
      }
    }
  }

  void _handleEditLimit(AppTrackingStatus app) {
    final callback = widget.onEditLimit;
    if (callback != null) {
      callback(app);
      return;
    }
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SetDailyLimitScreen(
            appName: app.appName,
            packageName: app.packageName,
            limitMinutes: app.dailyLimitMinutes,
          ),
        ),
      ),
    );
  }

  // Untuk tahap awal ini kita fokus memantau Instagram dan TikTok terlebih dahulu,
  // jadi lembaran ini membantu pengguna menyalakan kembali aplikasi yang sempat dijeda.
  void _showAddAppSheet(DailyTrackingSummary summary) {
    final pausedApps = summary.apps
        .where((app) => !app.enabled)
        .toList(growable: false);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.backgroundDefault,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Supported Apps', style: AppTextStyles.titleLarge),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  pausedApps.isEmpty
                      ? 'ScrollLess MVP monitors Instagram and TikTok. Both are already active.'
                      : 'Re-enable a paused app below to resume daily tracking.',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.s16),
                for (final app in summary.apps) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.s12),
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDefault,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      boxShadow: AppShadows.cardSubtle,
                    ),
                    child: Row(
                      children: [
                        TrackedAppLogo(
                          packageName: app.packageName,
                          appName: app.appName,
                          size: 36,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.appName,
                                style: AppTextStyles.titleMedium,
                              ),
                              Text(
                                app.enabled ? 'Already tracked' : 'Paused',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (!app.enabled)
                          FilledButton(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              unawaited(_handleToggle(app, true));
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.actionPrimary,
                              foregroundColor: AppColors.textPrimary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                            child: const Text('Enable'),
                          )
                        else
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.textPrimary,
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(trackingSummaryProvider);

    final body = ColoredBox(
      color: AppColors.backgroundDefault,
      child: RefreshIndicator(
        color: AppColors.textPrimary,
        backgroundColor: AppColors.actionPrimary,
        onRefresh: _refresh,
        child: ListView(
          key: const Key('monitored-apps-screen'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            widget.showAppBar ? AppSpacing.s8 : AppSpacing.s16,
            AppSpacing.gutter,
            AppSpacing.s24,
          ),
          children: [
            if (!widget.showAppBar) ...[
              const Text('Monitored Apps', style: AppTextStyles.headlineSmall),
              const SizedBox(height: 6),
            ],
            const Text(
              'A little awareness. Healthier habits.',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 20),
            summaryAsync.when(
              loading: () => const _MonitoredLoadingState(),
              error: (error, stackTrace) =>
                  _MonitoredErrorState(onRetry: () => unawaited(_refresh())),
              data: (summary) {
                if (summary.apps.isEmpty) {
                  return const _MonitoredEmptyState();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Your apps',
                          style: AppTextStyles.titleSection,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: summary.activeAppCount > 0
                                    ? AppColors.actionPrimary
                                    : AppColors.textSecondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${summary.activeAppCount} actively tracked',
                              key: const Key('actively-tracked-label'),
                              style: const TextStyle(
                                fontFamily: AppTextStyles.font,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < summary.apps.length; i++) ...[
                      MonitoredAppCard(
                        app: summary.apps[i],
                        isUpdating: _updatingPackages.contains(
                          summary.apps[i].packageName,
                        ),
                        onToggleEnabled: (enabled) =>
                            unawaited(_handleToggle(summary.apps[i], enabled)),
                        onEditLimit: () => _handleEditLimit(summary.apps[i]),
                      ),
                      if (i < summary.apps.length - 1)
                        const SizedBox(height: AppSpacing.s16),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const Key('add-app-button'),
                      onPressed: () => _showAddAppSheet(summary),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add App'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        backgroundColor: AppColors.actionPrimary,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _SmallLimitsBanner(),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundDefault,
      appBar: AppBar(
        title: const Text('Monitored Apps', style: AppTextStyles.titleLarge),
      ),
      body: SafeArea(child: body),
    );
  }
}

class _SmallLimitsBanner extends StatelessWidget {
  const _SmallLimitsBanner();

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
        children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 4, 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Small limits. Big wins.',
                    style: TextStyle(
                      fontFamily: AppTextStyles.font,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Choose limits that feel right for you.',
                    style: TextStyle(
                      fontFamily: AppTextStyles.font,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 114,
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

class _MonitoredLoadingState extends StatelessWidget {
  const _MonitoredLoadingState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: const LinearProgressIndicator(
        minHeight: 6,
        backgroundColor: AppColors.progressTrack,
        color: AppColors.actionPrimary,
      ),
    );
  }
}

class _MonitoredErrorState extends StatelessWidget {
  const _MonitoredErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar aplikasi gagal dimuat',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.textPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

class _MonitoredEmptyState extends StatelessWidget {
  const _MonitoredEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: const Text(
        'Belum ada aplikasi dalam daftar pemantauan.',
        style: AppTextStyles.bodyMedium,
      ),
    );
  }
}
