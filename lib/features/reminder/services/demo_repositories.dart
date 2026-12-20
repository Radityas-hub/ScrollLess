import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';

// Repository simulasi khusus untuk mode demo dengan data contoh Instagram tiga puluh dua dari tiga puluh menit.
// Kelas ini tidak menyentuh plugin Android maupun penyimpanan asli, dan hanya dipakai di satu cabang komposisi dalam callbackDispatcher.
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

// Aturan bawaan khusus mode demo untuk Instagram dengan batas tiga puluh menit dalam keadaan aktif.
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
