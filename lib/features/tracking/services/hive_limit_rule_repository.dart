import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';

// Penyimpanan lokal untuk aturan batas harian menggunakan Hive CE.
// Box limit_rules ini juga ikut dibaca oleh modul Reminder dan perhitungan grafik mingguan di modul Punishment.
class HiveLimitRuleRepository implements LimitRuleRepository {
  static const boxName = 'limit_rules';

  Future<Box<LimitRule>> _box() => Hive.openBox<LimitRule>(boxName);

  @override
  Future<void> delete(String packageName) async {
    final box = await _box();
    await box.delete(packageName);
  }

  @override
  Future<List<LimitRule>> getAll() async {
    final box = await _box();
    return box.values.toList(growable: false);
  }

  @override
  Future<void> save(LimitRule rule) async {
    final box = await _box();
    await box.put(rule.packageName, rule);
  }
}
