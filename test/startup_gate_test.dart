import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/onboarding/providers/onboarding_providers.dart';
import 'package:scrollless/features/onboarding/widgets/onboarding_permissions_flow.dart';
import 'package:scrollless/features/onboarding/widgets/startup_gate.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/tracking/providers/tracking_providers.dart';

class _FakeOnboardingCompletion extends OnboardingCompletionController {
  _FakeOnboardingCompletion(this.value);

  bool value;

  @override
  Future<bool> build() async => value;

  @override
  Future<void> complete() async {
    value = true;
    state = const AsyncData(true);
  }
}

class _FailingOnboardingCompletion extends OnboardingCompletionController {
  @override
  Future<bool> build() async => throw StateError('hive tidak tersedia');
}

class _FakeNotificationPermission extends NotificationPermissionController {
  @override
  Future<bool> build() async => true;
}

class _FakeUsageRepository implements UsageRepository {
  @override
  Future<bool> hasUsagePermission() async => true;

  @override
  Future<void> requestUsagePermission() async {}

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async => const [];
}

Widget _gate(
  OnboardingCompletionController controller, {
  WidgetBuilder? onboardingBuilder,
}) {
  return ProviderScope(
    overrides: [onboardingCompletedProvider.overrideWith(() => controller)],
    child: MaterialApp(
      theme: AppTheme.light,
      home: StartupGate(
        onboardingBuilder:
            onboardingBuilder ??
            (_) => const Scaffold(body: Text('ONBOARDING')),
        homeBuilder: (_) => const Scaffold(body: Text('HOME')),
      ),
    ),
  );
}

void main() {
  testWidgets('flag belum ada: tampil onboarding', (tester) async {
    await tester.pumpWidget(_gate(_FakeOnboardingCompletion(false)));
    await tester.pumpAndSettle();

    expect(find.text('ONBOARDING'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
  });

  testWidgets('flag sudah ada: langsung Home', (tester) async {
    await tester.pumpWidget(_gate(_FakeOnboardingCompletion(true)));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('ONBOARDING'), findsNothing);
  });

  testWidgets('complete() mengganti layar ke Home', (tester) async {
    final controller = _FakeOnboardingCompletion(false);
    await tester.pumpWidget(
      _gate(
        controller,
        onboardingBuilder: (context) => Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () =>
                  ref.read(onboardingCompletedProvider.notifier).complete(),
              child: const Text('ONBOARDING'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ONBOARDING'));
    await tester.pumpAndSettle();

    expect(controller.value, isTrue);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('gagal membaca Hive: fallback ke Home', (tester) async {
    await tester.pumpWidget(_gate(_FailingOnboardingCompletion()));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('Continue di flow menyimpan flag lalu Home', (tester) async {
    final completion = _FakeOnboardingCompletion(false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(() => completion),
          notificationPermissionProvider.overrideWith(
            _FakeNotificationPermission.new,
          ),
          usageRepositoryProvider.overrideWithValue(_FakeUsageRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: StartupGate(
            onboardingBuilder: (_) => const OnboardingPermissionsFlow(
              usageAccessCard: SizedBox(key: Key('usage-slot'), height: 150),
            ),
            homeBuilder: (_) => const Scaffold(body: Text('HOME')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Let’s set things up'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('onboarding-continue')))
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();

    expect(completion.value, isTrue);
    expect(find.text('HOME'), findsOneWidget);
  });
}
