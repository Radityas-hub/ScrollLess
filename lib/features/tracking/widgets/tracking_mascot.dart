import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:scrollless/features/tracking/theme/tracking_palette.dart';

class TrackingMascot extends StatelessWidget {
  const TrackingMascot({this.size = 64, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _TrackingMascotPainter()),
    );
  }
}

class _TrackingMascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.54);

    final bodyPaint = Paint()..color = TrackingPalette.lime;
    final limbPaint = Paint()
      ..color = TrackingPalette.limeStrong
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.09;

    // Legs
    canvas.drawLine(
      Offset(w * 0.40, h * 0.80),
      Offset(w * 0.37, h * 0.92),
      limbPaint,
    );
    canvas.drawLine(
      Offset(w * 0.60, h * 0.80),
      Offset(w * 0.63, h * 0.92),
      limbPaint,
    );

    // Arms (right arm waving)
    canvas.drawLine(
      Offset(w * 0.24, h * 0.58),
      Offset(w * 0.14, h * 0.66),
      limbPaint,
    );
    canvas.drawLine(
      Offset(w * 0.76, h * 0.52),
      Offset(w * 0.88, h * 0.34),
      limbPaint,
    );

    // Body
    final bodyRect = Rect.fromCenter(
      center: center,
      width: w * 0.58,
      height: h * 0.62,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.28)),
      bodyPaint,
    );

    // Subtle highlight
    final highlightPaint = Paint()..color = Colors.white.withValues(alpha: 0.3);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.42, h * 0.36),
        width: w * 0.18,
        height: h * 0.10,
      ),
      highlightPaint,
    );

    // Eyes
    final eyeWhitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = TrackingPalette.navy;
    final leftEye = Offset(w * 0.42, h * 0.49);
    final rightEye = Offset(w * 0.58, h * 0.49);
    canvas.drawOval(
      Rect.fromCenter(center: leftEye, width: w * 0.11, height: h * 0.14),
      eyeWhitePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: rightEye, width: w * 0.11, height: h * 0.14),
      eyeWhitePaint,
    );
    canvas.drawCircle(
      Offset(leftEye.dx, leftEye.dy + h * 0.01),
      w * 0.032,
      pupilPaint,
    );
    canvas.drawCircle(
      Offset(rightEye.dx, rightEye.dy + h * 0.01),
      w * 0.032,
      pupilPaint,
    );

    // Blush cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF9AA2).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(w * 0.33, h * 0.58), w * 0.045, cheekPaint);
    canvas.drawCircle(Offset(w * 0.67, h * 0.58), w * 0.045, cheekPaint);

    // Smile
    final smilePaint = Paint()
      ..color = TrackingPalette.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.58),
        width: w * 0.18,
        height: h * 0.12,
      ),
      math.pi * 0.12,
      math.pi * 0.76,
      false,
      smilePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
