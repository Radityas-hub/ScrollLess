import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/overlay_settings_card.dart';

void main() {
  testWidgets('kartu overlay menampilkan status dan panduan MIUI', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: OverlaySettingsCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Overlay batas waktu'), findsOneWidget);
    expect(find.text('Overlay nonaktif'), findsOneWidget);
    expect(find.textContaining('Panduan MIUI/POCO'), findsOneWidget);
    expect(find.text('Izinkan overlay'), findsOneWidget);
    expect(find.text('Buka App Info'), findsOneWidget);
  });
}
