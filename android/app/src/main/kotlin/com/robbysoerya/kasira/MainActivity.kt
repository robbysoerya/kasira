package com.robbysoerya.kasira

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity(), LanSyncHostApi, HuaweiAuthHostApi {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        LanSyncHostApi.setUp(messenger, this)
        HuaweiAuthHostApi.setUp(messenger, this)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        LanSyncHostApi.setUp(messenger, null)
        HuaweiAuthHostApi.setUp(messenger, null)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // -------------------------------------------------------------------------
    // LanSyncHostApi (Pigeon)
    // -------------------------------------------------------------------------

    override fun startHostService(title: String, subtitle: String) {
        val intent = Intent(this, LanSyncForegroundService::class.java).apply {
            action = LanSyncForegroundService.ACTION_START
            putExtra(
                LanSyncForegroundService.EXTRA_TITLE,
                title.ifEmpty { "Kasira · Kasir Utama Aktif" },
            )
            putExtra(
                LanSyncForegroundService.EXTRA_SUBTITLE,
                subtitle.ifEmpty { "Sinkronisasi Wi-Fi aktif" },
            )
        }
        ContextCompat.startForegroundService(this, intent)
    }

    override fun updateHostNotification(title: String, subtitle: String) {
        val intent = Intent(this, LanSyncForegroundService::class.java).apply {
            action = LanSyncForegroundService.ACTION_UPDATE
            putExtra(
                LanSyncForegroundService.EXTRA_TITLE,
                title.ifEmpty { "Kasira · Kasir Utama Aktif" },
            )
            putExtra(
                LanSyncForegroundService.EXTRA_SUBTITLE,
                subtitle.ifEmpty { "Sinkronisasi Wi-Fi aktif" },
            )
        }
        startService(intent)
    }

    override fun stopHostService() {
        val intent = Intent(this, LanSyncForegroundService::class.java).apply {
            action = LanSyncForegroundService.ACTION_STOP
        }
        startService(intent)
    }

    override fun openBatteryOptimizationSettings() {
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (_: Throwable) {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
        }
    }

    // -------------------------------------------------------------------------
    // HuaweiAuthHostApi (Pigeon)
    // -------------------------------------------------------------------------

    override fun signIn(callback: (Result<HuaweiAuthProfile?>) -> Unit) {
        // Connect Huawei HMS Account Kit (com.huawei.hms:hwid) in hms flavor
        // after adding agconnect-services.json in android/app/src/hms/.
        callback(Result.failure(hmsNotConfiguredError()))
    }

    override fun silentSignIn(callback: (Result<String?>) -> Unit) {
        callback(Result.failure(hmsNotConfiguredError()))
    }

    override fun signOut(callback: (Result<Unit>) -> Unit) {
        callback(Result.failure(hmsNotConfiguredError()))
    }

    private fun hmsNotConfiguredError(): FlutterError = FlutterError(
        code = "HMS_NOT_CONFIGURED",
        message = "Huawei HMS Account Kit requires agconnect-services.json and HMS SDK configuration.",
        details = null,
    )
}
