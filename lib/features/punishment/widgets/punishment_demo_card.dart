import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';

// Panel simulasi khusus mode demo supaya kita bisa memperagakan penambahan penalti dan Focus Challenge secara instan tanpa menunggu batas waktu asli.
class PunishmentDemoCard extends StatelessWidget {
  const PunishmentDemoCard({
    required this.onSimulateViolation,
    required this.onSimulateFocus,
    required this.onResetDemo,
    super.key,
  });

  final VoidCallback onSimulateViolation;
  final VoidCallback onSimulateFocus;
  final VoidCallback onResetDemo;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('punishment-demo-card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceTonal,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.actionPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text('DEMO MODE', style: AppTextStyles.labelMedium),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Punishment simulator',
                  style: AppTextStyles.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Simulasikan pelanggaran lanjutan (+10 pts) atau Focus Challenge '
            'tanpa memengaruhi data produksi.',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              FilledButton.icon(
                key: const Key('demo-simulate-violation'),
                onPressed: onSimulateViolation,
                icon: const Icon(Icons.add_alert_outlined, size: 16),
                label: const Text('Simulate +10 Penalty'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.textPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  textStyle: AppTextStyles.labelMedium,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              FilledButton.icon(
                key: const Key('demo-simulate-focus'),
                onPressed: onSimulateFocus,
                icon: const Icon(Icons.spa_outlined, size: 16),
                label: const Text('Simulate Focus'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: AppColors.textPrimary,
                  elevation: 0,
                  textStyle: AppTextStyles.labelMedium,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              OutlinedButton(
                key: const Key('demo-reset-data'),
                onPressed: onResetDemo,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.borderDefault),
                  textStyle: AppTextStyles.labelMedium,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                child: const Text('Reset Demo'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
