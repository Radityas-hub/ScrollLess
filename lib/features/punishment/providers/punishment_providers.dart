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

// Sumber waktu saat ini yang bisa kita ganti dengan waktu tetap ketika menjalankan pengujian unit atau widget.
final punishmentNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

// Penyimpanan pelanggaran memakai nama box terpisah saat mode demo aktif supaya data simulasi tidak bercampur dengan data asli.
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

// Penyimpanan sesi Focus Challenge yang selesai, juga memakai box terpisah saat mode demo.
final focusChallengeStoreProvider = FutureProvider<FocusChallengeStore>(
  (ref) => FocusChallengeStore.open(
    boxName: AppConfig.demoMode
        ? 'demo_focus_challenges'
        : FocusChallengeStore.defaultBoxName,
  ),
);

// Daftar pelanggaran berpoin yang sudah diurutkan dari waktu paling baru ke paling lama.
final violationListProvider = FutureProvider<List<Violation>>((ref) {
  return ref.watch(violationRepositoryProvider).getAll();
});

// Daftar sesi Focus Challenge yang sudah selesai diurutkan dari yang terbaru.
final focusChallengeListProvider = FutureProvider<List<FocusChallengeSession>>((
  ref,
) async {
  final store = await ref.watch(focusChallengeStoreProvider.future);
  return store.listDesc(includeDemo: AppConfig.demoMode);
});

// Ringkasan pemakaian tujuh hari terakhir untuk kartu grafik mingguan di halaman Insights.
final weeklyUsageProvider = FutureProvider<WeeklyUsageSummary>((ref) async {
  ref.watch(limitRulesProvider);
  final service = WeeklyUsageService(
    usageRepository: ref.watch(usageRepositoryProvider),
    limitRuleRepository: ref.watch(limitRuleRepositoryProvider),
  );
  return service.loadLast7Days(now: ref.watch(punishmentNowProvider)());
});

// Ringkasan statistik gamifikasi meliputi streak harian, jeda berhasil, tantangan fokus, dan poin penalti
// yang langsung dipakai oleh halaman Insights dan baris statistik di Home Dashboard.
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
