package com.scrollless.app

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activity transparan yang menjalankan LimitReachedDialog Flutter (#19) di
 * atas aplikasi lain. Entry point Dart: overlayDialogMain (lib/main.dart).
 */
class OverlayDialogActivity : FlutterActivity() {
    private val channelName = "scrollless/overlay_dialog"
    private var closed = false

    override fun getDartEntrypointFunctionName(): String = "overlayDialogMain"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        OverlayBridge.markShown()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPayload" -> result.success(
                        mapOf(
                            "packageName" to (intent.getStringExtra(EXTRA_PACKAGE) ?: ""),
                            "appName" to (intent.getStringExtra(EXTRA_APP_NAME) ?: ""),
                            "usageMinutes" to intent.getIntExtra(EXTRA_USAGE_MINUTES, 0),
                            "limitMinutes" to intent.getIntExtra(EXTRA_LIMIT_MINUTES, 30),
                            "recordId" to (intent.getStringExtra(EXTRA_RECORD_ID) ?: ""),
                        ),
                    )
                    "finishOverlay" -> {
                        val takenBreak = call.argument<Boolean>("takenBreak") ?: false
                        reportClosed(if (takenBreak) "takenBreak" else "continued")
                        if (takenBreak) {
                            // Bawa pengguna keluar dari Instagram atau TikTok ke layar utama ponsel agar jeda benar-benar terasa.
                            try {
                                startActivity(
                                    Intent(Intent.ACTION_MAIN).apply {
                                        addCategory(Intent.CATEGORY_HOME)
                                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    },
                                )
                            } catch (_: Throwable) {
                                // Kalau launcher tidak bisa dibuka, cukup tutup overlay saja.
                            }
                        }
                        finish()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onStop() {
        super.onStop()
        if (!isFinishing) finish()
    }

    override fun onDestroy() {
        reportClosed("") // ditutup tanpa memilih (Home/Back); record tetap shown
        super.onDestroy()
    }

    private fun reportClosed(outcome: String) {
        if (closed) return
        closed = true
        OverlayBridge.onOverlayClosed(
            packageName = intent.getStringExtra(EXTRA_PACKAGE) ?: "",
            recordId = intent.getStringExtra(EXTRA_RECORD_ID) ?: "",
            outcome = outcome,
        )
    }

    companion object {
        const val EXTRA_PACKAGE = "overlay_pkg"
        const val EXTRA_APP_NAME = "overlay_app_name"
        const val EXTRA_USAGE_MINUTES = "overlay_usage_minutes"
        const val EXTRA_LIMIT_MINUTES = "overlay_limit_minutes"
        const val EXTRA_RECORD_ID = "overlay_record_id"
    }
}
