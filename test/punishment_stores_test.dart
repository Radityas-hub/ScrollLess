import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('punishment_stores');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ViolationAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(FocusChallengeSessionAdapter());
    }
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('HiveViolationRepository', () {
    const repo = HiveViolationRepository();

    setUp(() async {
      await repo.clear();
    });

    test('mengembalikan daftar kosong saat belum ada pelanggaran', () async {
      expect(await repo.getAll(), isEmpty);
      expect(await repo.getById('missing'), isNull);
    });

    test(
      'save bersifat idempotent dan getAll terurut terbaru lebih dulu',
      () async {
        final older = Violation(
          id: 'penalty:ig:2026-11-01',
          packageName: 'com.instagram.android',
          occurredAt: DateTime(2026, 11, 1, 18, 0),
          overLimitMinutes: 5,
          penaltyPoints: 10,
        );
        final newer = Violation(
          id: 'penalty:tt:2026-11-02',
          packageName: 'com.zhiliaoapp.musically',
          occurredAt: DateTime(2026, 11, 2, 14, 30),
          overLimitMinutes: 12,
          penaltyPoints: 10,
        );

        await repo.save(older);
        await repo.save(newer);
        await repo.save(older);

        final all = await repo.getAll();
        expect(all, hasLength(2));
        expect(all.map((v) => v.id), [newer.id, older.id]);
        expect((await repo.getById(older.id))?.penaltyPoints, 10);
      },
    );

    test('boxName terpisah tidak mencampur data produksi', () async {
      const demoRepo = HiveViolationRepository(boxName: 'demo_violations');
      await demoRepo.clear();

      await demoRepo.save(
        Violation(
          id: 'demo:1',
          packageName: 'com.instagram.android',
          occurredAt: DateTime(2026, 11, 2, 10),
          overLimitMinutes: 2,
          penaltyPoints: 10,
        ),
      );

      expect(await repo.getAll(), isEmpty);
      expect(await demoRepo.getAll(), hasLength(1));
      await demoRepo.clear();
    });
  });

  group('FocusChallengeStore', () {
    late FocusChallengeStore store;

    setUp(() async {
      store = await FocusChallengeStore.open();
      await store.clear();
    });

    test('menyimpan sesi secara idempotent dan mengurutkan desc', () async {
      final first = FocusChallengeSession(
        id: 'fc-1',
        durationSeconds: 300,
        completedAt: DateTime(2026, 11, 1, 9, 0),
        activityLabel: 'Breathe & reset',
      );
      final second = FocusChallengeSession(
        id: 'fc-2',
        durationSeconds: 600,
        completedAt: DateTime(2026, 11, 2, 15, 0),
        activityLabel: 'Stretch & hydrate',
      );

      await store.save(first);
      await store.save(second);
      await store.save(first);

      final list = store.listDesc();
      expect(list, hasLength(2));
      expect(list.map((s) => s.id), ['fc-2', 'fc-1']);
      expect(store.getById('fc-2')?.duration, const Duration(minutes: 10));
    });

    test(
      'memisahkan sesi demo dari hitungan produksi secara default',
      () async {
        final prod = FocusChallengeSession(
          id: 'fc-prod',
          durationSeconds: 300,
          completedAt: DateTime(2026, 11, 2, 10, 0),
          activityLabel: 'Breathe & reset',
        );
        final demo = FocusChallengeSession(
          id: 'fc-demo',
          durationSeconds: 30,
          completedAt: DateTime(2026, 11, 2, 11, 0),
          activityLabel: 'Breathe & reset',
          isDemoSimulated: true,
        );

        await store.save(prod);
        await store.save(demo);

        expect(store.countAll(), 1);
        expect(store.countAll(includeDemo: true), 2);
        expect(store.countForDate(DateTime(2026, 11, 2)), 1);
        expect(store.countForDate(DateTime(2026, 11, 2), includeDemo: true), 2);
        expect(store.countForDate(DateTime(2026, 11, 1)), 0);
      },
    );
  });
}
