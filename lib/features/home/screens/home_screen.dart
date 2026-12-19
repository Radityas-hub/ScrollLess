import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/home/providers/navigation_provider.dart';
import 'package:scrollless/features/punishment/screens/progress_screen.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/screens/reminder_screen.dart';
import 'package:scrollless/features/reminder/services/reminder_dialog_trigger.dart';
import 'package:scrollless/features/reminder/widgets/limit_reached_dialog.dart';
import 'package:scrollless/features/settings/screens/settings_screen.dart';
import 'package:scrollless/features/tracking/screens/tracking_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  static const _screens = <Widget>[
    TrackingScreen(),
    ReminderScreen(),
    ProgressScreen(),
  ];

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
    ref.read(navigationIndexProvider.notifier).select(1);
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
    final selectedIndex = ref.watch(navigationIndexProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ScrollLess'),
        actions: [
          IconButton(
            key: const Key('settings-button'),
            tooltip: 'Pengaturan',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(index: selectedIndex, children: _screens),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: ref
            .read(navigationIndexProvider.notifier)
            .select,
        destinations: const [
          NavigationDestination(
            key: Key('tracking-tab'),
            icon: Icon(Icons.query_stats_outlined),
            selectedIcon: Icon(Icons.query_stats),
            label: 'Tracking',
          ),
          NavigationDestination(
            key: Key('reminder-tab'),
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Reminder',
          ),
          NavigationDestination(
            key: Key('progress-tab'),
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Progress',
          ),
        ],
      ),
    );
  }
}
