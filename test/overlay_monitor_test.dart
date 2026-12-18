import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/features/reminder/services/overlay_monitor.dart';

void main() {
  group('nextOverlayLevel', () {
    test('pertama kali melewati limit → level 1', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 31,
          limitMinutes: 30,
          lastOverlayLevel: 0,
          alreadyResponded: false,
        ),
        1,
      );
    });

    test('tepat di limit belum memunculkan overlay', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 30,
          limitMinutes: 30,
          lastOverlayLevel: 0,
          alreadyResponded: false,
        ),
        isNull,
      );
    });

    test('level yang sama tidak memunculkan overlay lagi', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 45,
          limitMinutes: 30,
          lastOverlayLevel: 1,
          alreadyResponded: false,
        ),
        isNull,
      );
    });

    test('mencapai 2x limit → level 2', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 60,
          limitMinutes: 30,
          lastOverlayLevel: 1,
          alreadyResponded: false,
        ),
        2,
      );
    });

    test('interval mengikuti limit aplikasi', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 45,
          limitMinutes: 20,
          lastOverlayLevel: 1,
          alreadyResponded: false,
        ),
        2,
      );
    });

    test('loncat level → level terbaru', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 95,
          limitMinutes: 30,
          lastOverlayLevel: 1,
          alreadyResponded: false,
        ),
        3,
      );
    });

    test('sudah dipilih pengguna → tidak muncul lagi', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 90,
          limitMinutes: 30,
          lastOverlayLevel: 0,
          alreadyResponded: true,
        ),
        isNull,
      );
    });

    test('limit tidak valid → tidak muncul', () {
      expect(
        nextOverlayLevel(
          usageMinutes: 90,
          limitMinutes: 0,
          lastOverlayLevel: 0,
          alreadyResponded: false,
        ),
        isNull,
      );
    });
  });

  test('overlaySeenKey per package dan tanggal', () {
    expect(
      overlaySeenKey('com.instagram.android', DateTime(2026, 12, 18, 20, 15)),
      'overlaySeen:com.instagram.android:2026-12-18',
    );
  });
}
