import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';

// Kartu izin yang fokus mengurus tampilan saja, mulai dari ikon, judul, deskripsi, status, sampai tombol aksi.
// Kartu ini sengaja tidak meminta izin sendiri dan tidak menyimpan state, karena semua logikanya ditentukan oleh pemanggilnya.
class PermissionCard extends StatelessWidget {
  const PermissionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    this.busy = false,
    this.onPressed,
    this.enableLabel = 'Enable',
    this.grantedLabel = 'Enabled',
    this.deniedLabel = 'Not enabled',
    this.busyLabel = 'Checking…',
    this.iconBackgroundColor = AppColors.surfaceStatus,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool granted;

  // Kalau nilainya true, tombol dinonaktifkan sementara, misalnya saat proses permintaan izin sedang berjalan.
  final bool busy;
  final VoidCallback? onPressed;
  final String enableLabel;
  final String grantedLabel;
  final String deniedLabel;
  final String busyLabel;
  final Color iconBackgroundColor;

  String get _statusLabel {
    if (granted) return grantedLabel;
    if (busy) return busyLabel;
    return deniedLabel;
  }

  @override
  Widget build(BuildContext context) {
    final active = granted;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s16,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  borderRadius: BorderRadius.circular(AppSpacing.s12),
                ),
                child: Icon(icon, size: 20, color: AppColors.textPrimary),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(child: Text(title, style: AppTextStyles.titleSection)),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(description, style: AppTextStyles.bodyMedium),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              Container(
                width: AppSpacing.s8,
                height: AppSpacing.s8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? AppColors.actionPrimary
                      : AppColors.surfaceDefault,
                  border: Border.all(
                    color: active
                        ? AppColors.actionPrimary
                        : AppColors.textSecondary,
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                _statusLabel,
                style:
                    (active
                            ? AppTextStyles.labelMedium
                            : AppTextStyles.bodySmall)
                        .copyWith(
                          color: active
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
              ),
              const Spacer(),
              FilledButton(
                key: const Key('permission-card-action'),
                onPressed: busy || active ? null : onPressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s24,
                  ),
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: AppColors.textPrimary,
                  disabledBackgroundColor: AppColors.actionDisabled,
                  disabledForegroundColor: AppColors.textDisabled,
                  textStyle: AppTextStyles.labelLarge,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                child: Text(active ? grantedLabel : enableLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
