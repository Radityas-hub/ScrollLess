package com.scrollless.app

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Jembatan native untuk overlay #20: channel, status overlay, peluncur
 * Activity dialog, dan pengiriman outcome ke engine Flutter utama. */
object OverlayBridge {
    private const val CHANNEL_NAME = "scrollless/overlay"

    @Volatile
    var mainChannel: MethodChannel? = null

    @Volatile
    private var overlayShowing: Boolean = false

    /** Pasang channel overlay pada engine utama. Dipanggil sekali oleh MainEngine. */
    fun configure(engine: FlutterEngine, context: Context) {
        val appContext = context.applicationContext
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        mainChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "canDrawOverlays" -> result.success(
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                        Settings.canDrawOverlays(appContext),
                )
                "openOverlaySettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        appContext.startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:${appContext.packageName}"),
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                    }
                    result.success(null)
                }
                "openAppSettings" -> {
                    appContext.startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${appContext.packageName}"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                    result.success(null)
                }
                "startMonitorService" -> {
                    try {
                        val intent = Intent(appContext, OverlayMonitorService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            appContext.startForegroundService(intent)
                        } else {
                            appContext.startService(intent)
                        }
                    } catch (_: Throwable) {
                        // Service mungkin sudah berjalan (engine dibuat oleh service).
                    }
                    result.success(null)
                }
                "stopMonitorService" -> {
                    appContext.stopService(Intent(appContext, OverlayMonitorService::class.java))
                    result.success(null)
                }
                "setOverlayEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    OverlayPrefs.setEnabled(appContext, enabled)
                    result.success(null)
                }
                "getForegroundPackage" -> result.success(foregroundPackage(appContext))
                "isOverlayShowing" -> result.success(isOverlayShowing())
                "showOverlay" -> {
                    val pkg = call.argument<String>("packageName") ?: ""
                    val appName = call.argument<String>("appName") ?: ""
                    val usageMinutes = call.argument<Int>("usageMinutes") ?: 0
                    val limitMinutes = call.argument<Int>("limitMinutes") ?: 30
                    val recordId = call.argument<String>("recordId") ?: ""
                    result.success(
                        if (pkg.isEmpty() || recordId.isEmpty()) {
                            false
                        } else {
                            showOverlay(
                                context = appContext,
                                packageName = pkg,
                                appName = appName,
                                usageMinutes = usageMinutes,
                                limitMinutes = limitMinutes,
                                recordId = recordId,
                            )
                        },
                    )
                }
                else -> result.notImplemented()
            }
        }
    }

    fun isOverlayShowing(): Boolean = overlayShowing

    fun markShown() {
        overlayShowing = true
    }

    fun showOverlay(
        context: Context,
        packageName: String,
        appName: String,
        usageMinutes: Int,
        limitMinutes: Int,
        recordId: String,
    ): Boolean {
        if (overlayShowing) return false
        val intent = Intent(context, OverlayDialogActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            // FlutterActivity membaca extra "background_mode" (transparent/opaque).
            putExtra("background_mode", "transparent")
            putExtra(OverlayDialogActivity.EXTRA_PACKAGE, packageName)
            putExtra(OverlayDialogActivity.EXTRA_APP_NAME, appName)
            putExtra(OverlayDialogActivity.EXTRA_USAGE_MINUTES, usageMinutes)
            putExtra(OverlayDialogActivity.EXTRA_LIMIT_MINUTES, limitMinutes)
            putExtra(OverlayDialogActivity.EXTRA_RECORD_ID, recordId)
        }
        return try {
            overlayShowing = true
            context.startActivity(intent)
            true
        } catch (_: Throwable) {
            overlayShowing = false
            false
        }
    }

    /** outcome kosong = ditutup tanpa memilih (mis. Home/Back); record tetap shown. */
    fun onOverlayClosed(
        packageName: String,
        recordId: String,
        outcome: String,
    ) {
        overlayShowing = false
        if (outcome.isEmpty()) return
        val channel = mainChannel ?: return
        try {
            channel.invokeMethod(
                "onOverlayOutcome",
                mapOf(
                    "recordId" to recordId,
                    "packageName" to packageName,
                    "outcome" to outcome,
                ),
            )
        } catch (_: Throwable) {
            // Engine utama sudah tidak aktif; outcome tidak tercatat.
        }
    }

    fun foregroundPackage(context: Context): String? {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(now - 60_000L, now)
        val event = UsageEvents.Event()
        var current: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            when (event.eventType) {
                1 -> current = event.packageName // ACTIVITY_RESUMED / MOVE_TO_FOREGROUND
                2 -> if (current == event.packageName) current = null // ACTIVITY_PAUSED
            }
        }
        return current
    }
}
