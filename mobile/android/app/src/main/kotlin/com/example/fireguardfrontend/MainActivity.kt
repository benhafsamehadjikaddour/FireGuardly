package com.example.fireguardfrontend

import android.content.Intent
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "fireguardly/local_monitor").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val url = call.argument<String>("url")
                    if (url == null || !url.startsWith("http")) {
                        result.error("INVALID_URL", "A local API URL is required", null)
                    } else {
                        getSharedPreferences("local_monitor", MODE_PRIVATE).edit().putString("url", url).apply()
                        try {
                            ContextCompat.startForegroundService(this, Intent(this, LocalMonitorService::class.java))
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("MONITOR_START_FAILED", error.message, null)
                        }
                    }
                }
                "stop" -> {
                    getSharedPreferences("local_monitor", MODE_PRIVATE).edit().clear().apply()
                    stopService(Intent(this, LocalMonitorService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
