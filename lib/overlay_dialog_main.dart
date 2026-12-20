import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/widgets/limit_reached_dialog.dart';

// Bagian ini menjalankan tampilan LimitReachedDialog di dalam Activity transparan
// yang muncul di atas aplikasi lain. Fungsi ini dipanggil dari overlayDialogMain di main.dart.
const _channel = MethodChannel('scrollless/overlay_dialog');

Future<void> runOverlayDialog() async {
  WidgetsFlutterBinding.ensureInitialized();

  var appName = 'Aplikasi';
  var usageMinutes = 0;
  var limitMinutes = 30;
  try {
    final payload =
        await _channel.invokeMapMethod<String, dynamic>('getPayload') ??
        const <String, dynamic>{};
    appName = payload['appName'] as String? ?? appName;
    usageMinutes = (payload['usageMinutes'] as num?)?.toInt() ?? usageMinutes;
    limitMinutes = (payload['limitMinutes'] as num?)?.toInt() ?? limitMinutes;
  } catch (_) {
    // Kalau data payload gagal dibaca dari sisi native, kita pakai nilai bawaan saja supaya dialog tetap bisa tampil.
  }

  runApp(
    _OverlayDialogApp(
      appName: appName,
      usageMinutes: usageMinutes,
      limitMinutes: limitMinutes,
    ),
  );
}

class _OverlayDialogApp extends StatelessWidget {
  const _OverlayDialogApp({
    required this.appName,
    required this.usageMinutes,
    required this.limitMinutes,
  });

  final String appName;
  final int usageMinutes;
  final int limitMinutes;

  Future<void> _finish({required bool takenBreak}) async {
    try {
      await _channel.invokeMethod<void>('finishOverlay', {
        'takenBreak': takenBreak,
      });
    } catch (_) {
      // Kalau channel gagal dihubungi, pengguna tetap bisa menutup layar ini lewat tombol kembali dari sistem Android.
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        backgroundColor: AppColors.textPrimary.withValues(alpha: 0.55),
        body: LimitReachedDialog(
          appName: appName,
          usageMinutes: usageMinutes,
          limitMinutes: limitMinutes,
          onTakeBreak: () => _finish(takenBreak: true),
          onContinue: () => _finish(takenBreak: false),
        ),
      ),
    );
  }
}
