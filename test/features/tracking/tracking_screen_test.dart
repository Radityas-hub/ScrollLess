import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/screens/tracking_screen.dart';

import 'tracking_test_fakes.dart';

void main() {
  const instagramPackage = 'com.instagram.android';
  const tiktokPackage = 'com.zhiliaoapp.musically';
  final sampleNow = DateTime(2026, 11, 2, 14, 41);

  Widget buildSubject({
    required InMemoryUsageRepository usageRepo,
    required InMemoryLimitRuleRepository limitRepo,
    DateTime Function()? clock,
  }) {
    return ProviderScope(
      overrides: [
        trackingClockProvider.overrideWithValue(clock ?? () => sampleNow),
        usageRepositoryProvider.overrideWithValue(usageRepo),
        limitRuleRepositoryProvider.overrideWithValue(limitRepo),
      ],
      child: const MaterialApp(home: Scaffold(body: TrackingScreen())),
    );
  }

  group('TrackingScreen (Figma Home Dashboard)', () {
    testWidgets(
      'renders greeting, banner, ring totals, per-app cards, focus CTA, and mini stats',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final usageRepo = InMemoryUsageRepository(
          permissionGranted: true,
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 28),
              capturedAt: sampleNow,
            ),
            UsageSnapshot(
              packageName: tiktokPackage,
              foregroundDuration: const Duration(minutes: 19),
              capturedAt: sampleNow,
            ),
          ],
        );

        await tester.pumpWidget(
          buildSubject(
            usageRepo: usageRepo,
            limitRepo: InMemoryLimitRuleRepository(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Good afternoon'), findsOneWidget);
        expect(find.text('Monday, November 2, 2026'), findsOneWidget);
        expect(
          find.byKey(const Key('usage-permission-granted-banner')),
          findsOneWidget,
        );
        expect(find.text('Ready for a\nmindful break?'), findsOneWidget);
        expect(find.text("Today's screen time"), findsOneWidget);
        expect(find.text('2 apps'), findsOneWidget);
        expect(find.text('Within your limit'), findsOneWidget);
        expect(find.text('13 min'), findsOneWidget);
        expect(find.text('remaining today'), findsOneWidget);
        expect(find.text('of 60 min'), findsOneWidget);
        expect(find.text('Instagram'), findsOneWidget);
        expect(find.text('TikTok'), findsOneWidget);
        expect(find.textContaining('28 min / 30 min'), findsOneWidget);
        expect(find.textContaining('19 min / 30 min'), findsOneWidget);
        expect(find.text('Start Focus Challenge'), findsOneWidget);
        expect(find.text('Current streak'), findsOneWidget);
        expect(find.text('Penalty points'), findsOneWidget);
        expect(find.text('Breaks today'), findsOneWidget);
      },
    );

    testWidgets(
      'auto-refreshes permission and usage when returning from Android Settings',
      (tester) async {
        final usageRepo = InMemoryUsageRepository(
          permissionGranted: false,
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 18),
              capturedAt: sampleNow,
            ),
          ],
        );

        await tester.pumpWidget(
          buildSubject(
            usageRepo: usageRepo,
            limitRepo: InMemoryLimitRuleRepository(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Usage Access belum aktif'), findsOneWidget);
        expect(
          find.byKey(const Key('open-usage-settings-button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('open-usage-settings-button')));
        await tester.pumpAndSettle();
        expect(usageRepo.requestPermissionCallCount, 1);

        // User grants permission in Android Settings and returns to ScrollLess.
        usageRepo.permissionGranted = true;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('usage-permission-granted-banner')),
          findsOneWidget,
        );
        expect(find.textContaining('18 min / 30 min'), findsOneWidget);
      },
    );

    testWidgets('shows over-limit state when an app exceeds its daily limit', (
      tester,
    ) async {
      final usageRepo = InMemoryUsageRepository(
        permissionGranted: true,
        snapshots: [
          UsageSnapshot(
            packageName: instagramPackage,
            foregroundDuration: const Duration(minutes: 40),
            capturedAt: sampleNow,
          ),
          UsageSnapshot(
            packageName: tiktokPackage,
            foregroundDuration: const Duration(minutes: 30),
            capturedAt: sampleNow,
          ),
        ],
      );

      await tester.pumpWidget(
        buildSubject(
          usageRepo: usageRepo,
          limitRepo: InMemoryLimitRuleRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Over your limit'), findsOneWidget);
      expect(find.text('10 min'), findsOneWidget);
      expect(find.text('over daily limit'), findsOneWidget);
    });

    testWidgets('reloads updated usage on pull-to-refresh', (tester) async {
      final usageRepo = InMemoryUsageRepository(
        permissionGranted: true,
        snapshots: [
          UsageSnapshot(
            packageName: instagramPackage,
            foregroundDuration: const Duration(minutes: 5),
            capturedAt: sampleNow,
          ),
        ],
      );

      await tester.pumpWidget(
        buildSubject(
          usageRepo: usageRepo,
          limitRepo: InMemoryLimitRuleRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('5 min / 30 min'), findsOneWidget);

      usageRepo.snapshots = [
        UsageSnapshot(
          packageName: instagramPackage,
          foregroundDuration: const Duration(minutes: 25),
          capturedAt: sampleNow.add(const Duration(minutes: 20)),
        ),
      ];

      await tester.fling(
        find.byKey(const Key('tracking-screen')),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('25 min / 30 min'), findsOneWidget);
    });
  });
}
