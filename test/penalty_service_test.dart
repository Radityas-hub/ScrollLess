import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';

class _InMemoryViolationRepository implements ViolationRepository {
  final Map<String, Violation> _items = <String, Violation>{};

  @override
  Future<void> clear() async => _items.clear();

  @override
  Future<List<Violation>> getAll() async {
    final list = _items.values.toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return list;
  }

  @override
  Future<Violation?> getById(String id) async => _items[id];

  @override
  Future<void> save(Violation violation) async {
    _items[violation.id] = violation;
  }
}

void main() {
  late _InMemoryViolationRepository repo;
  late PenaltyService service;
  final now = DateTime(2026, 11, 2, 14, 41);

  setUp(() {
    repo = _InMemoryViolationRepository();
    service = PenaltyService(repo);
  });

  test('outcome continued mencatat +10 penalty points', () async {
    final violation = await service.recordFromReminderOutcome(
      recordId: 'com.instagram.android:2026-11-02',
      packageName: 'com.instagram.android',
      outcome: ReminderOutcome.continued,
      usageMinutes: 37,
      limitMinutes: 30,
      occurredAt: now,
    );

    expect(violation, isNotNull);
    expect(violation!.id, 'penalty:com.instagram.android:2026-11-02');
    expect(violation.penaltyPoints, PenaltyService.pointsPerViolation);
    expect(violation.overLimitMinutes, 7);
    expect(PenaltyService.totalPoints(await repo.getAll()), 10);
  });

  test(
    'outcome takenBreak, shown, dan demoSimulated tidak memicu penalty',
    () async {
      for (final outcome in [
        ReminderOutcome.takenBreak,
        ReminderOutcome.shown,
        ReminderOutcome.demoSimulated,
      ]) {
        final result = await service.recordFromReminderOutcome(
          recordId: 'com.instagram.android:2026-11-02:${outcome.name}',
          packageName: 'com.instagram.android',
          outcome: outcome,
          usageMinutes: 40,
          limitMinutes: 30,
          occurredAt: now,
        );
        expect(result, isNull);
      }
      expect(await repo.getAll(), isEmpty);
    },
  );

  test(
    'idempotent: recordId yang sama tidak menghasilkan penalty ganda',
    () async {
      const recordId = 'com.instagram.android:2026-11-02';

      final first = await service.recordFromReminderOutcome(
        recordId: recordId,
        packageName: 'com.instagram.android',
        outcome: ReminderOutcome.continued,
        usageMinutes: 35,
        limitMinutes: 30,
        occurredAt: now,
      );
      final duplicate = await service.recordFromReminderOutcome(
        recordId: recordId,
        packageName: 'com.instagram.android',
        outcome: ReminderOutcome.continued,
        usageMinutes: 40,
        limitMinutes: 30,
        occurredAt: now.add(const Duration(minutes: 5)),
      );

      expect(first, isNotNull);
      expect(duplicate, isNull);
      final all = await repo.getAll();
      expect(all, hasLength(1));
      expect(PenaltyService.totalPoints(all), 10);
    },
  );

  test(
    'kelipatan limit berbeda (level 1 & level 2) dicatat terpisah',
    () async {
      await service.recordFromReminderOutcome(
        recordId: 'com.instagram.android:2026-11-02',
        packageName: 'com.instagram.android',
        outcome: ReminderOutcome.continued,
        usageMinutes: 35,
        limitMinutes: 30,
        occurredAt: now,
      );
      await service.recordFromReminderOutcome(
        recordId: 'com.instagram.android:2026-11-02:2',
        packageName: 'com.instagram.android',
        outcome: ReminderOutcome.continued,
        usageMinutes: 62,
        limitMinutes: 30,
        occurredAt: now.add(const Duration(minutes: 30)),
      );

      final all = await repo.getAll();
      expect(all, hasLength(2));
      expect(PenaltyService.totalPoints(all), 20);
    },
  );

  test('usage <= limit menghasilkan overLimitMinutes = 0', () async {
    final violation = await service.recordFromReminderOutcome(
      recordId: 'com.zhiliaoapp.musically:2026-11-02',
      packageName: 'com.zhiliaoapp.musically',
      outcome: ReminderOutcome.continued,
      usageMinutes: 30,
      limitMinutes: 30,
      occurredAt: now,
    );

    expect(violation?.overLimitMinutes, 0);
  });

  test(
    'recordConfirmedViolation menolak poin non-positif dan tetap idempotent',
    () async {
      expect(
        await service.recordConfirmedViolation(
          id: 'invalid',
          packageName: 'com.instagram.android',
          overLimitMinutes: 5,
          penaltyPoints: 0,
        ),
        isNull,
      );

      final saved = await service.recordConfirmedViolation(
        id: 'confirmed:1',
        packageName: 'com.instagram.android',
        overLimitMinutes: -4,
        occurredAt: now,
      );
      expect(saved?.overLimitMinutes, 0);
      expect(
        await service.recordConfirmedViolation(
          id: 'confirmed:1',
          packageName: 'com.instagram.android',
          overLimitMinutes: 10,
        ),
        isNull,
      );
    },
  );

  test('forDate menyaring pelanggaran berdasarkan kalender harian', () async {
    await service.recordConfirmedViolation(
      id: 'v-yesterday',
      packageName: 'com.instagram.android',
      overLimitMinutes: 5,
      occurredAt: DateTime(2026, 11, 1, 22, 0),
    );
    await service.recordConfirmedViolation(
      id: 'v-today',
      packageName: 'com.instagram.android',
      overLimitMinutes: 8,
      occurredAt: DateTime(2026, 11, 2, 10, 0),
    );

    final all = await repo.getAll();
    expect(PenaltyService.forDate(all, DateTime(2026, 11, 2)), hasLength(1));
    expect(PenaltyService.forDate(all, DateTime(2026, 11, 3)), isEmpty);
  });
}
