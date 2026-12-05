import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/reminder_history_card.dart';
import 'package:scrollless/shared/assets.dart';

/// Prototipe R8 di tab Progress.
///
/// Hanya [ReminderHistoryCard] yang fungsional. Grafik mingguan, grid
/// "Your small wins", dan banner sengaja berupa kotak placeholder sampai
/// mockup final Insights tersedia dan layar ini diambil alih Dev 3.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('progress-screen'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        Text('Your Progress', style: AppTextStyles.headlineSmall),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Little by little, your habits are changing.',
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.s16),
        const _PlaceholderBox(
          key: Key('progress-placeholder-weekly'),
          title: 'Weekly usage',
          note: 'Grafik mingguan — placeholder',
          height: 150,
        ),
        const SizedBox(height: AppSpacing.s16),
        const _PlaceholderBox(
          key: Key('progress-placeholder-wins'),
          title: 'Your small wins',
          note: 'Grid 2x2 — placeholder',
          height: 120,
        ),
        const SizedBox(height: AppSpacing.s16),
        const ReminderHistoryCard(),
        const SizedBox(height: AppSpacing.s16),
        const _MotivationBanner(),
      ],
    );
  }
}

class _MotivationBanner extends StatelessWidget {
  const _MotivationBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 104,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceTonal,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s16,
                0,
                AppSpacing.s16,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Small steps. Real progress.',
                    style: AppTextStyles.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'Every mindful pause counts.',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 120,
            height: 104,
            child: Image.asset(
              AppAssets.mascotMain,
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderBox extends StatelessWidget {
  const _PlaceholderBox({
    required this.title,
    required this.note,
    required this.height,
    super.key,
  });

  final String title;
  final String note;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceTonal,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleSection,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            note,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}
