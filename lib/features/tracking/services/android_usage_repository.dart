import 'package:flutter/foundation.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:usage_stats/usage_stats.dart';

// Kita menghitung total waktu penggunaan foreground langsung dari urutan event resume dan pause UsageStats.
// Metode queryAndAggregateUsageStats memakai bucket INTERVAL_BEST yang tidak terpotong ke rentang waktu,
// sehingga angkanya sering jauh lebih tinggi daripada Digital Wellbeing di perangkat uji,
// sedangkan menghitung dari event menghasilkan durasi yang sama persis dengan Digital Wellbeing.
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
        // Event ACTIVITY_STOPPED sengaja tidak kita hitung karena satu aplikasi bisa memiliki
        // beberapa activity sekaligus, sehingga satu activity berhenti bukan berarti aplikasinya keluar dari layar.
        // Waktu diuji langsung di ponsel, memasukkan event ini sempat memotong durasi hampir setengahnya.
        final started = resumedAt.remove(packageName);
        if (started != null && timestamp > started) {
          totals[packageName] =
              (totals[packageName] ?? 0) + (timestamp - started);
        }
    }
  }

  // Kalau sampai akhir rentang pemeriksaan aplikasinya belum menerima event pause, durasinya tetap kita hitung sampai waktu akhir.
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
