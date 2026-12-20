import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';
import 'package:scrollless/features/punishment/models/punishment_summary.dart';
import 'package:scrollless/features/punishment/services/daily_streak_calculator.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';
import 'package:scrollless/features/punishment/services/weekly_usage_service.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';

/// Sumber waktu yang dapat di-override pada unit/widget test.
final punishmentNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Kontrak penyimpanan violation (memakai box terpisah pada DEMO_MODE agar
/// data simulasi tidak mencampur data produksi).
final violationRepositoryProvider = Provider<ViolationRepository>(
  (ref) => const HiveViolationRepository(
    boxName: AppConfig.demoMode
        ? 'demo_violations'
        : HiveViolationRepository.defaultBoxName,
  ),
);

final penaltyServiceProvider = Provider<PenaltyService>(
  (ref) => PenaltyService(ref.watch(violationRepositoryProvider)),
);

/// Store sesi Focus Challenge yang selesai (box terpisah pada DEMO_MODE).
final focusChallengeStoreProvider = FutureProvider<FocusChallengeStore>(
  (ref) => FocusChallengeStore.open(
    boxName: AppConfig.demoMode
        ? 'demo_focus_challenges'
        : FocusChallengeStore.defaultBoxName,
  ),
);

/// Daftar pelanggaran berpoin terurut terbaru lebih dulu.
final violationListProvider = FutureProvider<List<Violation>>((ref) {
  return ref.watch(violationRepositoryProvider).getAll();
});

/// Daftar sesi Focus Challenge yang selesai terurut terbaru lebih dulu.
final focusChallengeListProvider = FutureProvider<List<FocusChallengeSession>>((
  ref,
) async {
  final store = await ref.watch(focusChallengeStoreProvider.future);
  return store.listDesc(includeDemo: AppConfig.demoMode);
});

/// Ringkasan pemakaian 7 hari terakhir untuk kartu Weekly Usage di Insights.
final weeklyUsageProvider = FutureProvider<WeeklyUsageSummary>((ref) async {
  ref.watch(limitRulesProvider);
  final service = WeeklyUsageService(
    usageRepository: ref.watch(usageRepositoryProvider),
    limitRuleRepository: ref.watch(limitRuleRepositoryProvider),
  );
  return service.loadLast7Days(now: ref.watch(punishmentNowProvider)());
});

/// Ringkasan statistik gamifikasi (streak, breaks, focus challenges, penalty).
///
/// Dirancang agar dapat dikonsumsi langsung oleh tab Progress (Insights)
/// maupun Home Dashboard (Dev 1).
final punishmentSummaryProvider = FutureProvider<PunishmentSummary>((
  ref,
) async {
  final violations = await ref.watch(violationListProvider.future);
  final focusSessions = await ref.watch(focusChallengeListProvider.future);

  List<ReminderRecord> reminders = const <ReminderRecord>[];
  try {
    reminders = await ref.watch(historyListProvider.future);
  } catch (_) {
    reminders = const <ReminderRecord>[];
  }

  Iterable<DateTime> activeDays = const <DateTime>[];
  try {
    final weekly = await ref.watch(weeklyUsageProvider.future);
    activeDays = weekly.days
        .where((day) => day.totalMinutes > 0)
        .map((day) => day.date);
  } catch (_) {
    activeDays = const <DateTime>[];
  }

  return calculatePunishmentSummary(
    violations: violations,
    reminders: reminders,
    focusSessions: focusSessions,
    now: ref.watch(punishmentNowProvider)(),
    activeDays: activeDays,
    includeDemo: AppConfig.demoMode,
  );
});
