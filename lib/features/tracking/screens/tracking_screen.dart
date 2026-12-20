import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/home/providers/navigation_provider.dart';
import 'package:scrollless/features/punishment/models/punishment_summary.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/screens/focus_challenge_screen.dart';
import 'package:scrollless/features/settings/screens/settings_screen.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/screens/set_daily_limit_screen.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/features/tracking/widgets/today_screen_time_card.dart';
import 'package:scrollless/features/tracking/widgets/usage_permission_banner.dart';

// Halaman utama Home Dashboard yang menjadi tab pertama aplikasi.
// Di sini kita menampilkan sapaan harian, banner izin akses atau maskot, ring durasi layar,
// kartu aplikasi, tombol Focus Challenge, dan ringkasan statistik harian dari modul Punishment.
class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({this.onStartFocusChallenge, super.key});

  // Callback ini dipakai oleh HomeScreen supaya tombol Focus Challenge langsung pindah ke tab Focus.
  final VoidCallback? onStartFocusChallenge;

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
    // Setiap kali pengguna kembali dari pengaturan Android atau selesai membuka Instagram dan TikTok,
    // kita langsung memuat ulang datanya supaya angka di layar selalu mengikuti kondisi terbaru.
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    await ref.read(trackingSummaryProvider.notifier).refresh();
    ref.invalidate(punishmentSummaryProvider);
  }

  void _openSettings() {
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
    );
  }

  void _openAppLimit(AppTrackingStatus app) {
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

  void _openFocusChallenge() {
    final callback = widget.onStartFocusChallenge;
    if (callback != null) {
      callback();
      return;
    }
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const FocusChallengeScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(trackingClockProvider)();
    final permission = ref.watch(usagePermissionProvider);
    final summaryAsync = ref.watch(trackingSummaryProvider);
    final punishmentAsync = ref.watch(punishmentSummaryProvider);
    final greeting = TrackingPalette.greetingForHour(now.hour);
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(now);

    return ColoredBox(
      color: AppColors.backgroundDefault,
      child: RefreshIndicator(
        color: AppColors.textPrimary,
        backgroundColor: AppColors.actionPrimary,
        onRefresh: _refresh,
        child: ListView(
          key: const Key('tracking-screen'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            AppSpacing.s16,
            AppSpacing.gutter,
            AppSpacing.s24,
          ),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.7,
                          height: 1.23,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(formattedDate, style: AppTextStyles.bodyMedium),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Material(
                  color: AppColors.surfaceDefault,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const Key('settings-button'),
                    customBorder: const CircleBorder(),
                    onTap: _openSettings,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.cardSubtle,
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (AppConfig.demoMode) ...[
              const SizedBox(height: AppSpacing.s12),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceStatus,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: const Text(
                    'Demo mode aktif',
                    style: AppTextStyles.labelMedium,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s16),
            UsagePermissionBanner(
              permission: permission,
              onRequestPermission: () => unawaited(
                ref.read(usagePermissionProvider.notifier).request(),
              ),
              onRefreshPermission: () => unawaited(_refresh()),
            ),
            const SizedBox(height: AppSpacing.s16),
            summaryAsync.when(
              loading: () => const _SummaryLoadingCard(),
              error: (error, stackTrace) =>
                  _SummaryErrorCard(onRetry: () => unawaited(_refresh())),
              data: (summary) {
                if (summary.apps.isEmpty) {
                  return const _SummaryEmptyCard();
                }
                return TodayScreenTimeCard(
                  summary: summary,
                  onAppTap: _openAppLimit,
                );
              },
            ),
            const SizedBox(height: AppSpacing.s16),
            FilledButton.icon(
              key: const Key('home-start-focus-button'),
              onPressed: _openFocusChallenge,
              icon: const Icon(Icons.spa_outlined, size: 21),
              label: const Text('Start Focus Challenge'),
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
            const SizedBox(height: AppSpacing.s16),
            _DailyMiniStatsCard(
              summary: punishmentAsync.value,
              onTapInsights: () =>
                  ref.read(navigationIndexProvider.notifier).select(3),
            ),
          ],
        ),
      ),
    );
  }
}

// Baris ringkasan statistik di bagian bawah Home yang mengambil data langsung dari punishmentSummaryProvider.
class _DailyMiniStatsCard extends StatelessWidget {
  const _DailyMiniStatsCard({this.summary, this.onTapInsights});

  final PunishmentSummary? summary;
  final VoidCallback? onTapInsights;

  @override
  Widget build(BuildContext context) {
    final streakDays = summary?.currentStreakDays ?? 0;
    final streakLabel = streakDays == 1 ? '1 day' : '$streakDays days';
    final penaltyPoints = summary?.totalPenaltyPoints ?? 0;
    final breaksToday = summary?.successfulBreaksToday ?? 0;

    return Material(
      color: AppColors.surfaceStatus,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        key: const Key('home-daily-mini-stats'),
        onTap: onTapInsights,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          height: 74,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: _MiniStatColumn(
                  icon: Icons.local_fire_department_outlined,
                  value: streakLabel,
                  label: 'Current streak',
                ),
              ),
              Container(width: 1, height: 30, color: AppColors.borderDefault),
              Expanded(
                child: _MiniStatColumn(
                  icon: Icons.verified_user_outlined,
                  value: '$penaltyPoints',
                  label: 'Penalty points',
                ),
              ),
              Container(width: 1, height: 30, color: AppColors.borderDefault),
              Expanded(
                child: _MiniStatColumn(
                  icon: Icons.coffee_outlined,
                  value: '$breaksToday',
                  label: 'Breaks today',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatColumn extends StatelessWidget {
  const _MiniStatColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: AppColors.textPrimary),
                const SizedBox(width: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.font,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTextStyles.font,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLoadingCard extends StatelessWidget {
  const _SummaryLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Today's screen time", style: AppTextStyles.titleMedium),
          SizedBox(height: 12),
          LinearProgressIndicator(
            minHeight: 6,
            backgroundColor: AppColors.progressTrack,
            color: AppColors.actionPrimary,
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
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Data screen time gagal dimuat',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: 6),
          const Text(
            'Tarik ke bawah atau tekan Coba lagi untuk memuat ulang.',
            style: AppTextStyles.bodySmall,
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

class _SummaryEmptyCard extends StatelessWidget {
  const _SummaryEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tracking-summary-empty-card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Belum ada aplikasi dipantau', style: AppTextStyles.titleMedium),
          SizedBox(height: 6),
          Text(
            'Tambahkan aplikasi untuk mulai memantau durasi harian.',
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}
