package com.scrollless.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings

/**
 * Menyalakan lagi OverlayMonitorService setelah perangkat restart (atau app
 * diperbarui) bila overlay sebelumnya aktif dan izinnya masih ada.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED &&
            action != ACTION_QUICKBOOT_POWERON
        ) {
            return
        }
        val appContext = context.applicationContext
        if (!OverlayPrefs.isEnabled(appContext)) return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            !Settings.canDrawOverlays(appContext)
        ) {
            return
        }
        try {
            val serviceIntent = Intent(appContext, OverlayMonitorService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                appContext.startForegroundService(serviceIntent)
            } else {
                appContext.startService(serviceIntent)
            }
        } catch (_: Throwable) {
            // Sistem dapat menolak start FGS dari background; service akan
            // dicoba lagi saat app dibuka.
        }
    }

    companion object {
        private const val ACTION_QUICKBOOT_POWERON =
            "android.intent.action.QUICKBOOT_POWERON"
    }
}
