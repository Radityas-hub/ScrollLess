import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/features/tracking/models/tracking_summary.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/screens/monitored_apps_screen.dart';
import 'package:scrollless/features/tracking/screens/tracking_screen.dart';

import 'tracking_test_fakes.dart';

void main() {
  const instagramPackage = 'com.instagram.android';
  const tiktokPackage = 'com.zhiliaoapp.musically';
  final sampleNow = DateTime(2026, 11, 2, 14, 41);

  group('MonitoredAppsScreen (Part 3)', () {
    testWidgets('displays monitored apps, usage, limits, Add App, and banner', (
      tester,
    ) async {
      final usageRepo = InMemoryUsageRepository(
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
        ProviderScope(
          overrides: [
            trackingClockProvider.overrideWithValue(() => sampleNow),
            usageRepositoryProvider.overrideWithValue(usageRepo),
            limitRuleRepositoryProvider.overrideWithValue(
              InMemoryLimitRuleRepository(),
            ),
          ],
          child: const MaterialApp(home: MonitoredAppsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Monitored Apps'), findsOneWidget);
      expect(
        find.text('A little awareness. Healthier habits.'),
        findsOneWidget,
      );
      expect(find.text('2 actively tracked'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);
      expect(find.textContaining('28 min'), findsOneWidget);
      expect(find.textContaining('19 min'), findsOneWidget);
      expect(find.text('Tracking active'), findsNWidgets(2));
      expect(find.text('Add App'), findsOneWidget);
      expect(find.text('Small limits. Big wins.'), findsOneWidget);
    });

    testWidgets('toggles app tracking state and persists to repository', (
      tester,
    ) async {
      final limitRepo = InMemoryLimitRuleRepository();
      final usageRepo = InMemoryUsageRepository(
        snapshots: [
          UsageSnapshot(
            packageName: instagramPackage,
            foregroundDuration: const Duration(minutes: 28),
            capturedAt: sampleNow,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trackingClockProvider.overrideWithValue(() => sampleNow),
            usageRepositoryProvider.overrideWithValue(usageRepo),
            limitRuleRepositoryProvider.overrideWithValue(limitRepo),
          ],
          child: const MaterialApp(home: MonitoredAppsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('toggle-tracking-$instagramPackage')),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 actively tracked'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('monitored-app-card-$instagramPackage')),
          matching: find.text('Tracking paused'),
        ),
        findsOneWidget,
      );

      final persisted = await limitRepo.getAll();
      final instagramRule = persisted.firstWhere(
        (rule) => rule.packageName == instagramPackage,
      );
      expect(instagramRule.enabled, isFalse);
      expect(instagramRule.dailyLimitMinutes, 30);

      // Re-enable tracking
      await tester.tap(
        find.byKey(const Key('toggle-tracking-$instagramPackage')),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 actively tracked'), findsOneWidget);
    });

    testWidgets('invokes onEditLimit callback with selected app status', (
      tester,
    ) async {
      AppTrackingStatus? selectedApp;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trackingClockProvider.overrideWithValue(() => sampleNow),
            usageRepositoryProvider.overrideWithValue(
              InMemoryUsageRepository(),
            ),
            limitRuleRepositoryProvider.overrideWithValue(
              InMemoryLimitRuleRepository(),
            ),
          ],
          child: MaterialApp(
            home: MonitoredAppsScreen(onEditLimit: (app) => selectedApp = app),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('edit-limit-$tiktokPackage')));
      await tester.pumpAndSettle();

      expect(selectedApp, isNotNull);
      expect(selectedApp!.packageName, tiktokPackage);
      expect(selectedApp!.dailyLimitMinutes, 30);
    });

    testWidgets(
      'tapping app card on TrackingScreen opens SetDailyLimitScreen and syncs updates back',
      (tester) async {
        final usageRepo = InMemoryUsageRepository(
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
          ProviderScope(
            overrides: [
              trackingClockProvider.overrideWithValue(() => sampleNow),
              usageRepositoryProvider.overrideWithValue(usageRepo),
              limitRuleRepositoryProvider.overrideWithValue(
                InMemoryLimitRuleRepository(),
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: TrackingScreen())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 apps'), findsOneWidget);
        expect(find.text('of 60 min'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('dashboard-app-card-$tiktokPackage')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('set-daily-limit-screen')), findsOneWidget);

        await tester.tap(find.byKey(const Key('limit-preset-45')));
        await tester.pumpAndSettle();

        final saveButton = find.byKey(const Key('save-limit-button'));
        await tester.scrollUntilVisible(saveButton, 150);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('of 75 min'), findsOneWidget);
      },
    );
  });
}
