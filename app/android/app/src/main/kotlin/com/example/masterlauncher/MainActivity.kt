package com.example.masterlauncher

import android.content.Intent
import android.os.Bundle
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var launcherPlugin: LauncherPlugin
    private var pendingOpenSettings = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launcherPlugin = LauncherPlugin(this)
        launcherPlugin.register(flutterEngine)
        deliverOpenSettingsIfNeeded(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent?.getBooleanExtra(SecretSettingsTrigger.EXTRA_OPEN_SETTINGS, false) == true) {
            pendingOpenSettings = true
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra(SecretSettingsTrigger.EXTRA_OPEN_SETTINGS, false)) {
            pendingOpenSettings = true
            flutterEngine?.let { deliverOpenSettingsIfNeeded(it) }
        }
    }

    override fun onResume() {
        super.onResume()
        flutterEngine?.let { deliverOpenSettingsIfNeeded(it) }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (event != null && keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            SecretSettingsTrigger.onKeyEvent(this, event)
        }
        return super.onKeyDown(keyCode, event)
    }

    private fun deliverOpenSettingsIfNeeded(flutterEngine: FlutterEngine) {
        val shouldOpen = pendingOpenSettings ||
            intent?.getBooleanExtra(SecretSettingsTrigger.EXTRA_OPEN_SETTINGS, false) == true
        if (!shouldOpen) {
            return
        }

        pendingOpenSettings = false
        intent?.removeExtra(SecretSettingsTrigger.EXTRA_OPEN_SETTINGS)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL,
        ).invokeMethod("openSecretSettings", null)
    }

    companion object {
        const val EVENT_CHANNEL = "com.example.masterlauncher/events"
    }
}
