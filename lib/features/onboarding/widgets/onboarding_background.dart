import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/shared/assets.dart';

// Latar belakang bernuansa krem dengan dua lingkaran lembut di sudut kanan atas dan kiri bawah
// yang dipakai bersama di layar splash dan halaman onboarding.
class OnboardingBackground extends StatelessWidget {
  const OnboardingBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                Positioned(
                  top: -96,
                  right: -88,
                  child: _SoftBlob(size: 248, color: AppColors.surfaceTonal),
                ),
                Positioned(
                  bottom: -84,
                  left: -96,
                  child: _SoftBlob(size: 232, color: AppColors.surfaceStatus),
                ),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SoftBlob extends StatelessWidget {
  const _SoftBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// Gabungan lingkaran latar, aksen kilau, dan maskot ScrollLess yang dipakai bersama oleh splash dan slide pengenalan.
class MascotSpotlight extends StatelessWidget {
  const MascotSpotlight({
    this.backdropSize = 208,
    this.mascotHeight = 176,
    super.key,
  });

  final double backdropSize;
  final double mascotHeight;

  static const _accentBlue = Color(0xFF9AD2EC);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: backdropSize + 36,
      height: backdropSize + 12,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: backdropSize,
            height: backdropSize,
            decoration: const BoxDecoration(
              color: AppColors.surfaceTonal,
              shape: BoxShape.circle,
            ),
          ),
          Positioned(
            left: 12,
            top: backdropSize * 0.24,
            child: const _SparkleStar(size: 18, color: _accentBlue),
          ),
          Positioned(
            right: 16,
            bottom: backdropSize * 0.22,
            child: Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: _accentBlue,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Image.asset(
            AppAssets.mascotMain,
            height: mascotHeight,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _SparkleStar extends StatelessWidget {
  const _SparkleStar({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SparklePainter(color: color),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({required this.color});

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
  bool shouldRepaint(covariant _SparklePainter oldDelegate) =>
      oldDelegate.color != color;
}
