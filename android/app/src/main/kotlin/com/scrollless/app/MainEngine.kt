package com.scrollless.app

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugins.GeneratedPluginRegistrant

/**
 * Pemilik engine Flutter utama agar tetap hidup selama foreground service
 * overlay berjalan, walau Activity ditutup atau di-swipe dari recents.
 */
object MainEngine {
    @Volatile
    private var engine: FlutterEngine? = null

    @Synchronized
    fun getOrCreate(context: Context): FlutterEngine {
        engine?.let { return it }
        val appContext = context.applicationContext
        val flutterEngine = FlutterEngine(appContext)
        GeneratedPluginRegistrant.registerWith(flutterEngine)
        OverlayBridge.configure(flutterEngine, appContext)
        flutterEngine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault(),
        )
        engine = flutterEngine
        return flutterEngine
    }
}
