package com.yourschool.classmaster

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android shows a notification only in a channel that exists. The server sends to this one.
        // High importance makes it appear on top of the screen, like other messages.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("news", "Messages and news", NotificationManager.IMPORTANCE_HIGH),
            )
        }
    }
}
