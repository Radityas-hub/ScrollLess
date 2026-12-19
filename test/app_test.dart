import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/app.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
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

void main() {
  testWidgets('shows all three feature areas', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(FakeUsageRepository()),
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

  testWidgets('Edit Limit membuka Set Daily Limit', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(FakeUsageRepository()),
          historyListProvider.overrideWith(
            (ref) async => const <ReminderRecord>[],
          ),
        ],
        child: const ScrollLessApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Limit').first);
    await tester.pumpAndSettle();

    expect(find.text('Set Daily Limit'), findsOneWidget);
    expect(find.text('A gentle nudge'), findsOneWidget);
  });
}
