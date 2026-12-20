import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';

// Menyimpan titik pemakaian satu hari berupa total menit dari seluruh aplikasi yang dipantau untuk grafik mingguan.
class DailyUsagePoint {
  const DailyUsagePoint({
    required this.date,
    required this.totalMinutes,
    required this.isToday,
  });

  final DateTime date;
  final int totalMinutes;
  final bool isToday;
}

// Ringkasan pemakaian tujuh hari terakhir yang ditampilkan pada kartu grafik mingguan di halaman Insights.
class WeeklyUsageSummary {
  const WeeklyUsageSummary({
    required this.days,
    required this.dailyAverageMinutes,
    required this.combinedDailyLimitMinutes,
  });

  final List<DailyUsagePoint> days;
  final int dailyAverageMinutes;
  final int combinedDailyLimitMinutes;

  DateTime get startDate => days.first.date;
  DateTime get endDate => days.last.date;
  bool get hasAnyUsage => days.any((day) => day.totalMinutes > 0);
}

// Layanan ini merangkum data pemakaian tujuh hari terakhir lewat kontrak repository di folder core
// tanpa menyentuh plugin usage_stats secara langsung.
class WeeklyUsageService {
  const WeeklyUsageService({
    required this.usageRepository,
    required this.limitRuleRepository,
  });

  static const defaultPerAppLimitMinutes = 30;
  static const windowDays = 7;

  final UsageRepository usageRepository;
  final LimitRuleRepository limitRuleRepository;

  Future<WeeklyUsageSummary> loadLast7Days({required DateTime now}) async {
    List<LimitRule> rules = const <LimitRule>[];
    try {
      rules = await limitRuleRepository.getAll();
    } catch (_) {
      rules = const <LimitRule>[];
    }

    final enabledRules = rules.where((r) => r.enabled).toList(growable: false);
    final trackedPackages = enabledRules.isNotEmpty
        ? enabledRules.map((r) => r.packageName).toSet()
        : supportedApps.map((app) => app.packageName).toSet();

    final combinedLimit = enabledRules.isNotEmpty
        ? enabledRules.fold<int>(0, (sum, r) => sum + r.dailyLimitMinutes)
        : supportedApps.length * defaultPerAppLimitMinutes;

    final today = DateTime(now.year, now.month, now.day);
    final days = <DailyUsagePoint>[];
    var totalAcrossWeek = 0;

    for (var offset = windowDays - 1; offset >= 0; offset--) {
      final day = today.subtract(Duration(days: offset));
      final isToday = offset == 0;
      final end = isToday
          ? now
          : DateTime(day.year, day.month, day.day, 23, 59, 59, 999);

      var dayMinutes = 0;
      try {
        final snapshots = await usageRepository.getUsage(start: day, end: end);
        for (final snapshot in snapshots) {
          if (!trackedPackages.contains(snapshot.packageName)) continue;
          dayMinutes += snapshot.foregroundDuration.inMinutes;
        }
      } catch (_) {
        dayMinutes = 0;
      }

      totalAcrossWeek += dayMinutes;
      days.add(
        DailyUsagePoint(date: day, totalMinutes: dayMinutes, isToday: isToday),
      );
    }

    return WeeklyUsageSummary(
      days: List<DailyUsagePoint>.unmodifiable(days),
      dailyAverageMinutes: (totalAcrossWeek / windowDays).round(),
      combinedDailyLimitMinutes: combinedLimit,
    );
  }
}
