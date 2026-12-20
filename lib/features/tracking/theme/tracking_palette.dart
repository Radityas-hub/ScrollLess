import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';

class TrackingPalette {
  const TrackingPalette._();

  static const Color background = AppColors.backgroundDefault;
  static const Color surface = AppColors.surfaceDefault;
  static const Color surfaceSoft = AppColors.surfaceStatus;
  static const Color bannerTint = AppColors.surfaceTonal;
  static const Color lime = AppColors.actionPrimary;
  static const Color limeStrong = AppColors.actionPrimary;
  static const Color limeSoft = AppColors.surfaceStatus;
  static const Color limeText = AppColors.textPrimary;
  static const Color navy = AppColors.textPrimary;
  static const Color muted = AppColors.textSecondary;
  static const Color track = AppColors.progressTrack;
  static const Color border = AppColors.borderDefault;
  static const Color warningBg = Color(0xFFFFF4E5);
  static const Color warningBorder = Color(0xFFFCD9A8);
  static const Color warningText = Color(0xFFB45309);
  static const Color dangerBg = Color(0xFFFEECEC);
  static const Color dangerAccent = AppColors.statusOver;
  static const Color dangerText = Color(0xFFB91C1C);

  static String formatMinutes(int minutes) {
    if (minutes < 60) {
      return '$minutes min';
    }
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    if (remainder == 0) {
      return '${hours}h';
    }
    return '${hours}h ${remainder}m';
  }

  static String formatHoursMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    return '${hours}h ${remainder.toString().padLeft(2, '0')}m';
  }

  static String greetingForHour(int hour) {
    if (hour < 12) {
      return 'Good morning';
    }
    if (hour < 17) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  static IconData iconForApp(String packageName) {
    return switch (packageName) {
      'com.instagram.android' => Icons.camera_alt_outlined,
      'com.zhiliaoapp.musically' => Icons.music_note_rounded,
      _ => Icons.apps_rounded,
    };
  }
}
