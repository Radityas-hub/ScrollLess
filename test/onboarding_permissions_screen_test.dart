import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_permissions_screen.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';

class _FakeUsageRepository implements UsageRepository {
  _FakeUsageRepository(this.granted);

  bool granted;

  @override
  Future<bool> hasUsagePermission() async => granted;

  @override
  Future<void> requestUsagePermission() async {
    granted = true;
  }

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async => const [];
}

class _FakeNotificationPermission extends NotificationPermissionController {
  _FakeNotificationPermission(this._granted);

  bool _granted;
  int requestCount = 0;

  @override
  Future<bool> build() async => _granted;

  @override
  Future<void> request() async {
    requestCount++;
    _granted = true;
    state = const AsyncData(true);
  }

  @override
  Future<void> refresh() async {
    state = AsyncData(_granted);
  }
}

void main() {
  Future<_FakeNotificationPermission> pumpScreen(
    WidgetTester tester, {
    required bool usageGranted,
    required bool notificationGranted,
    VoidCallback? onContinue,
  }) async {
    final notification = _FakeNotificationPermission(notificationGranted);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageRepositoryProvider.overrideWithValue(
            _FakeUsageRepository(usageGranted),
          ),
          notificationPermissionProvider.overrideWith(() => notification),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: OnboardingPermissionsScreen(
            usageAccessCard: const SizedBox(
              key: Key('usage-slot'),
              height: 150,
            ),
            onContinue: onContinue,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return notification;
  }

  FilledButton continueButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const Key('onboarding-continue')));

  testWidgets('Continue nonaktif saat izin notifikasi belum granted', (
    tester,
  ) async {
    await pumpScreen(tester, usageGranted: true, notificationGranted: false);

    expect(find.text('Let’s set things up'), findsOneWidget);
    expect(find.text('ScrollLess'), findsOneWidget);
    expect(find.byKey(const Key('usage-slot')), findsOneWidget);
    expect(find.text('Enable both permissions to continue.'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNull);
  });

  testWidgets('Enable notifikasi membuka Continue setelah dua izin granted', (
    tester,
  ) async {
    var continueCount = 0;
    final notification = await pumpScreen(
      tester,
      usageGranted: true,
      notificationGranted: false,
      onContinue: () => continueCount++,
    );

    final enable = find.descendant(
      of: find.byKey(const Key('notification-permission-card')),
      matching: find.text('Enable'),
    );
    await tester.ensureVisible(enable);
    await tester.tap(enable);
    await tester.pumpAndSettle();

    expect(notification.requestCount, 1);
    expect(find.text('Enabled'), findsNWidgets(2));
    expect(continueButton(tester).onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('onboarding-continue')));
    expect(continueCount, 1);
  });

  testWidgets('Continue tetap nonaktif saat Usage Access belum granted', (
    tester,
  ) async {
    await pumpScreen(tester, usageGranted: false, notificationGranted: true);

    expect(continueButton(tester).onPressed, isNull);
  });

  testWidgets(
    'dua izin granted: Continue langsung aktif dan Back memanggil callback',
    (tester) async {
      var backCount = 0;
      final notification = _FakeNotificationPermission(true);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            usageRepositoryProvider.overrideWithValue(
              _FakeUsageRepository(true),
            ),
            notificationPermissionProvider.overrideWith(() => notification),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: OnboardingPermissionsScreen(
              usageAccessCard: const SizedBox(height: 150),
              onBack: () => backCount++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(continueButton(tester).onPressed, isNotNull);

      await tester.ensureVisible(find.byKey(const Key('onboarding-back')));
      await tester.tap(find.byKey(const Key('onboarding-back')));
      expect(backCount, 1);
    },
  );
}
