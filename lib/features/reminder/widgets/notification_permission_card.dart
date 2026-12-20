import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/shared/widgets/permission_card.dart';

/// Kartu izin notifikasi untuk layar onboarding (R7).
///
/// Hanya meminta/menampilkan status izin; tidak menyentuh evaluasi limit,
/// history, atau penalty. Setelah permintaan gagal, tombol berubah menjadi
/// "Open Settings" agar tidak menjadi jalan buntu saat izin ditolak permanen.
class NotificationPermissionCard extends ConsumerStatefulWidget {
  const NotificationPermissionCard({super.key});

  @override
  ConsumerState<NotificationPermissionCard> createState() =>
      _NotificationPermissionCardState();
}

class _NotificationPermissionCardState
    extends ConsumerState<NotificationPermissionCard> {
  bool _requestAttempted = false;

  Future<void> _enable() async {
    await ref.read(notificationPermissionProvider.notifier).request();
    if (!mounted) return;

    final granted = ref.read(notificationPermissionProvider).value ?? false;
    if (!granted) {
      setState(() => _requestAttempted = true);
    }
  }

  Future<void> _openSettings() {
    return ref
        .read(notificationSettingsOpenerProvider)
        .openNotificationSettings();
  }

  @override
  Widget build(BuildContext context) {
    final permission = ref.watch(notificationPermissionProvider);
    final granted = permission.value ?? false;
    final needsSettings = _requestAttempted && !granted;

    return PermissionCard(
      key: const Key('notification-permission-card'),
      icon: Icons.notifications_none_rounded,
      title: 'Notification Permission',
      description:
          'Get gentle reminders when it’s time to take a break from scrolling.',
      granted: granted,
      busy: permission.isLoading,
      enableLabel: needsSettings ? 'Open Settings' : 'Enable',
      deniedLabel: needsSettings ? 'Denied' : 'Not enabled',
      iconBackgroundColor: AppColors.surfaceTonal,
      onPressed: needsSettings ? _openSettings : _enable,
    );
  }
}
