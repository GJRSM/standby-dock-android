package com.standby.dock.standby_dock

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import androidx.core.app.NotificationCompat

class ChargeMonitorService : Service() {
    private var powerReceiver: BroadcastReceiver? = null

    override fun onCreate() {
        super.onCreate()
        startMonitorNotification()
        val filter = IntentFilter(Intent.ACTION_POWER_CONNECTED)
        powerReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action != Intent.ACTION_POWER_CONNECTED) return
                val prefs = context.getSharedPreferences("standby_dock_prefs", Context.MODE_PRIVATE)
                if (!prefs.getBoolean("charge_auto_launch", true)) return

                val launchIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                    putExtra("launched_by_charger", true)
                }

                // Direct zero-tap launch when Display over other apps is granted
                if (Settings.canDrawOverlays(context)) {
                    try {
                        context.startActivity(launchIntent)
                        return
                    } catch (_: Exception) {
                    }
                }

                // Fallback: full-screen / heads-up charging dock trigger notification
                postDockTriggerNotification(context, launchIntent)
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(powerReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(powerReceiver, filter)
        }
    }

    private fun startMonitorNotification() {
        val channelId = "standby_dock_charge_monitor"
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Charging Auto-Launch",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Monitors charger connection to launch StandBy Dock"
            }
            nm.createNotificationChannel(channel)
        }
        val notification = NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("StandBy Dock Armed")
            .setContentText("Auto-launches when plugged into a charger")
            .setOngoing(true)
            .setSilent(true)
            .build()
        startForeground(7001, notification)
    }

    private fun postDockTriggerNotification(context: Context, launchIntent: Intent) {
        val channelId = "standby_dock_charge_trigger"
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Dock Ready Trigger",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Opens StandBy Dock when charging starts"
            }
            nm.createNotificationChannel(channel)
        }
        val pi = PendingIntent.getActivity(
            context,
            7002,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notif = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Charging — Open StandBy Dock")
            .setContentText("Tap to launch bedside display")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setFullScreenIntent(pi, true)
            .setContentIntent(pi)
            .build()
        try {
            nm.notify(7002, notif)
        } catch (_: Exception) {
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY

    override fun onDestroy() {
        powerReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        powerReceiver = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
