import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';

class ScreenTimeRing extends StatelessWidget {
  const ScreenTimeRing({
    required this.usedMinutes,
    required this.limitMinutes,
    required this.progress,
    required this.isOverLimit,
    this.size = 122,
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
        : TrackingPalette.lime;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ScreenTimeRingPainter(
          progress: progress.clamp(0.0, 1.0),
          progressColor: ringColor,
          trackColor: TrackingPalette.track,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$usedMinutes',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: TrackingPalette.navy,
                          height: 1.05,
                        ),
                      ),
                      const TextSpan(
                        text: ' min',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: TrackingPalette.navy,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  limitMinutes > 0 ? 'of $limitMinutes min' : 'no limit',
                  style: const TextStyle(
                    fontSize: 12,
                    color: TrackingPalette.muted,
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
    const strokeWidth = 10.0;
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
