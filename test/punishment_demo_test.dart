import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/services/demo_punishment_service.dart';
import 'package:scrollless/features/punishment/services/focus_challenge_store.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';
import 'package:scrollless/features/punishment/widgets/punishment_demo_card.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('punishment_demo_test');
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

  test('DemoPunishmentService mensimulasikan penalty & focus tanpa menyentuh box produksi', () async {
    const prodViolations = HiveViolationRepository();
    const demoViolations = HiveViolationRepository(boxName: 'demo_violations');
    final prodFocus = await FocusChallengeStore.open();
    final demoFocus = await FocusChallengeStore.open(
      boxName: 'demo_focus_challenges',
    );
    await prodViolations.clear();
    await demoViolations.clear();
    await prodFocus.clear();
    await demoFocus.clear();

    final demoService = DemoPunishmentService(
      violationRepository: demoViolations,
      focusStore: demoFocus,
    );
    final now = DateTime(2026, 11, 2, 16, 0);

    final violation = await demoService.simulateContinuedViolation(now: now);
    final session = await demoService.simulateCompletedFocus(now: now);

    expect(violation?.penaltyPoints, 10);
    expect(session.isDemoSimulated, isTrue);
    expect(await demoViolations.getAll(), hasLength(1));
    expect(demoFocus.countAll(includeDemo: true), 1);

    expect(await prodViolations.getAll(), isEmpty);
    expect(prodFocus.countAll(includeDemo: true), 0);

    await demoService.resetDemoData();
    expect(await demoViolations.getAll(), isEmpty);
    expect(demoFocus.countAll(includeDemo: true), 0);
  });

  testWidgets('PunishmentDemoCard memicu ketiga tombol simulasi', (
    tester,
  ) async {
    var violationTapped = false;
    var focusTapped = false;
    var resetTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PunishmentDemoCard(
            onSimulateViolation: () => violationTapped = true,
            onSimulateFocus: () => focusTapped = true,
            onResetDemo: () => resetTapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('demo-simulate-violation')));
    await tester.tap(find.byKey(const Key('demo-simulate-focus')));
    await tester.tap(find.byKey(const Key('demo-reset-data')));

    expect(violationTapped, isTrue);
    expect(focusTapped, isTrue);
    expect(resetTapped, isTrue);
  });
}
