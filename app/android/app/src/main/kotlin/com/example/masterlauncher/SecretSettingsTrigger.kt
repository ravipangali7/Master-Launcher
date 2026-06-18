package com.example.masterlauncher

import android.content.Context
import android.content.Intent
import android.view.KeyEvent

object SecretSettingsTrigger {
    const val EXTRA_OPEN_SETTINGS = "open_settings"
    const val REQUIRED_PRESS_COUNT = 5
    const val WINDOW_MS = 2000L

    private var pressCount = 0
    private var firstPressMs = 0L

    @Synchronized
    fun onVolumeDownPressed(context: Context): Boolean {
        val now = System.currentTimeMillis()
        if (firstPressMs == 0L || now - firstPressMs > WINDOW_MS) {
            firstPressMs = now
            pressCount = 1
            return false
        }

        pressCount += 1
        if (pressCount < REQUIRED_PRESS_COUNT) {
            return false
        }

        pressCount = 0
        firstPressMs = 0L
        openSettings(context)
        return true
    }

    fun onKeyEvent(context: Context, event: KeyEvent): Boolean {
        if (event.keyCode != KeyEvent.KEYCODE_VOLUME_DOWN ||
            event.action != KeyEvent.ACTION_DOWN
        ) {
            return false
        }
        onVolumeDownPressed(context)
        return false
    }

    fun openSettings(context: Context) {
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra(EXTRA_OPEN_SETTINGS, true)
        }
        context.startActivity(intent)
    }
}
