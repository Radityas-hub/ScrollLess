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

/// Layar Set Daily Limit terintegrasi antara modul tracking (pengaturan &
/// penyimpanan batas harian) dan modul reminder (preview gentle nudge,
/// popup blokir, serta notifikasi uji).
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

  /// Hook opsional untuk widget test; produksi memakai [limitRulesProvider].
  final Future<void> Function(int dailyLimitMinutes)? onSaveLimit;

  /// Hook untuk widget test; produksi memakai NotificationService.
  final Future<void> Function()? onTestNotification;

  @override
  State<SetDailyLimitScreen> createState() => _SetDailyLimitScreenState();
}

class _SetDailyLimitScreenState extends State<SetDailyLimitScreen> {
  static const int _sliderMin = 5;
  static const int _sliderMax = 180;
  static const int _stepMinutes = 5;
  static const List<int> _presets = <int>[15, 30, 45, 60, 90, 120];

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

    // Notifikasi uji: tidak menulis history dan memakai id tetap agar
    // penekanan berulang hanya memperbarui notifikasi yang sama.
    await service.showLimitExceeded(
      id: 9001,
      appName: widget.appName,
      usageMinutes: _selectedMinutes + 5,
      limitMinutes: _selectedMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sliderValue = _selectedMinutes
        .clamp(_sliderMin, _sliderMax)
        .toDouble();

    return Scaffold(
      backgroundColor: AppColors.backgroundDefault,
      appBar: AppBar(),
      body: ListView(
        key: const Key('set-daily-limit-screen'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: AppSpacing.s16,
        ),
        children: [
          Text('Set Daily Limit', style: AppTextStyles.headlineSmall),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Make a little room for life beyond the feed.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.s24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: AppColors.surfaceDefault,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: TrackingPalette.border),
              boxShadow: AppShadows.cardSubtle,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: TrackingPalette.surfaceSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        TrackingPalette.iconForApp(widget.packageName),
                        color: TrackingPalette.navy,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.appName,
                            style: AppTextStyles.titleSection,
                          ),
                          Text(
                            widget.packageName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      key: const Key('decrease-limit-button'),
                      tooltip: 'Decrease 5 minutes',
                      onPressed: _selectedMinutes <= _sliderMin
                          ? null
                          : () =>
                                _updateMinutes(_selectedMinutes - _stepMinutes),
                      style: IconButton.styleFrom(
                        backgroundColor: TrackingPalette.surfaceSoft,
                        foregroundColor: TrackingPalette.navy,
                      ),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Column(
                      children: [
                        Text(
                          TrackingPalette.formatMinutes(_selectedMinutes),
                          key: const Key('selected-limit-label'),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: TrackingPalette.navy,
                          ),
                        ),
                        const Text(
                          'daily limit',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: TrackingPalette.muted,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      key: const Key('increase-limit-button'),
                      tooltip: 'Increase 5 minutes',
                      onPressed: _selectedMinutes >= _sliderMax
                          ? null
                          : () =>
                                _updateMinutes(_selectedMinutes + _stepMinutes),
                      style: IconButton.styleFrom(
                        backgroundColor: TrackingPalette.surfaceSoft,
                        foregroundColor: TrackingPalette.navy,
                      ),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: TrackingPalette.limeStrong,
                    inactiveTrackColor: TrackingPalette.track,
                    thumbColor: TrackingPalette.navy,
                    overlayColor: TrackingPalette.limeSoft,
                  ),
                  child: Slider(
                    key: const Key('daily-limit-slider'),
                    value: sliderValue,
                    min: _sliderMin.toDouble(),
                    max: _sliderMax.toDouble(),
                    divisions: (_sliderMax - _sliderMin) ~/ _stepMinutes,
                    label: TrackingPalette.formatMinutes(_selectedMinutes),
                    onChanged: (value) => _updateMinutes(value.round()),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final preset in _presets)
                      ChoiceChip(
                        key: Key('limit-preset-$preset'),
                        label: Text(TrackingPalette.formatMinutes(preset)),
                        selected: _selectedMinutes == preset,
                        onSelected: (_) => _updateMinutes(preset),
                        selectedColor: TrackingPalette.lime,
                        backgroundColor: TrackingPalette.surfaceSoft,
                        side: BorderSide.none,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _selectedMinutes == preset
                              ? TrackingPalette.navy
                              : TrackingPalette.muted,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          GentleNudgeCard(
            appName: widget.appName,
            limitMinutes: _selectedMinutes,
          ),
          const SizedBox(height: AppSpacing.s16),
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
                    minimumSize: const Size(0, 44),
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
                    minimumSize: const Size(0, 44),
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
          const SizedBox(height: AppSpacing.s24),
          FilledButton(
            key: const Key('save-limit-button'),
            onPressed: _isSaving ? null : () => unawaited(_saveLimit()),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.ctaHeight),
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: AppColors.textPrimary,
              disabledBackgroundColor: AppColors.actionDisabled,
              disabledForegroundColor: AppColors.textDisabled,
              elevation: 0,
              textStyle: AppTextStyles.labelLarge,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            child: Text(_isSaving ? 'Saving...' : 'Save Limit'),
          ),
        ],
      ),
    );
  }
}
