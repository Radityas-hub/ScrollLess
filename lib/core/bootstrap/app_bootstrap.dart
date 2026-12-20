import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:scrollless/core/config/app_config.dart';
import 'package:scrollless/core/constants/tracked_apps.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/reminder/services/background_task_service.dart';
import 'package:scrollless/features/reminder/services/demo_repositories.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/tracking/services/android_usage_repository.dart';
import 'package:scrollless/features/tracking/services/app_usage_tracking_service.dart';
import 'package:scrollless/features/tracking/services/hive_limit_rule_repository.dart';
import 'package:workmanager/workmanager.dart';

const backgroundLimitCheckTask = 'background-limit-check';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    await Hive.initFlutter();
    _registerHiveAdapters();

    if (task == backgroundLimitCheckTask) {
      // Pemeriksaan latar belakang ini berjalan secara berkala, bukan timer yang tepat per detik.
      // Kita susun repository aslinya di sini, sedangkan logika perhitungannya tetap berada di limit_evaluator.
      await NotificationService.instance.initialize();
      // Semua pemilihan cabang untuk mode demo kita kumpulkan di satu tempat ini saja,
      // jadi jangan menambahkan percabangan demoMode di file lain supaya kode tetap bersih.
      const useDemo = AppConfig.demoMode;
      final UsageRepository usageRepository = useDemo
          ? DemoUsageRepository()
          : AndroidUsageRepository();
      final LimitRuleRepository limitRuleRepository = useDemo
          ? DemoLimitRuleRepository()
          : HiveLimitRuleRepository();
      final notificationsEnabled = await NotificationService.instance
          .areNotificationsEnabled();
      await runBackgroundLimitCheck(
        usageRepository: usageRepository,
        limitRuleRepository: limitRuleRepository,
        history: await ReminderHistoryStore.open(),
        now: DateTime.now(),
        notificationsEnabled: notificationsEnabled,
        outcome: useDemo
            ? ReminderOutcome.demoSimulated
            : ReminderOutcome.shown,
      );
    }
    return true;
  });
}

class AppBootstrap {
  const AppBootstrap._();

  static Future<void> initialize() async {
    await Hive.initFlutter();
    _registerHiveAdapters();
    await _seedDefaultLimitRules();

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await NotificationService.instance.initialize();
      await Workmanager().initialize(callbackDispatcher);
      await BackgroundTaskService.registerLimitCheck();
    }
  }
}

// Waktu aplikasi pertama kali dipasang dan penyimpanan masih kosong, kita isi aturan bawaan
// untuk Instagram dan TikTok selama tiga puluh menit supaya pemeriksaan latar belakang dan overlay langsung bekerja.
Future<void> _seedDefaultLimitRules() async {
  final repository = HiveLimitRuleRepository();
  final existing = await repository.getAll();
  if (existing.isNotEmpty) return;

  for (final app in supportedApps) {
    await repository.save(
      LimitRule(
        packageName: app.packageName,
        appName: app.name,
        dailyLimitMinutes: AppUsageTrackingService.defaultDailyLimitMinutes,
      ),
    );
  }
}

void _registerHiveAdapters() {
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(LimitRuleAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(ViolationAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(ReminderRecordAdapter());
  }
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(ReminderOutcomeAdapter());
  }
  if (!Hive.isAdapterRegistered(4)) {
    Hive.registerAdapter(FocusChallengeSessionAdapter());
  }
}
