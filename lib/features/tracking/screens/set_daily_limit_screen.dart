import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/gentle_nudge_card.dart';
import 'package:scrollless/features/reminder/widgets/limit_reached_dialog.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/services/app_usage_tracking_service.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';
import 'package:scrollless/shared/assets.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

// Halaman Set Daily Limit ini menggabungkan pengaturan dan penyimpanan batas harian
// dengan pratinjau kartu GentleNudgeCard, dialog batas waktu, dan notifikasi uji dari modul pengingat.
class SetDailyLimitScreen extends StatefulWidget {
  const SetDailyLimitScreen({
    required this.appName,
    required this.packageName,
    this.limitMinutes = AppUsageTrackingService.defaultDailyLimitMinutes,
    this.onSaveLimit,
    this.onTestNotification,
    super.key,
  });

  final String appName;
  final String packageName;
  final int limitMinutes;

  // Callback ini bersifat opsional untuk pengujian widget supaya tidak wajib membungkus ProviderScope;
  // pada pemakaian normal, penyimpanan langsung diteruskan ke limitRulesProvider.
  final Future<void> Function(int dailyLimitMinutes)? onSaveLimit;

  // Callback ini juga opsional untuk pengujian widget; kalau kosong, tombol uji langsung memanggil NotificationService.
  final Future<void> Function()? onTestNotification;

  @override
  State<SetDailyLimitScreen> createState() => _SetDailyLimitScreenState();
}

class _SetDailyLimitScreenState extends State<SetDailyLimitScreen> {
  static const List<int> _presets = <int>[15, 30, 45, 60, 120];

