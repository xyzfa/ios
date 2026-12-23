package com.example.reloop_mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        createPushNotificationChannel()
        super.onCreate(savedInstanceState)
    }

    private fun createPushNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val channel = NotificationChannel(
            PUSH_NOTIFICATION_CHANNEL_ID,
            "Notifikasi Reloop",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Pemberitahuan transaksi dan aktivitas Reloop"
            enableVibration(true)
        }

        getSystemService(NotificationManager::class.java)
            ?.createNotificationChannel(channel)
    }

    private companion object {
        const val PUSH_NOTIFICATION_CHANNEL_ID = "reloop_notifications"
    }
}
