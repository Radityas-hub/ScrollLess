import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/services/android_usage_repository.dart';
import 'package:scrollless/features/tracking/services/app_usage_tracking_service.dart';
import 'package:scrollless/features/tracking/services/hive_limit_rule_repository.dart';

// Provider Riverpod modul tracking (Dev 1).
// Clock dipisah jadi provider sendiri biar waktu test nggak tergantung jam sistem.
final trackingClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

// Dipakai bareng sama modul Punishment (WeeklyUsageService) — jangan ganti nama provider ini.
final usageRepositoryProvider = Provider<UsageRepository>(
  (ref) => AndroidUsageRepository(),
);

final limitRuleRepositoryProvider = Provider<LimitRuleRepository>(
  (ref) => HiveLimitRuleRepository(),
);

final appUsageTrackingServiceProvider = Provider<AppUsageTrackingService>(
  (ref) => AppUsageTrackingService(
    usageRepository: ref.watch(usageRepositoryProvider),
    limitRuleRepository: ref.watch(limitRuleRepositoryProvider),
  ),
);

// Controller izin Usage Access; dipanggil di onboarding dan banner dashboard.
class UsagePermissionController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref.read(usageRepositoryProvider).hasUsagePermission();
  }

  Future<void> request() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(usageRepositoryProvider);
      await repository.requestUsagePermission();
      return repository.hasUsagePermission();
    });
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      ref.read(usageRepositoryProvider).hasUsagePermission,
    );
  }
}

final usagePermissionProvider =
    AsyncNotifierProvider<UsagePermissionController, bool>(
      UsagePermissionController.new,
    );

// Controller aturan batas harian (simpan menit & toggle aktif/pause).
class LimitRulesController extends AsyncNotifier<List<LimitRule>> {
  @override
  Future<List<LimitRule>> build() {
    return ref.read(appUsageTrackingServiceProvider).getLimitRules();
  }

  Future<LimitRule> updateDailyLimit({
    required String packageName,
    required int dailyLimitMinutes,
  }) async {
    AppUsageTrackingService.validateDailyLimitMinutes(dailyLimitMinutes);
    final service = ref.read(appUsageTrackingServiceProvider);
    final saved = await service.saveDailyLimit(
      packageName: packageName,
      dailyLimitMinutes: dailyLimitMinutes,
    );
    final rules = await service.getLimitRules();
    if (ref.mounted) {
      state = AsyncData(rules);
    }
    return saved;
  }

  Future<LimitRule> setTrackingEnabled({
    required String packageName,
    required bool enabled,
  }) async {
    final service = ref.read(appUsageTrackingServiceProvider);
    final saved = await service.setTrackingEnabled(
      packageName: packageName,
      enabled: enabled,
    );
    final rules = await service.getLimitRules();
    if (ref.mounted) {
      state = AsyncData(rules);
    }
    return saved;
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      ref.read(appUsageTrackingServiceProvider).getLimitRules,
    );
  }
}

final limitRulesProvider =
    AsyncNotifierProvider<LimitRulesController, List<LimitRule>>(
      LimitRulesController.new,
    );

// Gabungan status izin + rule limit + durasi pakai hari ini untuk UI tracking.
class TrackingSummaryController extends AsyncNotifier<DailyTrackingSummary> {
  @override
  Future<DailyTrackingSummary> build() async {
    final hasPermission = await ref.watch(usagePermissionProvider.future);
    final rules = await ref.watch(limitRulesProvider.future);
    final now = ref.read(trackingClockProvider)();
    return ref
        .read(appUsageTrackingServiceProvider)
        .buildSummaryFrom(
          rules: rules,
          hasUsagePermission: hasPermission,
          now: now,
        );
  }

  Future<void> refresh() async {
    await ref.read(usagePermissionProvider.notifier).refresh();
    if (!ref.mounted) {
      return;
    }
    state = await AsyncValue.guard(() async {
      final hasPermission = await ref.read(usagePermissionProvider.future);
      final rules = await ref.read(limitRulesProvider.future);
      final now = ref.read(trackingClockProvider)();
      return ref
          .read(appUsageTrackingServiceProvider)
          .buildSummaryFrom(
            rules: rules,
            hasUsagePermission: hasPermission,
            now: now,
          );
    });
  }
}

final trackingSummaryProvider =
    AsyncNotifierProvider<TrackingSummaryController, DailyTrackingSummary>(
      TrackingSummaryController.new,
    );

final exceededAppsProvider = Provider<List<AppTrackingStatus>>((ref) {
  final summary = ref.watch(trackingSummaryProvider).value;
  if (summary == null) {
    return const <AppTrackingStatus>[];
  }
  return summary.exceededApps;
});
