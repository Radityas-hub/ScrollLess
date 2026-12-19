import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollless/app.dart';
import 'package:scrollless/core/bootstrap/app_bootstrap.dart';
import 'package:scrollless/features/reminder/services/overlay_monitor.dart';
import 'package:scrollless/overlay_dialog_main.dart' show runOverlayDialog;

/// Entry point overlay #20: dipanggil OverlayDialogActivity.
@pragma('vm:entry-point')
Future<void> overlayDialogMain() => runOverlayDialog();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppBootstrap.initialize();
  runApp(const ProviderScope(child: ScrollLessApp()));
  unawaited(OverlayMonitor.instance.startIfEnabled());
}
