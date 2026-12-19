import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/core/models/focus_challenge_session.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/punishment/providers/punishment_providers.dart';
import 'package:scrollless/features/punishment/screens/penalty_history_screen.dart';
import 'package:scrollless/features/punishment/widgets/penalty_history_card.dart';

void main() {
  final sampleViolations = List<Violation>.generate(
    6,
    (index) => Violation(
      id: 'penalty:ig:$index',
      packageName: index.isEven
          ? 'com.instagram.android'
          : 'com.zhiliaoapp.musically',
      occurredAt: DateTime(2026, 11, 2, 18 - index, 0),
      overLimitMinutes: 5 + index,
      penaltyPoints: 10,
    ),
  );

  group('PenaltyHistoryCard', () {
    testWidgets('menampilkan empty state saat belum ada pelanggaran', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: PenaltyHistoryCard(violations: AsyncData(<Violation>[])),
          ),
        ),
      );

      expect(find.text('Penalty history'), findsOneWidget);
      expect(find.text('No penalty points yet'), findsOneWidget);
    });

    testWidgets('membatasi 5 item terbaru dan memanggil onViewAll', (
      tester,
    ) async {
      var viewedAll = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PenaltyHistoryCard(
                violations: AsyncData(sampleViolations),
                onViewAll: () => viewedAll = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Instagram'), findsWidgets);
      expect(find.text('TikTok'), findsWidgets);
      expect(find.text('+10 pts'), findsNWidgets(5));
      expect(find.text('Showing latest 5 of 6'), findsOneWidget);

      await tester.tap(find.byKey(const Key('penalty-history-view-all')));
      expect(viewedAll, isTrue);
    });
  });

  group('PenaltyHistoryScreen', () {
    testWidgets(
      'menampilkan total penalty points, daftar lengkap, dan membuka Focus Challenge',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              violationListProvider.overrideWith(
                (ref) async => sampleViolations.take(2).toList(),
              ),
              focusChallengeListProvider.overrideWith(
                (ref) async => const <FocusChallengeSession>[],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const PenaltyHistoryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Penalty History'), findsOneWidget);
        expect(find.textContaining('20'), findsWidgets);
        expect(find.text('2 violations'), findsOneWidget);
        expect(find.text('How penalty points work'), findsOneWidget);

        await tester.tap(find.byKey(const Key('penalty-screen-start-focus')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('focus-challenge-screen')), findsOneWidget);
      },
    );
  });
}
