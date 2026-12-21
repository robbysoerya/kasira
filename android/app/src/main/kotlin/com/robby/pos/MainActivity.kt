package com.robby.pos

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val HUAWEI_AUTH_CHANNEL = "com.robby.pos/huawei_auth"
        private const val LAN_SYNC_SERVICE_CHANNEL = "com.robby.pos/lan_sync_service"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HUAWEI_AUTH_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "signIn", "silentSignIn", "signOut" -> {
                    // Connect Huawei HMS Account Kit (com.huawei.hms:hwid) in hms flavor
                    // after adding agconnect-services.json in android/app/src/hms/.
                    result.error(
                        "HMS_NOT_CONFIGURED",
                        "Huawei HMS Account Kit requires agconnect-services.json and HMS SDK configuration.",
                        null,
                    )
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LAN_SYNC_SERVICE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startHostService" -> {
                    val intent = Intent(this, LanSyncForegroundService::class.java).apply {
                        action = LanSyncForegroundService.ACTION_START
                        putExtra(
                            LanSyncForegroundService.EXTRA_TITLE,
                            call.argument<String>("title") ?: "Kasira · Kasir Utama Aktif",
                        )
                        putExtra(
                            LanSyncForegroundService.EXTRA_SUBTITLE,
                            call.argument<String>("subtitle") ?: "Sinkronisasi Wi-Fi aktif",
                        )
                    }
                    ContextCompat.startForegroundService(this, intent)
                    result.success(null)
                }
                "updateHostNotification" -> {
                    val intent = Intent(this, LanSyncForegroundService::class.java).apply {
                        action = LanSyncForegroundService.ACTION_UPDATE
                        putExtra(
                            LanSyncForegroundService.EXTRA_TITLE,
                            call.argument<String>("title") ?: "Kasira · Kasir Utama Aktif",
                        )
                        putExtra(
                            LanSyncForegroundService.EXTRA_SUBTITLE,
                            call.argument<String>("subtitle") ?: "Sinkronisasi Wi-Fi aktif",
                        )
                    }
                    startService(intent)
                    result.success(null)
                }
                "stopHostService" -> {
                    val intent = Intent(this, LanSyncForegroundService::class.java).apply {
                        action = LanSyncForegroundService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(null)
                }
                "openBatteryOptimizationSettings" -> {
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
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
