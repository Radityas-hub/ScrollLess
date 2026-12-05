import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/features/onboarding/services/onboarding_store.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('onboarding_store_test');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    final store = await OnboardingStore.open();
    await store.reset();
  });

  test('default: onboarding belum selesai', () async {
    final store = await OnboardingStore.open();
    expect(store.isCompleted(), isFalse);
  });

  test('markCompleted tersimpan di box', () async {
    final store = await OnboardingStore.open();
    await store.markCompleted();

    expect(store.isCompleted(), isTrue);
    final box = await Hive.openBox<dynamic>(onboardingBoxName);
    expect(box.get(onboardingCompletedKey), isTrue);
  });

  test('reset mengembalikan status belum selesai', () async {
    final store = await OnboardingStore.open();
    await store.markCompleted();
    await store.reset();

    expect(store.isCompleted(), isFalse);
  });
}
