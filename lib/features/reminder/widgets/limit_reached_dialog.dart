import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/shared/assets.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

// Dialog peringatan ketika batas pemakaian harian tercapai yang hanya menerima data dan callback aksi.
// Dialog ini tidak langsung menulis penyimpanan atau mengirim notifikasi, dan pada mode pratinjau tombolnya hanya menutup jendela.
class LimitReachedDialog extends StatelessWidget {
  const LimitReachedDialog({
    super.key,
    required this.appName,
    required this.usageMinutes,
    required this.limitMinutes,
    this.isPreview = false,
    this.onTakeBreak,
    this.onContinue,
  });

  final String appName;
  final int usageMinutes;
  final int limitMinutes;
  final bool isPreview;
  final VoidCallback? onTakeBreak;
  final VoidCallback? onContinue;

  static const _bubbleHeight = 44.0;
  static const _mascotHeight = 198.0;
  static const _mascotOverlap = 44.0;
  static const _cardTopGap = _bubbleHeight + AppSpacing.s8 + _mascotHeight;

  double get _progress {
    if (limitMinutes <= 0) return 1;
    return (usageMinutes / limitMinutes).clamp(0, 1).toDouble();
  }

  void _finish(BuildContext context, VoidCallback? callback) {
    if (!isPreview) callback?.call();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter,
        vertical: AppSpacing.s24,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _cardTopGap - _mascotOverlap),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s24,
                    _mascotOverlap + AppSpacing.s16,
                    AppSpacing.s24,
                    AppSpacing.s24,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundDefault,
                    borderRadius: BorderRadius.circular(AppRadius.dialog),
                    boxShadow: AppShadows.dialog,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'You\'ve reached your\nlimit!',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          'You\'ve spent $usageMinutes minutes on $appName today.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TrackedAppLogo(
                              appName: appName,
                              size: 20,
                              borderRadius: 6,
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Text(
                              '$appName — $usageMinutes/$limitMinutes min',
                              style: AppTextStyles.labelMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: LinearProgressIndicator(
                            value: _progress,
                            minHeight: AppSpacing.s8,
                            backgroundColor: AppColors.progressTrack,
                            color: AppColors.actionPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        Text(
                          'Your thumb deserves a little break.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => _finish(context, onTakeBreak),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.textPrimary,
                              foregroundColor: AppColors.surfaceDefault,
                              minimumSize: const Size(
                                double.infinity,
                                AppSpacing.ctaHeight,
                              ),
                              textStyle: AppTextStyles.labelLarge,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                            child: const Text('Take a Break'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => _finish(context, onContinue),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              backgroundColor: Colors.transparent,
                              minimumSize: const Size(
                                double.infinity,
                                AppSpacing.ctaHeight,
                              ),
                              textStyle: AppTextStyles.labelLarge,
                              side: const BorderSide(
                                color: AppColors.textPrimary,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                            child: const Text('Continue Anyway'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: AppColors.surfaceDefault,
                    shape: const CircleBorder(),
                    elevation: 0,
                    child: InkWell(
                      key: const Key('limit-dialog-dismiss'),
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderSubtle),
                          boxShadow: AppShadows.cardSubtle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s24,
                      vertical: AppSpacing.s16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTonal,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.speech,
                    ),
                    child: Text(
                      'Whoa, thumb workout again? 👀',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  const CustomPaint(
                    size: Size(20, 10),
                    painter: _SpeechTailPainter(),
                  ),
                ],
              ),
              Image.asset(
                AppAssets.mascotBreak,
                height: _mascotHeight,
                fit: BoxFit.contain,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.surfaceTonal);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
