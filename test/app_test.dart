import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/app.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';

class FakeUsageRepository implements UsageRepository {
  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async => const [];

  @override
  Future<bool> hasUsagePermission() async => false;

  @override
  Future<void> requestUsagePermission() async {}
}

class FakeLimitRuleRepository implements LimitRuleRepository {
  final Map<String, LimitRule> _rules = <String, LimitRule>{};

  @override
  Future<void> delete(String packageName) async {
    _rules.remove(packageName);
  }

  @override
  Future<List<LimitRule>> getAll() async =>
      _rules.values.toList(growable: false);

  @override
  Future<void> save(LimitRule rule) async {
    _rules[rule.packageName] = rule;
  }
}

void main() {
  testWidgets('shows all three feature areas', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(FakeUsageRepository()),
          limitRuleRepositoryProvider.overrideWithValue(
            FakeLimitRuleRepository(),
          ),
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: const ScrollLessApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reminder-tab')));
    await tester.pumpAndSettle();
    expect(find.text('Reminder'), findsWidgets);

    await tester.tap(find.byKey(const Key('progress-tab')));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsWidgets);
  });

  testWidgets('ikon setting membuka halaman Pengaturan berisi overlay', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(FakeUsageRepository()),
          limitRuleRepositoryProvider.overrideWithValue(
            FakeLimitRuleRepository(),
          ),
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: const ScrollLessApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('reminder-tab')));
    await tester.pumpAndSettle();
    expect(find.text('Overlay batas waktu'), findsNothing);

    await tester.tap(find.byKey(const Key('settings-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('settings-screen')), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Overlay batas waktu'), findsOneWidget);
    expect(find.textContaining('Panduan MIUI/POCO'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reminder-screen')), findsOneWidget);
  });

  testWidgets('tap notifikasi memilih tab Reminder', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(FakeUsageRepository()),
          limitRuleRepositoryProvider.overrideWithValue(
            FakeLimitRuleRepository(),
          ),
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: const ScrollLessApp(),
      ),
    );
    await tester.pumpAndSettle();

    NavigationBar navigationBar() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar));

    expect(navigationBar().selectedIndex, 0);

    NotificationService.instance.tappedPayload.value = 'Instagram';
    await tester.pumpAndSettle();

    expect(navigationBar().selectedIndex, 1);
    expect(NotificationService.instance.tappedPayload.value, isNull);
  });

  testWidgets('Edit Limit membuka Set Daily Limit dan menyimpan batas baru', (
    tester,
  ) async {
    final limitRepo = FakeLimitRuleRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(FakeUsageRepository()),
          limitRuleRepositoryProvider.overrideWithValue(limitRepo),
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: const ScrollLessApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-monitored-apps-icon')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('monitored-apps-screen')), findsOneWidget);

    await tester.tap(find.text('Edit Limit').first);
    await tester.pumpAndSettle();

    expect(find.text('Set Daily Limit'), findsOneWidget);
    expect(find.text('A gentle nudge'), findsOneWidget);

    await tester.tap(find.byKey(const Key('limit-preset-45')));
    await tester.pumpAndSettle();

    final saveButton = find.byKey(const Key('save-limit-button'));
    await tester.scrollUntilVisible(saveButton, 150);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('monitored-apps-screen')), findsOneWidget);
    final saved = await limitRepo.getAll();
    expect(saved.single.dailyLimitMinutes, 45);
  });
}
