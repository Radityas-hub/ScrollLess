import 'package:flutter/foundation.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:usage_stats/usage_stats.dart';

/// Agregasi waktu foreground dari event UsageStats (resume/pause).
///
/// `queryAndAggregateUsageStats` memakai bucket `INTERVAL_BEST` yang tidak
/// dipotong ke rentang query, sehingga angkanya bisa jauh lebih besar dari
/// Digital Wellbeing (terukur 47 menit vs 25 menit pada perangkat uji).
/// Menghitung dari event menghasilkan angka yang sama dengan Digital
/// Wellbeing.
List<UsageSnapshot> aggregateForegroundEvents({
  required List<EventUsageInfo> events,
  required DateTime end,
}) {
  final totals = <String, int>{};
  final resumedAt = <String, int>{};
  final endMs = end.millisecondsSinceEpoch;

  for (final event in events) {
    final packageName = event.packageName;
    if (packageName == null || packageName.isEmpty) continue;

    final timestamp = int.tryParse(event.timeStamp ?? '');
    if (timestamp == null) continue;

    switch (event.eventType) {
      case '1': // ACTIVITY_RESUMED / MOVE_TO_FOREGROUND
        resumedAt[packageName] = timestamp;
      case '2': // ACTIVITY_PAUSED / MOVE_TO_BACKGROUND
        // ACTIVITY_STOPPED sengaja diabaikan: satu paket bisa punya beberapa
        // activity, dan STOPPED salah satunya bukan berarti paket keluar dari
        // foreground. Terverifikasi di perangkat: memakainya memotong durasi
        // hampir separuh (12.1 vs 25.3 menit).
        final started = resumedAt.remove(packageName);
        if (started != null && timestamp > started) {
          totals[packageName] =
              (totals[packageName] ?? 0) + (timestamp - started);
        }
    }
  }

  // Paket yang belum menerima pause sampai akhir rentang tetap dihitung.
  resumedAt.forEach((packageName, started) {
    if (endMs > started) {
      totals[packageName] = (totals[packageName] ?? 0) + (endMs - started);
    }
  });

  return totals.entries
      .map(
        (entry) => UsageSnapshot(
          packageName: entry.key,
          foregroundDuration: Duration(milliseconds: entry.value),
          capturedAt: end,
        ),
      )
      .toList(growable: false);
}

class AndroidUsageRepository implements UsageRepository {
  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> hasUsagePermission() async {
    if (!_isAndroid) return false;
    return await UsageStats.checkUsagePermission() ?? false;
  }

  @override
  Future<void> requestUsagePermission() async {
    if (_isAndroid) await UsageStats.grantUsagePermission();
  }

  @override
  Future<List<UsageSnapshot>> getUsage({
    required DateTime start,
    required DateTime end,
  }) async {
    if (!_isAndroid) return const [];

    final events = await UsageStats.queryEvents(start, end);
    return aggregateForegroundEvents(events: events, end: end);
  }
}
