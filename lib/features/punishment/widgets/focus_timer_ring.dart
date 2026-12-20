import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/providers/focus_challenge_controller.dart';

// Cincin hitung mundur untuk layar Focus Challenge yang tampilannya diselaraskan dengan kartu pratinjau di halaman pengenalan.
class FocusTimerRing extends StatelessWidget {
  const FocusTimerRing({
    required this.formattedTime,
    required this.progress,
    required this.status,
    this.size = 196,
    super.key,
  });

  final String formattedTime;
  final double progress;
  final FocusChallengeStatus status;
  final double size;

  String get _statusLabel => switch (status) {
    FocusChallengeStatus.idle => 'Ready',
    FocusChallengeStatus.running => 'Focusing',
    FocusChallengeStatus.paused => 'Paused',
    FocusChallengeStatus.completed => 'Completed',
  };

  @override
  Widget build(BuildContext context) {
    final sweepFraction = switch (status) {
      FocusChallengeStatus.idle => 1.0,
      FocusChallengeStatus.completed => 1.0,
      FocusChallengeStatus.running ||
      FocusChallengeStatus.paused => (1 - progress).clamp(0.0, 1.0),
    };

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _TimerRingPainter(
              fraction: sweepFraction,
              activeColor: status == FocusChallengeStatus.paused
                  ? AppColors.chartInactive
                  : AppColors.actionPrimary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formattedTime,
                key: const Key('focus-timer-text'),
                style: AppTextStyles.display,
              ),
              const SizedBox(height: AppSpacing.s4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: status == FocusChallengeStatus.completed
                      ? AppColors.actionPrimary
                      : AppColors.surfaceStatus,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(_statusLabel, style: AppTextStyles.labelMedium),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({required this.fraction, required this.activeColor});

  final double fraction;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = AppColors.progressTrack
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (fraction <= 0) return;

    final arcPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * fraction.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.activeColor != activeColor;
  }
}
