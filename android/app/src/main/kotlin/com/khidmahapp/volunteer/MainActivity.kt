package com.khidmahapp.volunteer

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createAlertsChannel()
    }

    /**
     * High-importance channel so pushes (messages, kudos, shift reminders)
     * show as heads-up banners. Its id matches the
     * default_notification_channel_id meta-data in AndroidManifest.xml.
     */
    private fun createAlertsChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(ALERTS_CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            ALERTS_CHANNEL_ID,
            "Khidmah alerts",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Messages, shift reminders, kudos and announcements"
        }
        manager.createNotificationChannel(channel)
    }

    companion object {
        private const val ALERTS_CHANNEL_ID = "khidmah_alerts"
    }
}
