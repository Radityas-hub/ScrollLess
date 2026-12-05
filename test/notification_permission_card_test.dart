import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/services/notification_settings_opener.dart';
import 'package:scrollless/features/reminder/widgets/notification_permission_card.dart';

class _FakeNotificationPermission extends NotificationPermissionController {
  _FakeNotificationPermission(this._granted, {this.grantOnRequest = true});

  bool _granted;
  final bool grantOnRequest;
  int requestCount = 0;

  @override
  Future<bool> build() async => _granted;

  @override
  Future<void> request() async {
    requestCount++;
    _granted = grantOnRequest;
    state = AsyncData(_granted);
  }

  @override
  Future<void> refresh() async {
    state = AsyncData(_granted);
  }
}

class _FakeSettingsOpener implements NotificationSettingsOpener {
  int calls = 0;

  @override
  Future<void> openNotificationSettings() async {
    calls++;
  }
}

Widget _wrap(
  _FakeNotificationPermission controller,
  _FakeSettingsOpener opener,
) {
  return ProviderScope(
    overrides: [
      notificationPermissionProvider.overrideWith(() => controller),
      notificationSettingsOpenerProvider.overrideWithValue(opener),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(
        body: Padding(
          padding: EdgeInsets.all(16),
          child: NotificationPermissionCard(),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Not enabled lalu Enabled setelah Enable ditekan', (
    tester,
  ) async {
    final controller = _FakeNotificationPermission(false);
    await tester.pumpWidget(_wrap(controller, _FakeSettingsOpener()));
    await tester.pumpAndSettle();

    expect(find.text('Notification Permission'), findsOneWidget);
    expect(find.text('Not enabled'), findsOneWidget);
    expect(find.text('Enable'), findsOneWidget);

    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();

    expect(controller.requestCount, 1);
    expect(find.text('Enabled'), findsNWidgets(2));
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('permission-card-action')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('izin sudah granted: status Enabled dan tombol mati', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(_FakeNotificationPermission(true), _FakeSettingsOpener()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not enabled'), findsNothing);
    expect(find.text('Enabled'), findsNWidgets(2));
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('permission-card-action')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('ditolak: tombol jadi Open Settings dan membuka settings', (
    tester,
  ) async {
    final controller = _FakeNotificationPermission(
      false,
      grantOnRequest: false,
    );
    final opener = _FakeSettingsOpener();
    await tester.pumpWidget(_wrap(controller, opener));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();

    expect(controller.requestCount, 1);
    expect(find.text('Denied'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);

    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();

    expect(opener.calls, 1);
  });
}
