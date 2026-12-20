import 'package:flutter/material.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/shared/assets.dart';

// Widget bersama ini dipakai untuk menampilkan logo Instagram dan TikTok di seluruh halaman aplikasi,
// mulai dari onboarding, dashboard, daftar aplikasi, pengaturan batas harian, riwayat pengingat, sampai riwayat penalti.
class TrackedAppLogo extends StatelessWidget {
  const TrackedAppLogo({
    this.packageName,
    this.appName,
    this.size = 40,
    this.borderRadius,
    super.key,
  });

  final String? packageName;
  final String? appName;
  final double size;
  final double? borderRadius;

  static String? assetFor({String? packageName, String? appName}) {
    final pkg = packageName?.toLowerCase();
    final name = appName?.toLowerCase();

    if (pkg == 'com.instagram.android' || name == 'instagram') {
      return AppAssets.logoInstagram;
    }
    // Di beberapa ponsel wilayah Asia dan Indonesia, TikTok memakai nama paket trill, jadi keduanya kita cocokkan sekaligus.
    if (pkg == 'com.zhiliaoapp.musically' ||
        pkg == 'com.ss.android.ugc.trill' ||
        name == 'tiktok') {
      return AppAssets.logoTikTok;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.25);
    final asset = assetFor(packageName: packageName, appName: appName);

    if (asset != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          semanticLabel: appName ?? packageName,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceStatus,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        Icons.apps_rounded,
        size: size * 0.55,
        color: AppColors.textPrimary,
      ),
    );
  }
}
