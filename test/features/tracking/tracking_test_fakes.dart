import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';

class InMemoryUsageRepository implements UsageRepository {
  InMemoryUsageRepository({
    this.permissionGranted = true,
    this.snapshots = const <UsageSnapshot>[],
  });

  bool permissionGranted;
  List<UsageSnapshot> snapshots;
  int getUsageCallCount = 0;
  int requestPermissionCallCount = 0;
  DateTime? lastStart;
  DateTime? lastEnd;

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async {
    getUsageCallCount++;
    lastStart = start;
    lastEnd = end;
    return snapshots;
  }

  @override
  Future<bool> hasUsagePermission() async => permissionGranted;

  @override
  Future<void> requestUsagePermission() async {
    requestPermissionCallCount++;
  }
}

class InMemoryLimitRuleRepository implements LimitRuleRepository {
  InMemoryLimitRuleRepository([Iterable<LimitRule> initial = const []]) {
    for (final rule in initial) {
      _storage[rule.packageName] = rule;
    }
  }

  final Map<String, LimitRule> _storage = <String, LimitRule>{};

  @override
  Future<void> delete(String packageName) async {
    _storage.remove(packageName);
  }

  @override
  Future<List<LimitRule>> getAll() async {
    return _storage.values.toList(growable: false);
  }

  @override
  Future<void> save(LimitRule rule) async {
    _storage[rule.packageName] = rule;
  }
}
