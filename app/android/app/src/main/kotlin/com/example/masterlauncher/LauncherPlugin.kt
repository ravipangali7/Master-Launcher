package com.example.masterlauncher

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import android.text.TextUtils
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class LauncherPlugin(private val context: Context) : MethodChannel.MethodCallHandler {

    fun register(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPackageNameFromApk" -> {
                val path = call.argument<String>("path")
                if (path.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "path is required", null)
                    return
                }
                result.success(getPackageNameFromApk(path))
            }

            "isPackageInstalled" -> {
                val packageName = call.argument<String>("packageName")
                if (packageName.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "packageName is required", null)
                    return
                }
                result.success(isPackageInstalled(packageName))
            }

            "installApk" -> {
                val path = call.argument<String>("path")
                if (path.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "path is required", null)
                    return
                }
                try {
                    installApk(path)
                    result.success(getPackageNameFromApk(path))
                } catch (e: Exception) {
                    result.error("INSTALL_FAILED", e.message, null)
                }
            }

            "canRequestPackageInstalls" -> {
                result.success(canRequestPackageInstalls())
            }

            "openInstallPermissionSettings" -> {
                openInstallPermissionSettings()
                result.success(null)
            }

            "launchApp" -> {
                val packageName = call.argument<String>("packageName")
                if (packageName.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "packageName is required", null)
                    return
                }
                result.success(launchApp(packageName))
            }

            "isDefaultLauncher" -> {
                result.success(isDefaultLauncher())
            }

            "openHomeSettings" -> {
                openHomeSettings()
                result.success(null)
            }

            "openAppSettings" -> {
                val packageName = call.argument<String>("packageName")
                openAppSettings(packageName ?: context.packageName)
                result.success(null)
            }

            "getCacheDir" -> {
                result.success(context.cacheDir.absolutePath)
            }

            "getPref" -> {
                val key = call.argument<String>("key")
                if (key.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "key is required", null)
                    return
                }
                result.success(getPref(key))
            }

            "setPref" -> {
                val key = call.argument<String>("key")
                val value = call.argument<String>("value")
                if (key.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "key is required", null)
                    return
                }
                setPref(key, value)
                result.success(null)
            }

            "isSecretKeyServiceEnabled" -> {
                result.success(isSecretKeyServiceEnabled())
            }

            "openSecretKeyServiceSettings" -> {
                openSecretKeyServiceSettings()
                result.success(null)
            }

            "consumeOpenSettingsIntent" -> {
                val activity = context as? MainActivity
                val shouldOpen = activity?.intent
                    ?.getBooleanExtra(SecretSettingsTrigger.EXTRA_OPEN_SETTINGS, false) == true
                if (shouldOpen) {
                    activity.intent.removeExtra(SecretSettingsTrigger.EXTRA_OPEN_SETTINGS)
                }
                result.success(shouldOpen)
            }

            else -> result.notImplemented()
        }
    }

    private fun getPackageNameFromApk(path: String): String? {
        val file = File(path)
        if (!file.exists()) return null

        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            PackageManager.PackageInfoFlags.of(0)
        } else {
            @Suppress("DEPRECATION")
            null
        }

        val archiveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.getPackageArchiveInfo(file.absolutePath, flags!!)
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageArchiveInfo(file.absolutePath, 0)
        } ?: return null

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archiveInfo.applicationInfo?.let { appInfo ->
                appInfo.sourceDir = file.absolutePath
                appInfo.publicSourceDir = file.absolutePath
            }
        }

        return archiveInfo.packageName
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallPermissionSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}"),
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
    }

    private fun installApk(path: String) {
        if (!canRequestPackageInstalls()) {
            openInstallPermissionSettings()
            throw IllegalStateException("Install permission not granted")
        }

        val file = File(path)
        if (!file.exists()) {
            throw IllegalArgumentException("APK file not found: $path")
        }

        val intent = Intent(Intent.ACTION_VIEW).apply {
            val uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                file,
            )
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(intent)
    }

    private fun launchApp(packageName: String): Boolean {
        val launchIntent = context.packageManager.getLaunchIntentForPackage(packageName)
            ?: return false
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(launchIntent)
        return true
    }

    private fun isDefaultLauncher(): Boolean {
        val intent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
        }
        val resolveInfo = context.packageManager.resolveActivity(
            intent,
            PackageManager.MATCH_DEFAULT_ONLY,
        ) ?: return false

        val defaultHome = resolveInfo.activityInfo.packageName
        return defaultHome == context.packageName
    }

    private fun openHomeSettings() {
        val intent = Intent(Settings.ACTION_HOME_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    private fun openAppSettings(packageName: String) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    private fun prefs() =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun getPref(key: String): String? {
        return prefs().getString(key, null)
    }

    private fun setPref(key: String, value: String?) {
        prefs().edit().putString(key, value).apply()
    }

    private fun isSecretKeyServiceEnabled(): Boolean {
        val enabledServices = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false

        val component = ComponentName(
            context.packageName,
            SecretSettingsAccessibilityService::class.java.name,
        ).flattenToString()

        return TextUtils.SimpleStringSplitter(':').let { splitter ->
            splitter.setString(enabledServices)
            splitter.any { it.equals(component, ignoreCase = true) }
        }
    }

    private fun openSecretKeyServiceSettings() {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    companion object {
        const val CHANNEL = "com.example.masterlauncher/launcher"
        private const val PREFS_NAME = "master_launcher_prefs"
    }
}
