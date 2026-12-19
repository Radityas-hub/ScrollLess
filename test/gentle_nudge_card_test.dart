import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/gentle_nudge_card.dart';

void main() {
  testWidgets('menampilkan teks preview sesuai aplikasi dan limit', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: GentleNudgeCard(appName: 'Instagram', limitMinutes: 30),
        ),
      ),
    );

    expect(find.text('A gentle nudge'), findsOneWidget);
    expect(find.text('REMINDER PREVIEW'), findsOneWidget);
    expect(find.text('ScrollLess · At 30 min of Instagram'), findsOneWidget);
    expect(find.text('Time for a little break?'), findsOneWidget);
    expect(
      find.text('Your daily limit is reached. Let\'s reset.'),
      findsOneWidget,
    );
  });
}
