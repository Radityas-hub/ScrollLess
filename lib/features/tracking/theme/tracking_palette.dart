import 'package:flutter/material.dart';

class TrackingPalette {
  const TrackingPalette._();

  static const Color background = Color(0xFFFAF8F1);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF3F4EE);
  static const Color bannerTint = Color(0xFFEAF2F8);
  static const Color lime = Color(0xFFB8EC68);
  static const Color limeStrong = Color(0xFF9CD944);
  static const Color limeSoft = Color(0xFFE9F7D0);
  static const Color limeText = Color(0xFF3F6A10);
  static const Color navy = Color(0xFF1E2A38);
  static const Color muted = Color(0xFF6B7280);
  static const Color track = Color(0xFFEAECE4);
  static const Color border = Color(0xFFECECE4);
  static const Color warningBg = Color(0xFFFFF4E5);
  static const Color warningBorder = Color(0xFFFCD9A8);
  static const Color warningText = Color(0xFFB45309);
  static const Color dangerBg = Color(0xFFFEECEC);
  static const Color dangerAccent = Color(0xFFDC2626);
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
