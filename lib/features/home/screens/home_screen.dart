import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/home/providers/navigation_provider.dart';
import 'package:scrollless/features/punishment/screens/progress_screen.dart';
import 'package:scrollless/features/reminder/screens/reminder_screen.dart';
import 'package:scrollless/features/tracking/screens/tracking_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _screens = <Widget>[
    TrackingScreen(),
    ReminderScreen(),
    ProgressScreen(),
  ];

  @override
  void initState() {
    super.initState();
    NotificationService.instance.tappedPayload.addListener(
      _handleNotificationTap,
    );
    // Payload dari cold start sudah terisi sebelum widget dibangun.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _handleNotificationTap(),
    );
  }

  void _handleNotificationTap() {
    final payload = NotificationService.instance.tappedPayload.value;
    if (payload == null) return;

    // Kosongkan agar tap yang sama tidak memindahkan tab berulang kali.
    NotificationService.instance.tappedPayload.value = null;
    ref.read(navigationIndexProvider.notifier).select(1);
  }

  @override
  void dispose() {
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
            tooltip: 'Pengaturan',
            onPressed: () {},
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
