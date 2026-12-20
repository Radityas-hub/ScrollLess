import 'package:flutter/foundation.dart';
import 'package:scrollless/core/models/limit_rule.dart';

// Model status pemakaian satu aplikasi hari ini (gabungan rule Hive + durasi usage).
@immutable
class AppTrackingStatus {
  const AppTrackingStatus({
    required this.rule,
    required this.usedDuration,
    this.capturedAt,
  });

  final LimitRule rule;
  final Duration usedDuration;
  final DateTime? capturedAt;

  String get packageName => rule.packageName;

  String get appName => rule.appName;

  int get dailyLimitMinutes => rule.dailyLimitMinutes;

  Duration get dailyLimit => rule.dailyLimit;

  bool get enabled => rule.enabled;

  int get usedMinutes => usedDuration.inMinutes;

  // Kalau sudah pas sama limit kita anggap over-limit biar indikator UI langsung berubah.
  bool get isOverLimit =>
      enabled && dailyLimitMinutes > 0 && usedDuration >= dailyLimit;

  Duration get remainingDuration {
    if (usedDuration >= dailyLimit) {
      return Duration.zero;
    }
    return dailyLimit - usedDuration;
  }

  Duration get overLimitDuration {
    if (usedDuration <= dailyLimit) {
      return Duration.zero;
    }
    return usedDuration - dailyLimit;
  }

  double get usageProgress {
    final limitMs = dailyLimit.inMilliseconds;
    if (limitMs <= 0) {
      return 0;
    }
    return (usedDuration.inMilliseconds / limitMs).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AppTrackingStatus &&
        other.rule.packageName == rule.packageName &&
        other.rule.appName == rule.appName &&
        other.rule.dailyLimitMinutes == rule.dailyLimitMinutes &&
        other.rule.enabled == rule.enabled &&
        other.usedDuration == usedDuration &&
        other.capturedAt == capturedAt;
  }

  @override
  int get hashCode => Object.hash(
    rule.packageName,
    rule.appName,
    rule.dailyLimitMinutes,
    rule.enabled,
    usedDuration,
    capturedAt,
  );
}

// Ringkasan screen time harian untuk Dashboard (Home) dan halaman Monitored Apps.
@immutable
class DailyTrackingSummary {
  const DailyTrackingSummary({
    required this.apps,
    required this.capturedAt,
    required this.hasUsagePermission,
  });

  final List<AppTrackingStatus> apps;
  final DateTime capturedAt;
  final bool hasUsagePermission;

  List<AppTrackingStatus> get activeApps =>
      apps.where((app) => app.enabled).toList(growable: false);

  int get activeAppCount => activeApps.length;

  List<AppTrackingStatus> get exceededApps =>
      activeApps.where((app) => app.isOverLimit).toList(growable: false);

  bool get hasExceededApp => exceededApps.isNotEmpty;

  Duration get totalUsedDuration =>
      activeApps.fold(Duration.zero, (total, app) => total + app.usedDuration);

  Duration get totalLimitDuration =>
      activeApps.fold(Duration.zero, (total, app) => total + app.dailyLimit);

  int get totalUsedMinutes => totalUsedDuration.inMinutes;

  int get totalLimitMinutes => totalLimitDuration.inMinutes;

  Duration get totalRemainingDuration {
    if (totalUsedDuration >= totalLimitDuration) {
      return Duration.zero;
    }
    return totalLimitDuration - totalUsedDuration;
  }

  Duration get totalOverLimitDuration {
    if (totalUsedDuration <= totalLimitDuration) {
      return Duration.zero;
    }
    return totalUsedDuration - totalLimitDuration;
  }

  bool get isWithinTotalLimit =>
      totalLimitDuration == Duration.zero ||
      totalUsedDuration < totalLimitDuration;

  bool get isWithinAllLimits => !hasExceededApp && isWithinTotalLimit;

  double get totalUsageProgress {
    final limitMs = totalLimitDuration.inMilliseconds;
    if (limitMs <= 0) {
      return 0;
    }
    return (totalUsedDuration.inMilliseconds / limitMs).clamp(0.0, 1.0);
  }
}
