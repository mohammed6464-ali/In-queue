package com.example.flutter_application_in_queue_mac

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val manager = getSystemService(NotificationManager::class.java)

        val updatesChannel = NotificationChannel(
            "queue_updates",
            "Queue Updates",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Queue join and status updates"
            enableVibration(true)
        }
        manager.createNotificationChannel(updatesChannel)

        val turnChannel = NotificationChannel(
            "queue_turn",
            "Your Turn",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Alerts when it is your turn in the queue"
            enableVibration(true)
        }
        manager.createNotificationChannel(turnChannel)
    }
}
