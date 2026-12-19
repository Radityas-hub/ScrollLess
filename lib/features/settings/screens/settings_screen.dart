import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/overlay_settings_card.dart';

/// Halaman Pengaturan, dibuka dari ikon setting di AppBar Home.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pengaturan', style: AppTextStyles.titleSection),
      ),
      body: ListView(
        key: const Key('settings-screen'),
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: const [OverlaySettingsCard()],
      ),
    );
  }
}
