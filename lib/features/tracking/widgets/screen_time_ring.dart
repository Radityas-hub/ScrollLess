import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';

// Cincin progres durasi layar harian yang kita gambar sendiri dengan CustomPainter supaya ringan tanpa tambahan library grafik.
class ScreenTimeRing extends StatelessWidget {
  const ScreenTimeRing({
    required this.usedMinutes,
    required this.limitMinutes,
    required this.progress,
    required this.isOverLimit,
    this.size = 126,
    super.key,
  });

  final int usedMinutes;
  final int limitMinutes;
  final double progress;
  final bool isOverLimit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ringColor = isOverLimit
        ? TrackingPalette.dangerAccent
        : AppColors.actionPrimary;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ScreenTimeRingPainter(
          progress: progress.clamp(0.0, 1.0),
          progressColor: ringColor,
          trackColor: AppColors.progressTrack,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$usedMinutes ',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 29,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: -1.0,
                          height: 1.15,
                        ),
                      ),
                      const TextSpan(
                        text: 'min',
                        style: TextStyle(
                          fontFamily: AppTextStyles.font,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  limitMinutes > 0 ? 'of $limitMinutes min' : 'no limit',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.font,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScreenTimeRingPainter extends CustomPainter {
  const _ScreenTimeRingPainter({
    required this.progress,
    required this.progressColor,
    required this.trackColor,
  });

  final double progress;
  final Color progressColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 11.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) {
      return;
    }

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScreenTimeRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.trackColor != trackColor;
  }
}
