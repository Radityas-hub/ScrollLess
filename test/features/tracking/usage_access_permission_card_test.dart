import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/screens/onboarding_permissions_screen.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';
import 'package:scrollless/features/tracking/widgets/usage_access_permission_card.dart';

import 'tracking_test_fakes.dart';

class _AlwaysGrantedNotificationPermission
    extends NotificationPermissionController {
  @override
  Future<bool> build() async => true;

  @override
  Future<void> refresh() async {
    state = const AsyncData(true);
  }
}

void main() {
  testWidgets(
    'UsageAccessPermissionCard requests permission and enables Continue on resume',
    (tester) async {
      final usageRepo = InMemoryUsageRepository(permissionGranted: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            usageRepositoryProvider.overrideWithValue(usageRepo),
            notificationPermissionProvider.overrideWith(
              _AlwaysGrantedNotificationPermission.new,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OnboardingPermissionsScreen(
              usageAccessCard: UsageAccessPermissionCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      FilledButton continueButton() => tester.widget<FilledButton>(
        find.byKey(const Key('onboarding-continue')),
      );

      expect(find.text('Usage Access Permission'), findsOneWidget);
      expect(continueButton().onPressed, isNull);

      final enableUsage = find.descendant(
        of: find.byKey(const Key('usage-access-permission-card')),
        matching: find.text('Enable'),
      );
      await tester.ensureVisible(enableUsage);
      await tester.tap(enableUsage);
      await tester.pumpAndSettle();

      expect(usageRepo.requestPermissionCallCount, 1);

      usageRepo.permissionGranted = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(continueButton().onPressed, isNotNull);
    },
  );
}
