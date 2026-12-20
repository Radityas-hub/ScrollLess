import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';

// Implementasi penyimpanan lokal berbasis Hive CE untuk seluruh catatan pelanggaran berpoin.
class HiveViolationRepository implements ViolationRepository {
  const HiveViolationRepository({this.boxName = defaultBoxName});

  static const defaultBoxName = 'violations';

  final String boxName;

  Future<Box<Violation>> _box() => Hive.openBox<Violation>(boxName);

  @override
  Future<List<Violation>> getAll() async {
    final box = await _box();
    final items = box.values.toList()
      ..sort((a, b) {
        final byTime = b.occurredAt.compareTo(a.occurredAt);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });
    return items;
  }

  @override
  Future<Violation?> getById(String id) async {
    final box = await _box();
    return box.get(id);
  }

  @override
  Future<void> save(Violation violation) async {
    final box = await _box();
    await box.put(violation.id, violation);
  }

  @override
  Future<void> clear() async {
    final box = await _box();
    await box.clear();
  }
}
