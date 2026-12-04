import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';

/// Repository simulasi KHUSUS DEMO_MODE (`--dart-define=DEMO_MODE=true`).
///
/// Data kalengan (Instagram 32/30 menit), tidak pernah menyentuh plugin
/// Android maupun Hive produksi. Dipakai HANYA lewat satu cabang komposisi
/// di `callbackDispatcher` — dilarang meng-if demo di tempat lain.
class DemoUsageRepository implements UsageRepository {
  @override
  Future<bool> hasUsagePermission() async => true;

  @override
  Future<void> requestUsagePermission() async {}

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async {
    return [
      UsageSnapshot(
        packageName: 'com.instagram.android',
        foregroundDuration: const Duration(minutes: 32),
        capturedAt: end,
      ),
    ];
  }
}

/// Rule kalengan untuk demo: Instagram, limit 30 menit, enabled.
class DemoLimitRuleRepository implements LimitRuleRepository {
  static const demoRule = LimitRule(
    packageName: 'com.instagram.android',
    appName: 'Instagram',
    dailyLimitMinutes: 30,
  );

  @override
  Future<List<LimitRule>> getAll() async => const [demoRule];

  @override
  Future<void> save(LimitRule rule) async {}

  @override
  Future<void> delete(String packageName) async {}
}
