import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/widgets/overlay_settings_card.dart';
import 'package:scrollless/shared/widgets/section_card.dart';

// Halaman pengaturan ini dibuka dari tombol di pojok kanan atas halaman Home.
// Isinya meliputi sakelar overlay, status izin notifikasi, dan informasi jadwal pemeriksaan latar belakang.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifPermission = ref.watch(notificationPermissionProvider);
    final notifGranted = notifPermission.value ?? false;

    return Scaffold(
      backgroundColor: AppColors.backgroundDefault,
      appBar: AppBar(
        title: Text('Pengaturan', style: AppTextStyles.titleSection),
      ),
      body: ListView(
        key: const Key('settings-screen'),
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          const OverlaySettingsCard(),
          const SizedBox(height: AppSpacing.s16),
          SectionCard(
            title: 'Izin notifikasi',
            subtitle: 'Wajib aktif pada Android 13+ agar pengingat muncul.',
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    notifGranted
                        ? 'Notifikasi aktif'
                        : 'Aktifkan agar peringatan dapat muncul',
                    style: AppTextStyles.bodyMedium,
                  ),
                ),
                FilledButton.tonal(
                  onPressed: notifGranted
                      ? null
                      : () => unawaited(
                          ref
                              .read(notificationPermissionProvider.notifier)
                              .request(),
                        ),
                  child: Text(notifGranted ? 'Aktif' : 'Izinkan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          const SectionCard(
            title: 'Pemeriksaan background',
            subtitle:
                'WorkManager berjalan secara eventual, bukan tepat waktu.',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.schedule, color: AppColors.textPrimary),
              title: Text(
                'Interval minimum Android',
                style: AppTextStyles.titleMedium,
              ),
              trailing: Text('15 menit', style: AppTextStyles.labelLarge),
            ),
          ),
        ],
      ),
    );
  }
}
