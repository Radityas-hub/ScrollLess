import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';

// Service utama modul tracking yang menggabungkan data pemakaian dari Android dengan aturan batas harian lokal.
class AppUsageTrackingService {
  const AppUsageTrackingService({
    required this.usageRepository,
    required this.limitRuleRepository,
    this.trackedApps = supportedApps,
  });

  static const int defaultDailyLimitMinutes = 30;
  static const int minDailyLimitMinutes = 1;
  static const int maxDailyLimitMinutes = 1440;

  final UsageRepository usageRepository;
  final LimitRuleRepository limitRuleRepository;
  final List<TrackedApp> trackedApps;

  static DateTime startOfDay(DateTime dateTime) =>
      DateTime(dateTime.year, dateTime.month, dateTime.day);

  static void validateDailyLimitMinutes(int dailyLimitMinutes) {
    if (dailyLimitMinutes < minDailyLimitMinutes ||
        dailyLimitMinutes > maxDailyLimitMinutes) {
      throw RangeError.range(
        dailyLimitMinutes,
        minDailyLimitMinutes,
        maxDailyLimitMinutes,
        'dailyLimitMinutes',
        'Daily limit must be between $minDailyLimitMinutes and '
            '$maxDailyLimitMinutes minutes.',
      );
    }
  }

  // Kalau penyimpanan lokal belum memiliki aturan sama sekali, kita tetap mengembalikan batas bawaan
  // tiga puluh menit untuk Instagram dan TikTok supaya tampilan dashboard langsung terisi sejak awal.
  Future<List<LimitRule>> getLimitRules() async {
    final storedRules = await limitRuleRepository.getAll();
    final storedByPackage = <String, LimitRule>{
      for (final rule in storedRules) rule.packageName: rule,
    };

    final merged = <LimitRule>[];
    final includedPackages = <String>{};

    for (final app in trackedApps) {
      final existing = storedByPackage[app.packageName];
      merged.add(
        existing ??
            LimitRule(
              packageName: app.packageName,
              appName: app.name,
              dailyLimitMinutes: defaultDailyLimitMinutes,
            ),
      );
      includedPackages.add(app.packageName);
    }

    for (final rule in storedRules) {
      if (!includedPackages.contains(rule.packageName)) {
        merged.add(rule);
      }
    }

    return List<LimitRule>.unmodifiable(merged);
  }

  Future<LimitRule> saveDailyLimit({
    required String packageName,
    required int dailyLimitMinutes,
  }) async {
    validateDailyLimitMinutes(dailyLimitMinutes);
    final existing = await _requireRule(packageName);
    final updated = LimitRule(
      packageName: existing.packageName,
      appName: existing.appName,
      dailyLimitMinutes: dailyLimitMinutes,
      enabled: existing.enabled,
    );
    await limitRuleRepository.save(updated);
    return updated;
  }

  Future<LimitRule> setTrackingEnabled({
    required String packageName,
    required bool enabled,
  }) async {
    final existing = await _requireRule(packageName);
    final updated = LimitRule(
      packageName: existing.packageName,
      appName: existing.appName,
      dailyLimitMinutes: existing.dailyLimitMinutes,
      enabled: enabled,
    );
    await limitRuleRepository.save(updated);
    return updated;
  }

  // Kita langsung melewati permintaan ke UsageStats kalau izinnya belum aktif supaya tidak menimbulkan error izin di perangkat.
  Future<Map<String, UsageSnapshot>> getTodayUsageMap({DateTime? now}) async {
    final hasPermission = await usageRepository.hasUsagePermission();
    if (!hasPermission) {
      return const <String, UsageSnapshot>{};
    }
    return _fetchTodayUsageMap(now ?? DateTime.now());
  }

  Future<DailyTrackingSummary> getTodaySummary({DateTime? now}) async {
    final currentTime = now ?? DateTime.now();
    final rules = await getLimitRules();
    final hasPermission = await usageRepository.hasUsagePermission();
    return buildSummaryFrom(
      rules: rules,
      hasUsagePermission: hasPermission,
      now: currentTime,
    );
  }

  Future<DailyTrackingSummary> buildSummaryFrom({
    required List<LimitRule> rules,
    required bool hasUsagePermission,
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();
    final usageByPackage = hasUsagePermission
        ? await _fetchTodayUsageMap(currentTime)
        : const <String, UsageSnapshot>{};

    final statuses = rules
        .map((rule) {
          final snapshot = usageByPackage[rule.packageName];
          return AppTrackingStatus(
            rule: rule,
            usedDuration: snapshot?.foregroundDuration ?? Duration.zero,
            capturedAt: snapshot?.capturedAt,
          );
        })
        .toList(growable: false);

    return DailyTrackingSummary(
      apps: statuses,
      capturedAt: currentTime,
      hasUsagePermission: hasUsagePermission,
    );
  }

  Future<List<AppTrackingStatus>> getExceededApps({DateTime? now}) async {
    final summary = await getTodaySummary(now: now);
    return summary.exceededApps;
  }

  Future<LimitRule> _requireRule(String packageName) async {
    final rules = await getLimitRules();
    for (final rule in rules) {
      if (rule.packageName == packageName) {
        return rule;
      }
    }
    throw ArgumentError.value(
      packageName,
      'packageName',
      'Package is not registered for tracking.',
    );
  }

  Future<Map<String, UsageSnapshot>> _fetchTodayUsageMap(DateTime now) async {
    final start = startOfDay(now);
    final snapshots = await usageRepository.getUsage(start: start, end: now);
    final byPackage = <String, UsageSnapshot>{};

    for (final snapshot in snapshots) {
      final duration = snapshot.foregroundDuration.isNegative
          ? Duration.zero
          : snapshot.foregroundDuration;
      final existing = byPackage[snapshot.packageName];
      if (existing == null) {
        byPackage[snapshot.packageName] = UsageSnapshot(
          packageName: snapshot.packageName,
          foregroundDuration: duration,
          capturedAt: snapshot.capturedAt,
        );
      } else {
        final latestCapturedAt =
            snapshot.capturedAt.isAfter(existing.capturedAt)
            ? snapshot.capturedAt
            : existing.capturedAt;
        byPackage[snapshot.packageName] = UsageSnapshot(
          packageName: snapshot.packageName,
          foregroundDuration: existing.foregroundDuration + duration,
          capturedAt: latestCapturedAt,
        );
      }
    }

    return Map<String, UsageSnapshot>.unmodifiable(byPackage);
  }
}