  late int _selectedMinutes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedMinutes = widget.limitMinutes.clamp(
      AppUsageTrackingService.minDailyLimitMinutes,
      AppUsageTrackingService.maxDailyLimitMinutes,
    );
  }

  void _updateMinutes(int value) {
    final clamped = value.clamp(
      AppUsageTrackingService.minDailyLimitMinutes,
      AppUsageTrackingService.maxDailyLimitMinutes,
    );
    if (clamped == _selectedMinutes) return;
    setState(() => _selectedMinutes = clamped);
  }

  String _presetLabel(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    return rem == 0 ? '${hours}h' : '${hours}h ${rem}m';
  }

  // Pilihan waktu kustom kita taruh di bottom sheet supaya tampilan utama tetap rapi dan tidak penuh dengan slider.
  Future<void> _openCustomTimeSheet() async {
    var draftMinutes = _selectedMinutes;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.backgroundDefault,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final sliderValue = draftMinutes.clamp(5, 240).toDouble();
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.gutter),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Custom daily limit',
                      style: AppTextStyles.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          key: const Key('decrease-limit-button'),
                          onPressed: draftMinutes <= 5
                              ? null
                              : () => setSheetState(() => draftMinutes -= 5),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceStatus,
                            foregroundColor: AppColors.textPrimary,
                          ),
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        const SizedBox(width: AppSpacing.s24),
                        Text(
                          TrackingPalette.formatHoursMinutes(draftMinutes),
                          style: AppTextStyles.headlineMedium,
                        ),
                        const SizedBox(width: AppSpacing.s24),
                        IconButton(
                          key: const Key('increase-limit-button'),
                          onPressed: draftMinutes >= 240
                              ? null
                              : () => setSheetState(() => draftMinutes += 5),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceStatus,
                            foregroundColor: AppColors.textPrimary,
                          ),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.actionPrimary,
                        inactiveTrackColor: AppColors.progressTrack,
                        thumbColor: AppColors.textPrimary,
                      ),
                      child: Slider(
                        key: const Key('daily-limit-slider'),
                        value: sliderValue,
                        min: 5,
                        max: 240,
                        divisions: 47,
                        onChanged: (value) =>
                            setSheetState(() => draftMinutes = value.round()),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    FilledButton(
                      key: const Key('apply-custom-time-button'),
                      onPressed: () =>
                          Navigator.of(sheetContext).pop(draftMinutes),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: AppColors.actionPrimary,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        textStyle: AppTextStyles.titleMedium,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (chosen != null) {
      _updateMinutes(chosen);
    }
  }

  Future<void> _saveLimit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final hook = widget.onSaveLimit;
      if (hook != null) {
        await hook(_selectedMinutes);
      } else {
        final container = ProviderScope.containerOf(context, listen: false);
        await container
            .read(limitRulesProvider.notifier)
            .updateDailyLimit(
              packageName: widget.packageName,
              dailyLimitMinutes: _selectedMinutes,
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Daily limit for ${widget.appName} set to '
            '${TrackingPalette.formatMinutes(_selectedMinutes)}.',
          ),
        ),
      );
      await Navigator.of(context).maybePop(_selectedMinutes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan batas harian ${widget.appName}.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showBlockPreview(BuildContext context) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => LimitReachedDialog(
          appName: widget.appName,
          usageMinutes: _selectedMinutes,
          limitMinutes: _selectedMinutes,
          isPreview: true,
        ),
      ),
    );
  }

  Future<void> _sendTestNotification() async {
    if (widget.onTestNotification != null) {
      await widget.onTestNotification!();
      return;
    }

    final service = NotificationService.instance;
    if (!await service.areNotificationsEnabled()) {
      final granted = await service.requestPermission();
      if (!granted) return;
    }

    await service.showLimitExceeded(
      id: 9001,
      appName: widget.appName,
      usageMinutes: _selectedMinutes + 5,
      limitMinutes: _selectedMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDefault,
      body: SafeArea(
        child: ListView(
          key: const Key('set-daily-limit-screen'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            AppSpacing.s12,
            AppSpacing.gutter,
            AppSpacing.s24,
          ),
          children: [
            Row(
              children: [
                Material(
                  color: AppColors.surfaceDefault,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const Key('set-limit-back-button'),
                    customBorder: const CircleBorder(),
                    onTap: () => unawaited(Navigator.of(context).maybePop()),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.cardSubtle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Set Daily Limit',
                    style: AppTextStyles.headlineSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            const Text(
              'Make a little room for life beyond the feed.',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: AppColors.surfaceDefault,
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: AppShadows.cardSubtle,
              ),
              child: Row(
                children: [
                  TrackedAppLogo(
                    packageName: widget.packageName,
                    appName: widget.appName,
                    size: 44,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.appName,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.font,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Current limit · ${widget.limitMinutes} min / day',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppColors.actionPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Your daily limit',
                    style: AppTextStyles.titleSection,
                  ),
                ),
                SizedBox(width: AppSpacing.s8),
                Flexible(
                  child: Text(
                    'Resets at midnight',
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$_selectedMinutes',
                  key: const Key('selected-limit-label'),
                  style: const TextStyle(
                    fontFamily: AppTextStyles.font,
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                    letterSpacing: -1.5,
                    height: 1.25,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'min / day',
                  style: TextStyle(
                    fontFamily: AppTextStyles.font,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < _presets.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: _LimitChip(
                      key: Key('limit-preset-${_presets[i]}'),
                      label: _presetLabel(_presets[i]),
                      selected: _selectedMinutes == _presets[i],
                      onTap: () => _updateMinutes(_presets[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceDefault,
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: AppShadows.cardSubtle,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: InkWell(
                  key: const Key('custom-time-button'),
                  onTap: () => unawaited(_openCustomTimeSheet()),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: 17,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Custom time',
                            style: AppTextStyles.labelLarge,
                          ),
                        ),
                        Text(
                          TrackingPalette.formatHoursMinutes(_selectedMinutes),
                          style: const TextStyle(
                            fontFamily: AppTextStyles.font,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              constraints: const BoxConstraints(minHeight: 104),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surfaceTonal,
                borderRadius: BorderRadius.circular(AppRadius.banner),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(18, 16, 4, 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Small limits. Big wins.',
                            style: TextStyle(
                              fontFamily: AppTextStyles.font,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Start with 30 minutes. You can always adjust later.',
                            style: TextStyle(
                              fontFamily: AppTextStyles.font,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 114,
                    height: 104,
                    child: Image.asset(
                      AppAssets.mascotMain,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GentleNudgeCard(
              appName: widget.appName,
              limitMinutes: _selectedMinutes,
            ),
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showBlockPreview(context),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Preview'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderDefault),
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                      ),
                      textStyle: AppTextStyles.labelMedium,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => unawaited(_sendTestNotification()),
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                    ),
                    label: const Text('Test Notif'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderDefault),
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                      ),
                      textStyle: AppTextStyles.labelMedium,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('save-limit-button'),
              onPressed: _isSaving ? null : () => unawaited(_saveLimit()),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: AppColors.actionPrimary,
                foregroundColor: AppColors.textPrimary,
                disabledBackgroundColor: AppColors.actionDisabled,
                disabledForegroundColor: AppColors.textDisabled,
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
              child: Text(_isSaving ? 'Saving...' : 'Save Limit'),
            ),
            const SizedBox(height: 4),
            TextButton(
              key: const Key('cancel-limit-button'),
              onPressed: () => unawaited(Navigator.of(context).maybePop()),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                minimumSize: const Size.fromHeight(40),
                textStyle: const TextStyle(
                  fontFamily: AppTextStyles.font,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LimitChip extends StatelessWidget {
  const _LimitChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.actionPrimary : AppColors.surfaceDefault,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected
                  ? AppColors.actionPrimary
                  : AppColors.borderDefault,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 3),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTextStyles.font,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w800,
                    color: AppColors.textPrimary,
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
