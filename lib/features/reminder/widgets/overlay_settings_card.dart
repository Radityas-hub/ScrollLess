import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/services/overlay_monitor.dart';
import 'package:scrollless/shared/widgets/section_card.dart';

// Kartu pengaturan overlay di halaman Pengaturan yang mencakup status izin, sakelar pemantau, dan panduan khusus perangkat MIUI.
class OverlaySettingsCard extends StatefulWidget {
  const OverlaySettingsCard({super.key});

  @override
  State<OverlaySettingsCard> createState() => _OverlaySettingsCardState();
}

class _OverlaySettingsCardState extends State<OverlaySettingsCard>
    with WidgetsBindingObserver {
  bool _canDraw = false;
  bool _enabled = false;
  bool _pendingEnable = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResumed();
  }

  Future<void> _refresh() async {
    final monitor = OverlayMonitor.instance;
    final canDraw = await monitor.canDrawOverlays();
    final enabled = await monitor.isEnabled();
    if (!mounted) return;
    setState(() {
      _canDraw = canDraw;
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _onResumed() async {
    final monitor = OverlayMonitor.instance;
    final canDraw = await monitor.canDrawOverlays();
    if (canDraw && _pendingEnable) {
      _pendingEnable = false;
      await monitor.setEnabled(true);
    } else if (canDraw && _enabled) {
      await monitor.startIfEnabled();
    }
    await _refresh();
  }

  Future<void> _toggle(bool value) async {
    final monitor = OverlayMonitor.instance;
    if (value) {
      if (!_canDraw) {
        _pendingEnable = true;
        await monitor.openOverlaySettings();
        return;
      }
      await monitor.setEnabled(true);
      if (!mounted) return;
      setState(() => _enabled = true);
    } else {
      await monitor.setEnabled(false);
      if (!mounted) return;
      setState(() => _enabled = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _enabled && !_canDraw
        ? 'Izin overlay diperlukan'
        : (_enabled ? 'Overlay aktif' : 'Overlay nonaktif');

    return SectionCard(
      title: 'Overlay batas waktu',
      subtitle: 'Tampilkan dialog over-limit di atas aplikasi lain saat limit tercapai.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      _canDraw
                          ? 'Izin "Display over other apps" diberikan.'
                          : 'Izin overlay belum diberikan.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              Switch(
                value: _enabled && _canDraw,
                onChanged: _loading ? null : (value) => _toggle(value),
              ),
            ],
          ),
          if (!_canDraw) ...[
            const SizedBox(height: AppSpacing.s12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: () async {
                  _pendingEnable = true;
                  await OverlayMonitor.instance.openOverlaySettings();
                },
                child: const Text('Izinkan overlay'),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          Text('Panduan MIUI/POCO:', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.s4),
          Text(
            '1. Settings → Apps → Manage apps → ScrollLess → Autostart: aktif.\n'
            '2. Izinkan "Display pop-up windows while running in background".\n'
            '3. Battery saver → No restrictions.\n'
            '4. Display over other apps: izinkan.',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => OverlayMonitor.instance.openAppSettings(),
              child: const Text('Buka App Info'),
            ),
          ),
        ],
      ),
    );
  }
}
