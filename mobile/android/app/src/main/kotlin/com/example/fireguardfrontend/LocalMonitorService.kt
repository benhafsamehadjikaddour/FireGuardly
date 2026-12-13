package com.example.fireguardfrontend

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** Poll the same local sensor endpoint while the Flutter activity is in the background. */
class LocalMonitorService : Service() {
    private val executor = Executors.newSingleThreadScheduledExecutor()
    private var started = false
    private var lastAlert = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel("local_monitor", "Local sensor monitoring", NotificationManager.IMPORTANCE_LOW))
            manager.createNotificationChannel(NotificationChannel("high_importance_channel", "High Importance Notifications", NotificationManager.IMPORTANCE_HIGH))
        }
        startForeground(1001, notification("local_monitor", "FireGuardly", "Monitoring the local sensor server").setOngoing(true).build())
        if (!started) {
            started = true
            executor.scheduleWithFixedDelay({ poll(manager) }, 0, 5, TimeUnit.SECONDS)
        }
        return START_STICKY
    }

    private fun notification(channel: String, title: String, text: String): NotificationCompat.Builder {
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        return NotificationCompat.Builder(this, channel)
            .setSmallIcon(R.mipmap.ic_launcher).setContentTitle(title).setContentText(text)
            .setContentIntent(open).setAutoCancel(channel != "local_monitor")
    }

    private fun poll(manager: NotificationManager) {
        val address = getSharedPreferences("local_monitor", MODE_PRIVATE).getString("url", null) ?: return
        var connection: HttpURLConnection? = null
        try {
            connection = URL(address).openConnection() as HttpURLConnection
            connection.connectTimeout = 5000
            connection.readTimeout = 5000
            if (connection.responseCode != 200) return
            val data = JSONObject(connection.inputStream.bufferedReader().use { it.readText() }).getJSONObject("data")
            // Match the firmware, API signal, dashboard, and charts.
            val smoke = data.optInt("smoke_value")
            val danger = data.optDouble("temperature", 0.0) >= 45 || data.optBoolean("fire") ||
                data.optInt("gas_value") > 1200 || (smoke > 1200 && smoke <= 3000)
            val now = System.currentTimeMillis()
            if (danger && now - lastAlert >= 10000) {
                manager.notify(1002, notification("high_importance_channel", "Danger Detected!", "Check your FireGuardly app now.").setPriority(NotificationCompat.PRIORITY_HIGH).build())
                lastAlert = now
            }
        } catch (_: Exception) {
            // The next poll retries a disconnected LAN; do not terminate monitoring.
        } finally {
            connection?.disconnect()
        }
    }

    override fun onDestroy() {
        executor.shutdownNow()
        (getSystemService(NOTIFICATION_SERVICE) as NotificationManager).cancel(1002)
        super.onDestroy()
    }
}
