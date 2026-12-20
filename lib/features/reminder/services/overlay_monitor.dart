import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/features/punishment/services/punishment_reminder_bridge.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/reminder/services/reminder_outcome_recorder.dart';
import 'package:scrollless/features/tracking/services/android_usage_repository.dart';
import 'package:scrollless/features/tracking/services/hive_limit_rule_repository.dart';

const overlayChannelName = 'scrollless/overlay';
const overlayEnabledKey = 'overlayEnabled';

// Menentukan apakah kelipatan batas harian saat ini sudah perlu memunculkan overlay, atau mengembalikan null kalau belum.
// Aturannya sama seperti notifikasi berulang per kelipatan batas harian, dan melewati level yang sudah ditanggapi pengguna.
int? nextOverlayLevel({
  required int usageMinutes,
  required int limitMinutes,
  required int lastOverlayLevel,
  required bool alreadyResponded,
}) {
  if (alreadyResponded) return null;
  if (limitMinutes <= 0) return null;
  if (usageMinutes <= limitMinutes) return null;
  final level = usageMinutes ~/ limitMinutes;
  if (level <= lastOverlayLevel) return null;
  return level;
}

String overlaySeenKey(String packageName, DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return 'overlaySeen:$packageName:$y-$m-$d';
}

// Pemantau overlay yang berjalan di isolate utama aplikasi.
// Layanan latar belakang di sisi native menjaga proses tetap aktif, sedangkan timer di sini memeriksa
// aplikasi yang sedang terbuka, aturan batas harian di Hive, serta durasi pemakaian sebelum meminta sisi native membuka dialog.
class OverlayMonitor {
  OverlayMonitor._();

  static final instance = OverlayMonitor._();
  static const _channel = MethodChannel(overlayChannelName);
  static const _tickInterval = Duration(seconds: 2);

  Timer? _timer;
  bool _busy = false;
  bool _handlerRegistered = false;

  void _ensureHandler() {
    if (_handlerRegistered) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<Object?> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onOverlayOutcome') return null;
    final args = Map<String, dynamic>.from(call.arguments as Map);
    final recordId = args['recordId'] as String?;
    final packageName = args['packageName'] as String?;
    final outcomeName = args['outcome'] as String?;
    if (recordId == null || packageName == null || outcomeName == null) {
      return null;
    }
    final outcome = outcomeName == 'takenBreak'
        ? ReminderOutcome.takenBreak
        : ReminderOutcome.continued;
    await const ReminderOutcomeRecorder(
      onRecorded: handleRecordedReminderOutcome,
    ).record(recordId: recordId, packageName: packageName, outcome: outcome);
    return null;
  }

