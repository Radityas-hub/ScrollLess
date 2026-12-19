import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_background.dart';
import 'package:scrollless/shared/assets.dart';

/// Ilustrasi hero Slide 1 ("Stop endless scrolling.") sesuai Figma:
/// mockup ponsel feed miring, panah lengkung, lencana hati, dan maskot utama.
class OnboardingSlide1Visual extends StatelessWidget {
  const OnboardingSlide1Visual({super.key});

  static const _accentBlue = Color(0xFF9AD2EC);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 292,
      width: double.infinity,
      child: Center(
        child: SizedBox(
          width: 280,
          height: 286,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 48,
                child: Container(
                  width: 216,
                  height: 216,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceTonal,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 68,
                child: SizedBox(
                  width: 64,
                  height: 46,
                  child: CustomPaint(
                    painter: _CurvedArrowPainter(color: _accentBlue),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 28,
                child: Transform.rotate(
                  angle: -0.10,
                  child: const _StylizedPhoneMockup(),
                ),
              ),
              Positioned(
                right: 22,
                top: 64,
                child: Transform.rotate(
                  angle: 0.12,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDefault,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.speech,
                    ),
                    child: const Icon(
                      Icons.favorite_border_rounded,
                      size: 20,
                      color: _accentBlue,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 8,
                bottom: 52,
                child: CustomPaint(
                  size: const Size.square(18),
                  painter: _MiniSparklePainter(color: _accentBlue),
                ),
              ),
              Positioned(
                right: 14,
                bottom: 72,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: _accentBlue,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: 18,
                bottom: 8,
                child: Image.asset(
                  AppAssets.mascotMain,
                  height: 178,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ilustrasi hero Slide 2 ("Track your screen time") sesuai Figma:
/// dua kartu mini Instagram & TikTok, speech pill pengingat, dan maskot.
class OnboardingSlide2Visual extends StatelessWidget {
  const OnboardingSlide2Visual({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(
          children: [
            Expanded(
              child: _MiniAppLimitCard(
                name: 'Instagram',
                subtitle: '25 / 30 min daily limit',
                progress: 25 / 30,
                icon: Icons.camera_alt_outlined,
                iconBg: AppColors.surfaceStatus,
              ),
            ),
            SizedBox(width: AppSpacing.s12),
            Expanded(
              child: _MiniAppLimitCard(
                name: 'TikTok',
                subtitle: '15 / 30 min daily limit',
                progress: 15 / 30,
                icon: Icons.music_note_rounded,
                iconBg: AppColors.surfaceTonal,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        const _SpeechPill(
          icon: Icons.notifications_none_rounded,
          text: 'I\'ll remind you to take a break.',
        ),
        const SizedBox(height: AppSpacing.s4),
        const MascotSpotlight(backdropSize: 184, mascotHeight: 156),
      ],
    );
  }
}

/// Ilustrasi hero Slide 3 ("Take breaks that actually help") sesuai Figma:
/// kartu preview Focus challenge 5:00, speech pill, dan maskot.
class OnboardingSlide3Visual extends StatelessWidget {
  const OnboardingSlide3Visual({super.key});

  static const _accentBlue = Color(0xFF94CBE5);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 276),
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.surfaceDefault,
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: AppShadows.cardSubtle,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const CustomPaint(
                      size: Size.square(68),
                      painter: _PreviewRingPainter(fraction: 0.82),
                    ),
                    Text('5:00', style: AppTextStyles.titleMedium),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Focus challenge', style: AppTextStyles.labelLarge),
                    const SizedBox(height: 2),
                    Text('Breathe & reset', style: AppTextStyles.bodySmall),
                    const SizedBox(height: AppSpacing.s8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: const LinearProgressIndicator(
                        value: 0.34,
                        minHeight: 6,
                        color: _accentBlue,
                        backgroundColor: AppColors.progressTrack,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        const _SpeechPill(text: 'Small breaks. Big progress.'),
        const SizedBox(height: AppSpacing.s4),
        const MascotSpotlight(backdropSize: 184, mascotHeight: 156),
      ],
    );
  }
}

class _MiniAppLimitCard extends StatelessWidget {
  const _MiniAppLimitCard({
    required this.name,
    required this.subtitle,
    required this.progress,
    required this.icon,
    required this.iconBg,
  });

  final String name;
  final String subtitle;
  final double progress;
  final IconData icon;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: AppColors.textPrimary),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall,
          ),
          const SizedBox(height: AppSpacing.s8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: AppColors.actionPrimary,
              backgroundColor: AppColors.progressTrack,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechPill extends StatelessWidget {
  const _SpeechPill({required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: AppShadows.speech,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: AppColors.textPrimary),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _StylizedPhoneMockup extends StatelessWidget {
  const _StylizedPhoneMockup();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 128,
      height: 196,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.textPrimary, width: 2),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 30,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.chartInactive,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.actionPrimary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 44,
                height: 6,
                decoration: BoxDecoration(
                  color: AppColors.stepInactive,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.surfaceTonal,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Icon(
                Icons.play_arrow_rounded,
                size: 22,
                color: AppColors.surfaceDefault,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Icon(
            Icons.favorite_border_rounded,
            size: 12,
            color: AppColors.textPrimary,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.actionPrimary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 36,
                height: 6,
                decoration: BoxDecoration(
                  color: AppColors.stepInactive,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceStatus,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvedArrowPainter extends CustomPainter {
  const _CurvedArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.85)
      ..cubicTo(
        size.width * 0.05,
        size.height * 0.05,
        size.width * 0.78,
        size.height * 0.02,
        size.width * 0.82,
        size.height * 0.78,
      );
    canvas.drawPath(path, paint);

    final head = Path()
      ..moveTo(size.width * 0.68, size.height * 0.62)
      ..lineTo(size.width * 0.83, size.height * 0.82)
      ..lineTo(size.width * 0.96, size.height * 0.58);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(covariant _CurvedArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PreviewRingPainter extends CustomPainter {
  const _PreviewRingPainter({required this.fraction});

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 6.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.progressTrack
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..color = AppColors.actionPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PreviewRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}

class _MiniSparklePainter extends CustomPainter {
  const _MiniSparklePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final path = Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx, cy, size.width, cy)
      ..quadraticBezierTo(cx, cy, cx, size.height)
      ..quadraticBezierTo(cx, cy, 0, cy)
      ..quadraticBezierTo(cx, cy, cx, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MiniSparklePainter oldDelegate) =>
      oldDelegate.color != color;
}
