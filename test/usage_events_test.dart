import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/features/tracking/services/android_usage_repository.dart';
import 'package:usage_stats/usage_stats.dart';

void main() {
  final base = DateTime(2026, 12, 4, 10);
  final end = base.add(const Duration(hours: 1));
  final baseMs = base.millisecondsSinceEpoch;

  EventUsageInfo event(String type, Duration at, {String? packageName}) {
    return EventUsageInfo(
      eventType: type,
      timeStamp: '${baseMs + at.inMilliseconds}',
      packageName: packageName,
    );
  }

  test('resume lalu pause → durasi sesuai selisih', () {
    final snapshots = aggregateForegroundEvents(
      events: [
        event('1', Duration.zero, packageName: 'com.instagram.android'),
        event(
          '2',
          const Duration(minutes: 5),
          packageName: 'com.instagram.android',
        ),
      ],
      end: end,
    );

    expect(snapshots, hasLength(1));
    expect(snapshots.single.packageName, 'com.instagram.android');
    expect(snapshots.single.foregroundDuration, const Duration(minutes: 5));
  });

  test('resume tanpa pause → dihitung sampai akhir rentang', () {
    final snapshots = aggregateForegroundEvents(
      events: [event('1', Duration.zero, packageName: 'com.instagram.android')],
      end: base.add(const Duration(minutes: 7)),
    );

    expect(snapshots.single.foregroundDuration, const Duration(minutes: 7));
  });

  test('pause tanpa resume → tidak dihitung', () {
    final snapshots = aggregateForegroundEvents(
      events: [
        event(
          '2',
          const Duration(minutes: 3),
          packageName: 'com.instagram.android',
        ),
      ],
      end: end,
    );

    expect(snapshots, isEmpty);
  });

  test('event tanpa package (layar) diabaikan', () {
    final snapshots = aggregateForegroundEvents(
      events: [
        event('1', Duration.zero),
        event('2', const Duration(minutes: 4)),
      ],
      end: end,
    );

    expect(snapshots, isEmpty);
  });

  test('dua paket dihitung terpisah', () {
    final snapshots = aggregateForegroundEvents(
      events: [
        event('1', Duration.zero, packageName: 'com.instagram.android'),
        event(
          '2',
          const Duration(minutes: 2),
          packageName: 'com.instagram.android',
        ),
        event(
          '1',
          const Duration(minutes: 10),
          packageName: 'com.zhiliaoapp.musically',
        ),
        event(
          '2',
          const Duration(minutes: 13),
          packageName: 'com.zhiliaoapp.musically',
        ),
      ],
      end: end,
    );

    final byPackage = {
      for (final s in snapshots) s.packageName: s.foregroundDuration,
    };
    expect(byPackage['com.instagram.android'], const Duration(minutes: 2));
    expect(byPackage['com.zhiliaoapp.musically'], const Duration(minutes: 3));
  });

  test('activity stopped tidak menutup interval', () {
    final snapshots = aggregateForegroundEvents(
      events: [
        event('1', Duration.zero, packageName: 'com.instagram.android'),
        event(
          '23',
          const Duration(minutes: 4),
          packageName: 'com.instagram.android',
        ),
      ],
      end: base.add(const Duration(minutes: 10)),
    );

    // STOPPED diabaikan; interval ditutup oleh PAUSED atau akhir rentang.
    expect(snapshots.single.foregroundDuration, const Duration(minutes: 10));
  });
}