  Future<bool> isEnabled() async {
    try {
      final meta = await Hive.openBox<dynamic>(reminderMetaBoxName);
      return meta.get(overlayEnabledKey) == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canDrawOverlays() async {
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod<void>('openOverlaySettings');
    } catch (_) {
      // Kalau channel platform belum tersedia, misalnya saat pengujian berjalan, kita lewati saja.
    }
  }

  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } catch (_) {
      // Kalau channel platform belum tersedia, misalnya saat pengujian berjalan, kita lewati saja.
    }
  }

  Future<void> setEnabled(bool enabled) async {
    _ensureHandler();
    try {
      final meta = await Hive.openBox<dynamic>(reminderMetaBoxName);
      await meta.put(overlayEnabledKey, enabled);
    } catch (_) {
      // Biarkan saja karena status tampilan tetap diperbarui oleh pemanggil.
    }
    await _syncEnabledToNative(enabled);
    if (enabled) {
      await _startService();
      _startTimer();
    } else {
      _stopTimer();
      await _stopService();
    }
  }

  Future<void> startIfEnabled() async {
    _ensureHandler();
    final enabled = await isEnabled();
    await _syncEnabledToNative(enabled);
    if (!enabled) return;
    if (!await canDrawOverlays()) return;
    await _startService();
    _startTimer();
  }

  Future<void> _syncEnabledToNative(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setOverlayEnabled', {
        'enabled': enabled,
      });
    } catch (_) {
      // Kalau channel platform belum tersedia, misalnya saat pengujian berjalan, kita lewati saja.
    }
  }

  Future<void> _startService() async {
    try {
      await _channel.invokeMethod<void>('startMonitorService');
    } catch (_) {
      // Lewati apabila channel platform tidak tersedia di lingkungan saat ini.
    }
  }

  Future<void> _stopService() async {
    try {
      await _channel.invokeMethod<void>('stopMonitorService');
    } catch (_) {
      // Lewati apabila channel platform tidak tersedia di lingkungan saat ini.
    }
  }

  void _startTimer() {
    _timer ??= Timer.periodic(_tickInterval, (_) => _tick());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      await _checkOnce();
    } catch (_) {
      // Kalau gagal pada putaran ini, kita coba lagi otomatis pada jadwal pemeriksaan berikutnya.
    } finally {
      _busy = false;
    }
  }

  Future<void> _checkOnce() async {
    if (!await canDrawOverlays()) return;
    if (await _invokeBool('isOverlayShowing')) return;

    final pkg = await _invokeString('getForegroundPackage');
    if (pkg == null || pkg.isEmpty) return;

    LimitRule? rule;
    for (final candidate in await HiveLimitRuleRepository().getAll()) {
      if (candidate.packageName == pkg && candidate.enabled) {
        rule = candidate;
        break;
      }
    }
    if (rule == null) return;

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final snapshots = await AndroidUsageRepository().getUsage(
      start: startOfDay,
      end: now,
    );
    UsageSnapshot? snapshot;
    for (final candidate in snapshots) {
      if (candidate.packageName == pkg) {
        snapshot = candidate;
        break;
      }
    }
    if (snapshot == null) return;

    final usedMinutes = snapshot.foregroundDuration.inMinutes;
    final limitMinutes = rule.dailyLimitMinutes;
    if (limitMinutes <= 0 || usedMinutes <= limitMinutes) return;
    final level = usedMinutes ~/ limitMinutes;

    final meta = await Hive.openBox<dynamic>(reminderMetaBoxName);
    final seenKey = overlaySeenKey(pkg, now);
    final seenLevel = (meta.get(seenKey) as int?) ?? 0;
    final history = await ReminderHistoryStore.open();
    final recordId = ReminderRecord.idForLevel(
      packageName: pkg,
      date: now,
      level: level,
    );
    final existing = history.getById(recordId);
    final alreadyResponded =
        existing != null && existing.outcome != ReminderOutcome.shown;

    final nextLevel = nextOverlayLevel(
      usageMinutes: usedMinutes,
      limitMinutes: limitMinutes,
      lastOverlayLevel: seenLevel,
      alreadyResponded: alreadyResponded,
    );
    if (nextLevel == null) {
      if (alreadyResponded && level > seenLevel) {
        await meta.put(seenKey, level);
      }
      return;
    }

    if (existing == null) {
      await history.save(
        ReminderRecord(
          id: recordId,
          packageName: pkg,
          notifiedAt: now,
          usageMinutes: usedMinutes,
          limitMinutes: limitMinutes,
          outcome: ReminderOutcome.shown,
        ),
      );
    }

    final shown = await _invokeBool('showOverlay', {
      'packageName': pkg,
      'appName': rule.appName,
      'usageMinutes': usedMinutes,
      'limitMinutes': limitMinutes,
      'recordId': recordId,
    });
    if (shown) {
      await meta.put(seenKey, nextLevel);
    }
  }

  Future<bool> _invokeBool(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> _invokeString(String method) async {
    try {
      return await _channel.invokeMethod<String>(method);
    } catch (_) {
      return null;
    }
  }
}
