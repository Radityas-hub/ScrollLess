import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/screens/set_daily_limit_screen.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/features/tracking/widgets/monitored_app_card.dart';
import 'package:scrollless/features/tracking/widgets/tracking_mascot.dart';

class MonitoredAppsScreen extends ConsumerStatefulWidget {
  const MonitoredAppsScreen({this.onEditLimit, super.key});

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

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(trackingSummaryProvider);

    return Scaffold(
      backgroundColor: TrackingPalette.background,
      appBar: AppBar(
        backgroundColor: TrackingPalette.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: TrackingPalette.navy,
        elevation: 0,
        title: const Text(
          'Monitored Apps',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: TrackingPalette.navy,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: TrackingPalette.navy,
          onRefresh: _refresh,
          child: ListView(
            key: const Key('monitored-apps-screen'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const Text(
                'A little awareness. Healthier habits.',
                style: TextStyle(fontSize: 14, color: TrackingPalette.muted),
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
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: TrackingPalette.navy,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: summary.activeAppCount > 0
                                      ? TrackingPalette.limeStrong
                                      : TrackingPalette.muted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${summary.activeAppCount} actively tracked',
                                key: const Key('actively-tracked-label'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: TrackingPalette.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < summary.apps.length; i++) ...[
                        MonitoredAppCard(
                          app: summary.apps[i],
                          isUpdating: _updatingPackages.contains(
                            summary.apps[i].packageName,
                          ),
                          onToggleEnabled: (enabled) => unawaited(
                            _handleToggle(summary.apps[i], enabled),
                          ),
                          onEditLimit: () => _handleEditLimit(summary.apps[i]),
                        ),
                        if (i < summary.apps.length - 1)
                          const SizedBox(height: 14),
                      ],
                      const SizedBox(height: 20),
                      const _SmallLimitsBanner(),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallLimitsBanner extends StatelessWidget {
  const _SmallLimitsBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TrackingPalette.bannerTint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Small limits. Big wins.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: TrackingPalette.navy,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Choose limits that feel right for you.',
                  style: TextStyle(fontSize: 13, color: TrackingPalette.muted),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          TrackingMascot(size: 62),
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
        color: TrackingPalette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TrackingPalette.border),
      ),
      child: const LinearProgressIndicator(
        minHeight: 6,
        backgroundColor: TrackingPalette.track,
        color: TrackingPalette.limeStrong,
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
        color: TrackingPalette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TrackingPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar aplikasi gagal dimuat',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: TrackingPalette.navy,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: TrackingPalette.navy,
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
        color: TrackingPalette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TrackingPalette.border),
      ),
      child: const Text(
        'Belum ada aplikasi dalam daftar pemantauan.',
        style: TextStyle(fontSize: 13.5, color: TrackingPalette.muted),
      ),
    );
  }
}
