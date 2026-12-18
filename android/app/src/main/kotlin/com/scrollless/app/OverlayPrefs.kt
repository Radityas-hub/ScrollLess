package com.scrollless.app

import android.content.Context

/**
 * Cermin flag overlayEnabled di SharedPreferences agar BootReceiver dapat
 * membacanya tanpa menyalakan engine Flutter lebih dulu.
 */
object OverlayPrefs {
    private const val PREFS_NAME = "scrollless_overlay"
    private const val KEY_ENABLED = "enabled"

    fun isEnabled(context: Context): Boolean =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ENABLED, enabled)
            .apply()
    }
}
