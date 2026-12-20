import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_background.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_slide_visuals.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.visual,
    required this.title,
    required this.description,
  });

  final Widget visual;
  final String title;
  final String description;
}

// Layar pengenalan awal yang terdiri dari tiga slide untuk menjelaskan cara kerja ScrollLess,
// mulai dari mengurangi kebiasaan scrolling, memantau durasi layar, sampai mengajak istirahat sejenak.
class OnboardingIntroScreen extends StatefulWidget {
  const OnboardingIntroScreen({required this.onComplete, super.key});

  final VoidCallback onComplete;

  @override
  State<OnboardingIntroScreen> createState() => _OnboardingIntroScreenState();
}

class _OnboardingIntroScreenState extends State<OnboardingIntroScreen> {
  static const _slides = <_OnboardingSlideData>[
    _OnboardingSlideData(
      visual: OnboardingSlide1Visual(),
      title: 'Stop endless\nscrolling.',
      description: 'ScrollLess helps you become more mindful with your time on social media.',
    ),
    _OnboardingSlideData(
      visual: OnboardingSlide2Visual(),
      title: 'Track your screen\ntime',
      description: 'Monitor apps like Instagram and TikTok, set limits, and get reminders when it’s time to take a break.',
    ),
    _OnboardingSlideData(
      visual: OnboardingSlide3Visual(),
      title: 'Take breaks that\nactually help',
      description: 'When you go over your limit, ScrollLess encourages you to pause and reset with a short focus challenge.',
    ),
  ];

  final PageController _pageController = PageController();
  int _currentIndex = 0;

  bool get _isLastSlide => _currentIndex == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLastSlide) {
      widget.onComplete();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _back() {
    if (_currentIndex == 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('onboarding-intro-screen'),
      body: OnboardingBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.s8,
                  AppSpacing.s12,
                  AppSpacing.s4,
                ),
                child: Row(
                  children: [
                    Text('ScrollLess', style: AppTextStyles.wordmark),
                    const Spacer(),
                    TextButton(
                      key: const Key('onboarding-skip'),
                      onPressed: widget.onComplete,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        textStyle: AppTextStyles.bodyLarge,
                        minimumSize: const Size(48, 44),
                      ),
                      child: const Text('Skip'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) =>
                      setState(() => _currentIndex = index),
                  itemBuilder: (context, index) =>
                      _OnboardingSlidePage(slide: _slides[index]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.s8,
                  AppSpacing.gutter,
                  AppSpacing.s24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PageIndicator(
                      count: _slides.length,
                      activeIndex: _currentIndex,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    FilledButton(
                      key: const Key('onboarding-intro-primary'),
                      onPressed: _next,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSpacing.ctaHeight,
                        ),
                        backgroundColor: AppColors.actionPrimary,
                        foregroundColor: AppColors.textPrimary,
                        textStyle: AppTextStyles.titleMedium,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: Text(_isLastSlide ? 'Get Started' : 'Next'),
                    ),
                    if (_currentIndex > 0) ...[
                      const SizedBox(height: AppSpacing.s4),
                      TextButton(
                        key: const Key('onboarding-intro-back'),
                        onPressed: _back,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          minimumSize: const Size.fromHeight(
                            AppSpacing.touchTarget,
                          ),
                          textStyle: AppTextStyles.titleMedium,
                        ),
                        child: const Text('Back'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlidePage extends StatelessWidget {
  const _OnboardingSlidePage({required this.slide});

  final _OnboardingSlideData slide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutter,
            vertical: AppSpacing.s8,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - AppSpacing.s16).clamp(
                0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                slide.visual,
                const SizedBox(height: AppSpacing.s24),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineLarge,
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  slide.description,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.count, required this.activeIndex});

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: i == activeIndex ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == activeIndex
                  ? AppColors.textPrimary
                  : AppColors.stepInactive,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ],
      ],
    );
  }
}
