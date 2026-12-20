import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';

import 'tracking_test_fakes.dart';

void main() {
  const instagramPackage = 'com.instagram.android';
  const tiktokPackage = 'com.zhiliaoapp.musically';

  group('Tracking Riverpod providers', () {
    test(
      'updates summary and exceeded apps reactively when limit changes',
      () async {
        final now = DateTime(2026, 11, 2, 14, 41);
        final usageRepo = InMemoryUsageRepository(
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 35),
              capturedAt: now,
            ),
            UsageSnapshot(
              packageName: tiktokPackage,
              foregroundDuration: const Duration(minutes: 10),
              capturedAt: now,
            ),
          ],
        );
        final limitRepo = InMemoryLimitRuleRepository();

        final container = ProviderContainer(
          overrides: [
            trackingClockProvider.overrideWithValue(() => now),
            usageRepositoryProvider.overrideWithValue(usageRepo),
            limitRuleRepositoryProvider.overrideWithValue(limitRepo),
          ],
        );
        addTearDown(container.dispose);

        final initialSummary = await container.read(
          trackingSummaryProvider.future,
        );
        expect(initialSummary.totalUsedMinutes, 45);
        expect(initialSummary.totalLimitMinutes, 60);
        expect(container.read(exceededAppsProvider), hasLength(1));
        expect(
          container.read(exceededAppsProvider).single.packageName,
          instagramPackage,
        );

        await container
            .read(limitRulesProvider.notifier)
            .updateDailyLimit(
              packageName: instagramPackage,
              dailyLimitMinutes: 45,
            );

        final updatedSummary = await container.read(
          trackingSummaryProvider.future,
        );
        expect(updatedSummary.totalLimitMinutes, 75);
        expect(updatedSummary.exceededApps, isEmpty);
        expect(container.read(exceededAppsProvider), isEmpty);
      },
    );

    test(
      'keeps existing rules state intact when invalid limit is rejected',
      () async {
        final container = ProviderContainer(
          overrides: [
            usageRepositoryProvider.overrideWithValue(
              InMemoryUsageRepository(),
            ),
            limitRuleRepositoryProvider.overrideWithValue(
              InMemoryLimitRuleRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        final before = await container.read(limitRulesProvider.future);
        expect(before.first.dailyLimitMinutes, 30);

        await expectLater(
          () => container
              .read(limitRulesProvider.notifier)
              .updateDailyLimit(
                packageName: instagramPackage,
                dailyLimitMinutes: 0,
              ),
          throwsRangeError,
        );

        final after = container.read(limitRulesProvider);
        expect(after.hasError, isFalse);
        expect(after.value?.first.dailyLimitMinutes, 30);
      },
    );

    test(
      'toggling enabled pauses tracking and removes app from exceeded list',
      () async {
        final now = DateTime(2026, 11, 2, 15, 0);
        final usageRepo = InMemoryUsageRepository(
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 50),
              capturedAt: now,
            ),
          ],
        );
        final container = ProviderContainer(
          overrides: [
            trackingClockProvider.overrideWithValue(() => now),
            usageRepositoryProvider.overrideWithValue(usageRepo),
            limitRuleRepositoryProvider.overrideWithValue(
              InMemoryLimitRuleRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        final before = await container.read(trackingSummaryProvider.future);
        expect(before.activeAppCount, 2);
        expect(before.exceededApps, hasLength(1));

        await container
            .read(limitRulesProvider.notifier)
            .setTrackingEnabled(packageName: instagramPackage, enabled: false);

        final after = await container.read(trackingSummaryProvider.future);
        expect(after.activeAppCount, 1);
        expect(after.exceededApps, isEmpty);
        expect(after.totalUsedMinutes, 0);
      },
    );

    test(
      'refreshes summary when usage permission changes from denied to granted',
      () async {
        var currentTime = DateTime(2026, 11, 2, 14, 0);
        final usageRepo = InMemoryUsageRepository(
          permissionGranted: false,
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 22),
              capturedAt: currentTime,
            ),
          ],
        );
        final container = ProviderContainer(
          overrides: [
            trackingClockProvider.overrideWithValue(() => currentTime),
            usageRepositoryProvider.overrideWithValue(usageRepo),
            limitRuleRepositoryProvider.overrideWithValue(
              InMemoryLimitRuleRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        final deniedSummary = await container.read(
          trackingSummaryProvider.future,
        );
        expect(deniedSummary.hasUsagePermission, isFalse);
        expect(deniedSummary.totalUsedMinutes, 0);

        usageRepo.permissionGranted = true;
        currentTime = DateTime(2026, 11, 2, 14, 15);
        await container.read(trackingSummaryProvider.notifier).refresh();

        final grantedSummary = await container.read(
          trackingSummaryProvider.future,
        );
        expect(grantedSummary.hasUsagePermission, isTrue);
        expect(grantedSummary.totalUsedMinutes, 22);
        expect(grantedSummary.capturedAt, currentTime);
      },
    );
  });
}
