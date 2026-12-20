import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/features/tracking/services/app_usage_tracking_service.dart';

import 'tracking_test_fakes.dart';

void main() {
  const instagramPackage = 'com.instagram.android';
  const tiktokPackage = 'com.zhiliaoapp.musically';
  final sampleNow = DateTime(2026, 11, 2, 14, 41, 30);

  group('AppUsageTrackingService.startOfDay', () {
    test('normalizes any time of day to local midnight', () {
      final lateNight = DateTime(2026, 11, 2, 23, 59, 59, 999);
      expect(
        AppUsageTrackingService.startOfDay(lateNight),
        DateTime(2026, 11, 2),
      );
    });
  });

  group('AppUsageTrackingService limit rules', () {
    test(
      'returns default 30-minute enabled rules when storage is empty',
      () async {
        final service = AppUsageTrackingService(
          usageRepository: InMemoryUsageRepository(),
          limitRuleRepository: InMemoryLimitRuleRepository(),
        );

        final rules = await service.getLimitRules();

        expect(rules, hasLength(2));
        expect(rules[0].packageName, instagramPackage);
        expect(rules[0].appName, 'Instagram');
        expect(rules[0].dailyLimitMinutes, 30);
        expect(rules[0].enabled, isTrue);

        expect(rules[1].packageName, tiktokPackage);
        expect(rules[1].appName, 'TikTok');
        expect(rules[1].dailyLimitMinutes, 30);
        expect(rules[1].enabled, isTrue);
      },
    );

    test(
      'merges persisted rules with defaults and keeps extra rules',
      () async {
        final repo = InMemoryLimitRuleRepository([
          const LimitRule(
            packageName: instagramPackage,
            appName: 'Instagram',
            dailyLimitMinutes: 45,
            enabled: false,
          ),
          const LimitRule(
            packageName: 'com.google.android.youtube',
            appName: 'YouTube',
            dailyLimitMinutes: 60,
          ),
        ]);
        final service = AppUsageTrackingService(
          usageRepository: InMemoryUsageRepository(),
          limitRuleRepository: repo,
        );

        final rules = await service.getLimitRules();

        expect(rules, hasLength(3));
        expect(rules[0].packageName, instagramPackage);
        expect(rules[0].dailyLimitMinutes, 45);
        expect(rules[0].enabled, isFalse);
        expect(rules[1].packageName, tiktokPackage);
        expect(rules[1].dailyLimitMinutes, 30);
        expect(rules[1].enabled, isTrue);
        expect(rules[2].packageName, 'com.google.android.youtube');
        expect(rules[2].dailyLimitMinutes, 60);
      },
    );

    test(
      'saveDailyLimit updates minutes while preserving enabled flag',
      () async {
        final repo = InMemoryLimitRuleRepository([
          const LimitRule(
            packageName: instagramPackage,
            appName: 'Instagram',
            dailyLimitMinutes: 30,
            enabled: false,
          ),
        ]);
        final service = AppUsageTrackingService(
          usageRepository: InMemoryUsageRepository(),
          limitRuleRepository: repo,
        );

        final updated = await service.saveDailyLimit(
          packageName: instagramPackage,
          dailyLimitMinutes: 90,
        );

        expect(updated.dailyLimitMinutes, 90);
        expect(updated.enabled, isFalse);

        final reloaded = await service.getLimitRules();
        expect(reloaded.first.dailyLimitMinutes, 90);
        expect(reloaded.first.enabled, isFalse);
      },
    );

    test('saveDailyLimit validates boundary and invalid values', () async {
      final service = AppUsageTrackingService(
        usageRepository: InMemoryUsageRepository(),
        limitRuleRepository: InMemoryLimitRuleRepository(),
      );

      await expectLater(
        () => service.saveDailyLimit(
          packageName: instagramPackage,
          dailyLimitMinutes: 0,
        ),
        throwsRangeError,
      );
      await expectLater(
        () => service.saveDailyLimit(
          packageName: instagramPackage,
          dailyLimitMinutes: -5,
        ),
        throwsRangeError,
      );
      await expectLater(
        () => service.saveDailyLimit(
          packageName: instagramPackage,
          dailyLimitMinutes: 1441,
        ),
        throwsRangeError,
      );

      final minSaved = await service.saveDailyLimit(
        packageName: instagramPackage,
        dailyLimitMinutes: 1,
      );
      expect(minSaved.dailyLimitMinutes, 1);

      final maxSaved = await service.saveDailyLimit(
        packageName: instagramPackage,
        dailyLimitMinutes: 1440,
      );
      expect(maxSaved.dailyLimitMinutes, 1440);
    });

    test(
      'throws ArgumentError when saving or toggling unknown package',
      () async {
        final service = AppUsageTrackingService(
          usageRepository: InMemoryUsageRepository(),
          limitRuleRepository: InMemoryLimitRuleRepository(),
        );

        await expectLater(
          () => service.saveDailyLimit(
            packageName: 'com.unknown.app',
            dailyLimitMinutes: 30,
          ),
          throwsArgumentError,
        );
        await expectLater(
          () => service.setTrackingEnabled(
            packageName: 'com.unknown.app',
            enabled: false,
          ),
          throwsArgumentError,
        );
      },
    );

    test('setTrackingEnabled toggles flag while preserving minutes', () async {
      final service = AppUsageTrackingService(
        usageRepository: InMemoryUsageRepository(),
        limitRuleRepository: InMemoryLimitRuleRepository(),
      );

      await service.saveDailyLimit(
        packageName: tiktokPackage,
        dailyLimitMinutes: 45,
      );
      final paused = await service.setTrackingEnabled(
        packageName: tiktokPackage,
        enabled: false,
      );
      expect(paused.enabled, isFalse);
      expect(paused.dailyLimitMinutes, 45);

      final resumed = await service.setTrackingEnabled(
        packageName: tiktokPackage,
        enabled: true,
      );
      expect(resumed.enabled, isTrue);
      expect(resumed.dailyLimitMinutes, 45);
    });
  });

  group('AppUsageTrackingService usage summary & exceeded apps', () {
    test(
      'skips usage query and returns zero durations without permission',
      () async {
        final usageRepo = InMemoryUsageRepository(
          permissionGranted: false,
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 40),
              capturedAt: sampleNow,
            ),
          ],
        );
        final service = AppUsageTrackingService(
          usageRepository: usageRepo,
          limitRuleRepository: InMemoryLimitRuleRepository(),
        );

        final summary = await service.getTodaySummary(now: sampleNow);

        expect(usageRepo.getUsageCallCount, 0);
        expect(summary.hasUsagePermission, isFalse);
        expect(summary.totalUsedDuration, Duration.zero);
        expect(summary.totalLimitMinutes, 60);
        expect(summary.exceededApps, isEmpty);
      },
    );

    test(
      'computes totals, remaining time, and progress within limits',
      () async {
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
            UsageSnapshot(
              packageName: 'com.android.settings',
              foregroundDuration: const Duration(minutes: 50),
              capturedAt: sampleNow,
            ),
          ],
        );
        final service = AppUsageTrackingService(
          usageRepository: usageRepo,
          limitRuleRepository: InMemoryLimitRuleRepository(),
        );

        final summary = await service.getTodaySummary(now: sampleNow);

        expect(usageRepo.lastStart, DateTime(2026, 11, 2));
        expect(usageRepo.lastEnd, sampleNow);
        expect(summary.hasUsagePermission, isTrue);
        expect(summary.activeAppCount, 2);
        expect(summary.totalUsedMinutes, 47);
        expect(summary.totalLimitMinutes, 60);
        expect(summary.totalRemainingDuration, const Duration(minutes: 13));
        expect(summary.totalOverLimitDuration, Duration.zero);
        expect(summary.isWithinTotalLimit, isTrue);
        expect(summary.isWithinAllLimits, isTrue);
        expect(summary.hasExceededApp, isFalse);
        expect(summary.totalUsageProgress, closeTo(47 / 60, 0.0001));
      },
    );

    test('flags exact-limit and over-limit apps even when total is under combined limit', () async {
      final usageRepo = InMemoryUsageRepository(
        snapshots: [
          UsageSnapshot(
            packageName: instagramPackage,
            foregroundDuration: const Duration(minutes: 35),
            capturedAt: sampleNow,
          ),
          UsageSnapshot(
            packageName: tiktokPackage,
            foregroundDuration: const Duration(minutes: 5),
            capturedAt: sampleNow,
          ),
        ],
      );
      final service = AppUsageTrackingService(
        usageRepository: usageRepo,
        limitRuleRepository: InMemoryLimitRuleRepository(),
      );

      final summary = await service.getTodaySummary(now: sampleNow);
      final exceeded = await service.getExceededApps(now: sampleNow);

      expect(summary.totalUsedMinutes, 40);
      expect(summary.totalLimitMinutes, 60);
      expect(summary.isWithinTotalLimit, isTrue);
      expect(summary.hasExceededApp, isTrue);
      expect(summary.isWithinAllLimits, isFalse);
      expect(exceeded, hasLength(1));
      expect(exceeded.single.packageName, instagramPackage);
      expect(exceeded.single.overLimitDuration, const Duration(minutes: 5));
      expect(exceeded.single.remainingDuration, Duration.zero);
      expect(exceeded.single.usageProgress, 1.0);
    });

    test(
      'treats exact equality usedDuration == dailyLimit as over limit',
      () async {
        final usageRepo = InMemoryUsageRepository(
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 30),
              capturedAt: sampleNow,
            ),
          ],
        );
        final service = AppUsageTrackingService(
          usageRepository: usageRepo,
          limitRuleRepository: InMemoryLimitRuleRepository(),
        );

        final exceeded = await service.getExceededApps(now: sampleNow);

        expect(exceeded, hasLength(1));
        expect(exceeded.single.isOverLimit, isTrue);
        expect(exceeded.single.overLimitDuration, Duration.zero);
      },
    );

    test('excludes paused apps from active totals and exceeded list', () async {
      final usageRepo = InMemoryUsageRepository(
        snapshots: [
          UsageSnapshot(
            packageName: instagramPackage,
            foregroundDuration: const Duration(minutes: 90),
            capturedAt: sampleNow,
          ),
          UsageSnapshot(
            packageName: tiktokPackage,
            foregroundDuration: const Duration(minutes: 10),
            capturedAt: sampleNow,
          ),
        ],
      );
      final limitRepo = InMemoryLimitRuleRepository([
        const LimitRule(
          packageName: instagramPackage,
          appName: 'Instagram',
          dailyLimitMinutes: 30,
          enabled: false,
        ),
      ]);
      final service = AppUsageTrackingService(
        usageRepository: usageRepo,
        limitRuleRepository: limitRepo,
      );

      final summary = await service.getTodaySummary(now: sampleNow);

      expect(summary.apps, hasLength(2));
      expect(summary.activeAppCount, 1);
      expect(summary.totalUsedMinutes, 10);
      expect(summary.totalLimitMinutes, 30);
      expect(summary.exceededApps, isEmpty);
      expect(summary.isWithinAllLimits, isTrue);
    });

    test(
      'aggregates duplicate snapshots and clamps negative durations',
      () async {
        final earlier = sampleNow.subtract(const Duration(minutes: 5));
        final usageRepo = InMemoryUsageRepository(
          snapshots: [
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 12),
              capturedAt: earlier,
            ),
            UsageSnapshot(
              packageName: instagramPackage,
              foregroundDuration: const Duration(minutes: 8),
              capturedAt: sampleNow,
            ),
            UsageSnapshot(
              packageName: tiktokPackage,
              foregroundDuration: const Duration(minutes: -10),
              capturedAt: sampleNow,
            ),
          ],
        );
        final service = AppUsageTrackingService(
          usageRepository: usageRepo,
          limitRuleRepository: InMemoryLimitRuleRepository(),
        );

        final summary = await service.getTodaySummary(now: sampleNow);

        expect(summary.apps[0].usedMinutes, 20);
        expect(summary.apps[0].capturedAt, sampleNow);
        expect(summary.apps[1].usedDuration, Duration.zero);
      },
    );
  });
}
