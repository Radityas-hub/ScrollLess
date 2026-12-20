import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/home/providers/navigation_provider.dart';
import 'package:scrollless/features/punishment/screens/focus_challenge_screen.dart';
import 'package:scrollless/features/punishment/screens/progress_screen.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/services/reminder_dialog_trigger.dart';
import 'package:scrollless/features/reminder/widgets/limit_reached_dialog.dart';
import 'package:scrollless/features/tracking/screens/monitored_apps_screen.dart';
import 'package:scrollless/features/tracking/screens/tracking_screen.dart';

// Shell navigasi utama 4 tab (Home, Apps, Focus, Insights).
// Juga mendengarkan tap notifikasi & dialog over-limit saat aplikasi kembali aktif.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  bool _checkingLimitDialog = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.tappedPayload.addListener(
      _handleNotificationTap,
    );
    // Payload dari cold start sudah terisi sebelum widget dibangun.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _handleNotificationTap(),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybeShowLimitDialog(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Segarkan history bila record/outcome ditulis saat app di background
      // (WorkManager atau overlay #20).
      ref.invalidate(historyListProvider);
      _maybeShowLimitDialog();
    }
  }

  void _handleNotificationTap() {
    final payload = NotificationService.instance.tappedPayload.value;
    if (payload == null) return;

    // Kosongkan agar tap yang sama tidak memindahkan tab berulang kali.
    NotificationService.instance.tappedPayload.value = null;
    // Pindah ke tab Insights (index 3) yang menampilkan Reminder History.
    ref.read(navigationIndexProvider.notifier).select(3);
  }

  Future<void> _maybeShowLimitDialog() async {
    if (_checkingLimitDialog) return;
    _checkingLimitDialog = true;

    try {
      final store = await ref.read(reminderHistoryStoreProvider.future);
      final record = pendingOutcomeRecord(
        records: store.listDesc(),
        now: DateTime.now(),
      );
      if (record == null || !mounted) return;

      final recorder = ref.read(reminderOutcomeRecorderProvider);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => LimitReachedDialog(
          appName: _appName(record.packageName),
          usageMinutes: record.usageMinutes,
          limitMinutes: record.limitMinutes,
          onTakeBreak: () async {
            await recorder.record(
              recordId: record.id,
              packageName: record.packageName,
              outcome: ReminderOutcome.takenBreak,
            );
          },
          onContinue: () async {
            await recorder.record(
              recordId: record.id,
              packageName: record.packageName,
              outcome: ReminderOutcome.continued,
            );
          },
        ),
      );
    } catch (_) {
      // Hive belum siap (mis. widget test) — abaikan.
    } finally {
      _checkingLimitDialog = false;
    }
  }

  String _appName(String packageName) {
    for (final app in supportedApps) {
      if (app.packageName == packageName) return app.name;
    }
    return packageName;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.tappedPayload.removeListener(
      _handleNotificationTap,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = ref.watch(navigationIndexProvider).clamp(0, 3);

    final screens = <Widget>[
      TrackingScreen(
        onStartFocusChallenge: () =>
            ref.read(navigationIndexProvider.notifier).select(2),
      ),
      const MonitoredAppsScreen(showAppBar: false),
      const FocusChallengeScreen(showAppBar: false),
      const ProgressScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundDefault,
      body: SafeArea(
        child: IndexedStack(index: selectedIndex, children: screens),
      ),
      bottomNavigationBar: _BottomNavBar(
        selectedIndex: selectedIndex,
        onSelected: ref.read(navigationIndexProvider.notifier).select,
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = <({Key key, IconData icon, String label})>[
      (key: Key('home-tab'), icon: Icons.home_outlined, label: 'Home'),
      (key: Key('apps-tab'), icon: Icons.grid_view_rounded, label: 'Apps'),
      (key: Key('focus-tab'), icon: Icons.timer_outlined, label: 'Focus'),
      (
        key: Key('insights-tab'),
        icon: Icons.bar_chart_rounded,
        label: 'Insights',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceDefault,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      key: items[i].key,
                      onTap: () => onSelected(i),
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 60,
                            height: 32,
                            decoration: BoxDecoration(
                              color: selectedIndex == i
                                  ? AppColors.actionPrimary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Icon(
                              items[i].icon,
                              size: 21,
                              color: selectedIndex == i
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            items[i].label,
                            style: TextStyle(
                              fontFamily: AppTextStyles.font,
                              fontSize: 12,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                              color: selectedIndex == i
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
