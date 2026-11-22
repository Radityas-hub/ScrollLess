import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/tracking/services/android_usage_repository.dart';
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
      // Eventual check (bukan timer presisi): komposisi concrete repository
      // dilakukan di sini; logika evaluasi murni ada di limit_evaluator.
      await NotificationService.instance.initialize();
      await runBackgroundLimitCheck(
        usageRepository: AndroidUsageRepository(),
        limitRuleRepository: HiveLimitRuleRepository(),
        history: await ReminderHistoryStore.open(),
        now: DateTime.now(),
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

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await NotificationService.instance.initialize();
      await Workmanager().initialize(callbackDispatcher);
    }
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
}
