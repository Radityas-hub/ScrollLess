import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/providers/focus_challenge_controller.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/screens/focus_challenge_screen.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';

void main() {
  late Directory tempDir;
  final fixedNow = DateTime(2026, 11, 2, 14, 41);

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('focus_screen_test');
    Hive.init(tempDir.path);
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

  setUp(() async {
    final store = await FocusChallengeStore.open();
    await store.clear();
  });

  testWidgets('pilih durasi & aktivitas, lalu start, pause, dan reset timer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [punishmentNowProvider.overrideWithValue(() => fixedNow)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FocusChallengeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('focus-timer-text')), findsOneWidget);
    expect(find.text('5:00'), findsOneWidget);
    expect(find.text('Start Focus Challenge'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus-preset-10m')));
    await tester.pump();
    expect(find.text('10:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus-activity-Eyes off screen')));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('focus-active-activity'))).data,
      'Eyes off screen',
    );

    await tester.tap(find.byKey(const Key('focus-primary-button')));
    await tester.pump();
    expect(find.text('Pause'), findsOneWidget);
    expect(find.byKey(const Key('focus-reset-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus-primary-button')));
    await tester.pump();
    expect(find.text('Resume Challenge'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus-reset-button')));
    await tester.pump();
    expect(find.text('Start Focus Challenge'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);
  });

  testWidgets(
    'menyelesaikan challenge menampilkan banner sukses dan riwayat sesi',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer(
        overrides: [punishmentNowProvider.overrideWithValue(() => fixedNow)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const FocusChallengeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final controller = container.read(
        focusChallengeControllerProvider.notifier,
      );
      controller.start();
      await tester.runAsync(() => controller.completeNow());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('focus-completed-banner')), findsOneWidget);
      expect(find.text('Start Another Challenge'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);
    },
  );
}
