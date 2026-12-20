import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/screens/monitored_apps_screen.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/features/tracking/widgets/today_screen_time_card.dart';
import 'package:scrollless/features/tracking/widgets/usage_permission_banner.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({super.key});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen>
    with WidgetsBindingObserver {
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
      unawaited(ref.read(trackingSummaryProvider.notifier).refresh());
    }
  }

  Future<void> _refresh() {
    return ref.read(trackingSummaryProvider.notifier).refresh();
  }

  void _openMonitoredApps() {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const MonitoredAppsScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(trackingClockProvider)();
    final permission = ref.watch(usagePermissionProvider);
    final summaryAsync = ref.watch(trackingSummaryProvider);
    final greeting = TrackingPalette.greetingForHour(now.hour);
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(now);

    return ColoredBox(
      color: TrackingPalette.background,
      child: RefreshIndicator(
        color: TrackingPalette.navy,
        onRefresh: _refresh,
        child: ListView(
          key: const Key('tracking-screen'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dashboard',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: TrackingPalette.limeText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        greeting,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: TrackingPalette.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 13,
                          color: TrackingPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('open-monitored-apps-icon'),
                  tooltip: 'Monitored Apps',
                  onPressed: _openMonitoredApps,
                  style: IconButton.styleFrom(
                    backgroundColor: TrackingPalette.surface,
                    side: const BorderSide(color: TrackingPalette.border),
                  ),
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: TrackingPalette.navy,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('dashboard-refresh-button'),
                  tooltip: 'Refresh screen time',
                  onPressed: () => unawaited(_refresh()),
                  style: IconButton.styleFrom(
                    backgroundColor: TrackingPalette.surface,
                    side: const BorderSide(color: TrackingPalette.border),
                  ),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: TrackingPalette.navy,
                  ),
                ),
              ],
            ),
            if (AppConfig.demoMode) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: TrackingPalette.limeSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'Demo mode aktif',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: TrackingPalette.limeText,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            UsagePermissionBanner(
              permission: permission,
              onRequestPermission: () => unawaited(
                ref.read(usagePermissionProvider.notifier).request(),
              ),
              onRefreshPermission: () => unawaited(_refresh()),
            ),
            const SizedBox(height: 22),
            summaryAsync.when(
              loading: () => const _SummaryLoadingCard(),
              error: (error, stackTrace) =>
                  _SummaryErrorCard(onRetry: () => unawaited(_refresh())),
              data: (summary) {
                if (summary.apps.isEmpty) {
                  return const _SummaryEmptyCard();
                }
                return Column(
                  children: [
                    TodayScreenTimeCard(
                      summary: summary,
                      onAppTap: (_) => _openMonitoredApps(),
                    ),
                    const SizedBox(height: 16),
                    _MonitoredAppsEntryCard(
                      activeCount: summary.activeAppCount,
                      totalCount: summary.apps.length,
                      onTap: _openMonitoredApps,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLoadingCard extends StatelessWidget {
  const _SummaryLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TrackingPalette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TrackingPalette.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Today's screen time",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: TrackingPalette.navy,
            ),
          ),
          SizedBox(height: 12),
          LinearProgressIndicator(
            minHeight: 6,
            backgroundColor: TrackingPalette.track,
            color: TrackingPalette.limeStrong,
          ),
        ],
      ),
    );
  }
}

class _SummaryErrorCard extends StatelessWidget {
  const _SummaryErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tracking-summary-error-card'),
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
            'Data screen time gagal dimuat',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: TrackingPalette.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tarik ke bawah atau tekan Coba lagi untuk memuat ulang.',
            style: TextStyle(fontSize: 13, color: TrackingPalette.muted),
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

class _SummaryEmptyCard extends StatelessWidget {
  const _SummaryEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tracking-summary-empty-card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TrackingPalette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TrackingPalette.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Belum ada aplikasi dipantau',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: TrackingPalette.navy,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tambahkan aplikasi untuk mulai memantau durasi harian.',
            style: TextStyle(fontSize: 13, color: TrackingPalette.muted),
          ),
        ],
      ),
    );
  }
}

class _MonitoredAppsEntryCard extends StatelessWidget {
  const _MonitoredAppsEntryCard({
    required this.activeCount,
    required this.totalCount,
    required this.onTap,
  });

  final int activeCount;
  final int totalCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TrackingPalette.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        key: const Key('open-monitored-apps-card'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: TrackingPalette.border),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 50,
                height: 36,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      top: 3,
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          color: TrackingPalette.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const TrackedAppLogo(
                          packageName: 'com.instagram.android',
                          appName: 'Instagram',
                          size: 28,
                          borderRadius: 8,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      top: 3,
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          color: TrackingPalette.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const TrackedAppLogo(
                          packageName: 'com.zhiliaoapp.musically',
                          appName: 'TikTok',
                          size: 28,
                          borderRadius: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Monitored Apps',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: TrackingPalette.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Instagram & TikTok · $activeCount of $totalCount actively tracked',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: TrackingPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: TrackingPalette.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
