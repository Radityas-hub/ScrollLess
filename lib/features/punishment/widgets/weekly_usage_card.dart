import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/services/weekly_usage_service.dart';

// Kartu grafik batang yang merangkum pemakaian tujuh hari terakhir beserta garis batas harian.
class WeeklyUsageCard extends StatelessWidget {
  const WeeklyUsageCard({required this.weeklyUsage, this.onRetry, super.key});

  final AsyncValue<WeeklyUsageSummary> weeklyUsage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('weekly-usage-card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: weeklyUsage.when(
        data: (summary) => _WeeklyUsageContent(summary: summary),
        loading: () => const _WeeklyUsageLoading(),
        error: (_, _) => _WeeklyUsageError(onRetry: onRetry),
      ),
    );
  }
}

class _WeeklyUsageContent extends StatelessWidget {
  const _WeeklyUsageContent({required this.summary});

  final WeeklyUsageSummary summary;

  String _formatDateRange(DateTime start, DateTime end) {
    final startStr = DateFormat('d MMM').format(start);
    final endStr = DateFormat('d MMM yyyy').format(end);
    return '$startStr – $endStr';
  }

  @override
  Widget build(BuildContext context) {
    final todayName = DateFormat('EEEE').format(summary.endDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Weekly usage', style: AppTextStyles.titleSection),
                  const SizedBox(height: 2),
                  Text(
                    _formatDateRange(summary.startDate, summary.endDate),
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceStatus,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text('Last 7 days', style: AppTextStyles.labelMedium),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${summary.dailyAverageMinutes}',
                          style: AppTextStyles.headlineSmall,
                        ),
                        const TextSpan(
                          text: ' min / day',
                          style: AppTextStyles.labelLarge,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Daily average · monitored apps',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 2,
                    child: CustomPaint(painter: _DashedLinePainter()),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${summary.combinedDailyLimitMinutes} min limit',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        _WeeklyBarChart(summary: summary),
        const SizedBox(height: AppSpacing.s12),
        Text(
          summary.hasAnyUsage
              ? 'Minutes per day · $todayName is today, so far'
              : 'No tracked usage recorded yet · $todayName is today',
          style: AppTextStyles.bodySmall,
        ),
      ],
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({required this.summary});

  final WeeklyUsageSummary summary;

  static const _plotHeight = 104.0;
  static const _labelHeight = 20.0;

  @override
  Widget build(BuildContext context) {
    final maxUsage = summary.days.fold<int>(
      0,
      (prev, day) => math.max(prev, day.totalMinutes),
    );
    final ceiling = math
        .max(math.max(maxUsage, summary.combinedDailyLimitMinutes), 15)
        .toDouble();
    final scaleMax = ceiling * 1.15;
    final limitRatio = (summary.combinedDailyLimitMinutes / scaleMax).clamp(
      0.0,
      1.0,
    );
    final limitTop = _labelHeight + _plotHeight * (1 - limitRatio);

    return Column(
      children: [
        SizedBox(
          height: _labelHeight + _plotHeight,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: limitTop,
                child: const SizedBox(
                  height: 1.5,
                  child: CustomPaint(painter: _DashedLinePainter()),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in summary.days)
                    Expanded(
                      child: _DayBarColumn(
                        day: day,
                        scaleMax: scaleMax,
                        plotHeight: _plotHeight,
                        labelHeight: _labelHeight,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.borderSubtle),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            for (final day in summary.days)
              Expanded(
                child: Text(
                  DateFormat('EEE').format(day.date),
                  textAlign: TextAlign.center,
                  style: day.isToday
                      ? AppTextStyles.labelMedium
                      : AppTextStyles.bodySmall,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayBarColumn extends StatelessWidget {
  const _DayBarColumn({
    required this.day,
    required this.scaleMax,
    required this.plotHeight,
    required this.labelHeight,
  });

  final DailyUsagePoint day;
  final double scaleMax;
  final double plotHeight;
  final double labelHeight;

  @override
  Widget build(BuildContext context) {
    final rawHeight = (day.totalMinutes / scaleMax) * plotHeight;
    final barHeight = day.totalMinutes == 0
        ? 4.0
        : rawHeight.clamp(8.0, plotHeight);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: labelHeight,
          child: Center(
            child: Text(
              '${day.totalMinutes}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        Container(
          width: 24,
          height: barHeight,
          decoration: BoxDecoration(
            color: day.isToday
                ? AppColors.actionPrimary
                : AppColors.chartInactive,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(8),
              bottom: Radius.circular(4),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.borderDefault
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const dashWidth = 4.0;
    const dashGap = 4.0;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      final end = math.min(x + dashWidth, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WeeklyUsageLoading extends StatelessWidget {
  const _WeeklyUsageLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weekly usage', style: AppTextStyles.titleSection),
        const SizedBox(height: AppSpacing.s12),
        const LinearProgressIndicator(
          color: AppColors.actionPrimary,
          backgroundColor: AppColors.progressTrack,
        ),
        const SizedBox(height: AppSpacing.s12),
        Text(
          'Loading last 7 days screen time...',
          style: AppTextStyles.bodySmall,
        ),
      ],
    );
  }
}

class _WeeklyUsageError extends StatelessWidget {
  const _WeeklyUsageError({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weekly usage', style: AppTextStyles.titleSection),
        const SizedBox(height: AppSpacing.s8),
        Text(
          'Unable to load weekly usage data right now.',
          style: AppTextStyles.bodyMedium,
        ),
        if (onRetry != null) ...[
          const SizedBox(height: AppSpacing.s12),
          OutlinedButton(
            key: const Key('weekly-usage-retry'),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ],
    );
  }
}
