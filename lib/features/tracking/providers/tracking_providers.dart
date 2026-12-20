import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/services/android_usage_repository.dart';
import 'package:scrollless/features/tracking/services/app_usage_tracking_service.dart';
import 'package:scrollless/features/tracking/services/hive_limit_rule_repository.dart';

// Kumpulan provider Riverpod untuk modul tracking.
// Sumber waktu kita pisahkan ke provider sendiri supaya saat pengujian tidak bergantung pada jam sistem.
final trackingClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

// Kedua provider repository ini juga dipakai oleh modul Punishment untuk menghitung grafik mingguan,
// jadi nama dan kontraknya kita jaga supaya tetap sama.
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

// Controller untuk mengecek dan meminta izin Usage Access di halaman onboarding serta banner dashboard.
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

// Controller ini menyimpan perubahan batas menit harian dan sakelar aktif atau jeda untuk setiap aplikasi.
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

// Controller yang menggabungkan status izin, aturan batas harian, dan durasi pemakaian hari ini untuk tampilan tracking.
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
