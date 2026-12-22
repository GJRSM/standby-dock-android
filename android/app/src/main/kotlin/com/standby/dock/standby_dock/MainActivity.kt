package com.standby.dock.standby_dock

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.CalendarContract
import android.provider.Settings
import android.text.format.DateFormat
import android.view.KeyEvent
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar
import java.util.Date

class MainActivity : FlutterActivity() {
    companion object {
        private const val BRIDGE_CHANNEL = "com.standby.dock/native_bridge"
        private const val MEDIA_CONTROLS_CHANNEL = "com.standby.dock/media_controls"
        private const val MEDIA_EVENTS_CHANNEL = "com.standby.dock/media_events"
        private const val PREFS_NAME = "standby_dock_prefs"
    }

    private var pendingAlarmRing: Map<String, Any>? = null
    private var mediaEventSink: EventChannel.EventSink? = null

    override fun onResume() {
        super.onResume()
        StandByMediaListener.requestRebindIfAllowed(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntent(intent)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        applyImmersive(true)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIncomingIntent(intent)
    }

    private fun handleIncomingIntent(intent: Intent?) {
        if (intent == null) return
        if (intent.hasExtra("ring_alarm_id")) {
            val id = intent.getIntExtra("ring_alarm_id", 1001)
            val label = intent.getStringExtra("ring_alarm_label") ?: "Bedside Alarm"
            pendingAlarmRing = mapOf("id" to id, "label" to label)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        MethodChannel(messenger, BRIDGE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "loadString" -> {
                    val key = call.argument<String>("key") ?: ""
                    result.success(prefs.getString(key, null))
                }
                "saveString" -> {
                    val key = call.argument<String>("key") ?: ""
                    val value = call.argument<String>("value") ?: ""
                    prefs.edit().putString(key, value).apply()
                    result.success(true)
                }
                "getBattery" -> result.success(readBattery())
                "getPermissions" -> result.success(readPermissions())
                "requestPermission" -> {
                    val type = call.argument<String>("type") ?: ""
                    requestPermissionByType(type)
                    result.success(true)
                }
                "getCalendarEvents" -> result.success(fetchTodayCalendarEvents())
                "setImmersiveDock" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    runOnUiThread { applyImmersive(enabled) }
                    result.success(true)
                }
                "setKeepScreenOn" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    runOnUiThread {
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                    }
                    result.success(true)
                }
                "setChargeAutoLaunch" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    prefs.edit().putBoolean("charge_auto_launch", enabled).apply()
                    toggleChargeMonitor(enabled)
                    result.success(true)
                }
                "scheduleAlarm" -> {
                    val id = call.argument<Int>("id") ?: 1001
                    val hour = call.argument<Int>("hour") ?: 7
                    val minute = call.argument<Int>("minute") ?: 0
                    val label = call.argument<String>("label") ?: "Bedside Alarm"
                    scheduleExactAlarm(id, hour, minute, label)
                    result.success(true)
                }
                "cancelAlarm" -> {
                    val id = call.argument<Int>("id") ?: 1001
                    cancelExactAlarm(id)
                    result.success(true)
                }
                "snoozeAlarm" -> {
                    val id = call.argument<Int>("id") ?: 1001
                    val label = call.argument<String>("label") ?: "Bedside Alarm"
                    snoozeAlarmBy9Minutes(id, label)
                    result.success(true)
                }
                "scheduleReminder" -> {
                    val id = call.argument<Int>("id") ?: 5001
                    val triggerAtMillis = (call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L)
                    val title = call.argument<String>("title") ?: "Calendar Reminder"
                    val subtitle = call.argument<String>("subtitle") ?: "StandBy Dock event"
                    scheduleCalendarReminder(id, triggerAtMillis, title, subtitle)
                    result.success(true)
                }
                "cancelReminder" -> {
                    val id = call.argument<Int>("id") ?: 5001
                    cancelCalendarReminder(id)
                    result.success(true)
                }
                "stopAlarmAudio" -> {
                    AlarmAudioPlayer.stopAlarm()
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancelAll()
                    result.success(true)
                }
                "playPomodoroChime" -> {
                    AlarmAudioPlayer.playPomodoroChime(this)
                    result.success(true)
                }
                "setVibrationConfig" -> {
                    val alarmVibrate = call.argument<Boolean>("alarmVibrate") ?: true
                    val hapticsEnabled = call.argument<Boolean>("hapticsEnabled") ?: true
                    val pattern = call.argument<String>("pattern") ?: "pulse"
                    val intensity = call.argument<Int>("intensity") ?: 200
                    prefs.edit()
                        .putBoolean("alarm_vibrate_enabled", alarmVibrate)
                        .putBoolean("haptics_enabled", hapticsEnabled)
                        .putString("alarm_vibrate_pattern", pattern)
                        .putInt("vibration_intensity", intensity.coerceIn(40, 255))
                        .apply()
                    result.success(true)
                }
                "testVibration" -> {
                    val pattern = call.argument<String>("pattern") ?: "pulse"
                    val intensity = call.argument<Int>("intensity") ?: 200
                    AlarmAudioPlayer.startVibration(this, pattern, intensity, repeat = false)
                    result.success(true)
                }
                "stopVibration" -> {
                    AlarmAudioPlayer.stopVibration(this)
                    result.success(true)
                }
                "hapticPulse" -> {
                    val ms = (call.argument<Int>("durationMs") ?: 16).toLong()
                    val intensity = call.argument<Int>("intensity") ?: 140
                    AlarmAudioPlayer.playOneShotHaptic(this, ms, intensity)
                    result.success(true)
                }
                "shredHaptic" -> {
                    AlarmAudioPlayer.playShredHaptic(this)
                    result.success(true)
                }
                "openUrl" -> {
                    val url = call.argument<String>("url") ?: ""
                    try {
                        if (url.startsWith("https://")) {
                            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "consumePendingAlarmRing" -> {
                    val pending = pendingAlarmRing
                    pendingAlarmRing = null
                    result.success(pending)
                }
                else -> result.notImplemented()
            }
        }

        // Real MediaSession transport controls with AudioManager fallback
        MethodChannel(messenger, MEDIA_CONTROLS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "playPause" -> {
                    StandByMediaListener.playPause(this)
                    result.success(true)
                }
                "next" -> {
                    StandByMediaListener.next(this)
                    result.success(true)
                }
                "previous" -> {
                    StandByMediaListener.previous(this)
                    result.success(true)
                }
                "seekTo" -> {
                    val posMs = call.argument<Number>("positionMs")?.toLong() ?: 0L
                    StandByMediaListener.seekTo(this, posMs)
                    result.success(true)
                }
                "skipByMs" -> {
                    val deltaMs = call.argument<Number>("deltaMs")?.toLong() ?: 10_000L
                    StandByMediaListener.skipByMs(this, deltaMs)
                    result.success(true)
                }
                "rewind" -> {
                    StandByMediaListener.skipByMs(this, -10_000L)
                    result.success(true)
                }
                "fastForward" -> {
                    StandByMediaListener.skipByMs(this, 10_000L)
                    result.success(true)
                }
                "refresh" -> {
                    StandByMediaListener.requestRebindIfAllowed(this)
                    StandByMediaListener.refreshNow(forceArt = true)
                    result.success(true)
                }
                "isMusicActive" -> {
                    val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    result.success(am.isMusicActive)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, MEDIA_EVENTS_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    mediaEventSink = events
                    StandByMediaListener.listener = { snapshot ->
                        runOnUiThread {
                            try {
                                mediaEventSink?.success(snapshot)
                            } catch (_: Exception) {
                            }
                        }
                    }
                    StandByMediaListener.requestRebindIfAllowed(this@MainActivity)
                    events?.success(StandByMediaListener.lastSnapshot)
                }

                override fun onCancel(arguments: Any?) {
                    StandByMediaListener.listener = null
                    mediaEventSink = null
                }
            }
        )
    }

    private fun applyImmersive(enabled: Boolean) {
        WindowCompat.setDecorFitsSystemWindows(window, !enabled)
        val controller = WindowInsetsControllerCompat(window, window.decorView)
        if (enabled) {
            controller.hide(WindowInsetsCompat.Type.systemBars())
            controller.systemBarsBehavior =
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        } else {
            controller.show(WindowInsetsCompat.Type.systemBars())
        }
    }

    private fun readBattery(): Map<String, Any> {
        val status = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = status?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = status?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val pct = if (level >= 0 && scale > 0) (level * 100 / scale) else 100
        val chargeState = status?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = chargeState == BatteryManager.BATTERY_STATUS_CHARGING ||
            chargeState == BatteryManager.BATTERY_STATUS_FULL
        return mapOf("level" to pct, "isCharging" to isCharging)
    }

    private fun readPermissions(): Map<String, Boolean> {
        val overlay = Settings.canDrawOverlays(this)
        val notifListener = StandByMediaListener.isPermissionGranted(this)
        val calendar = ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALENDAR) ==
            PackageManager.PERMISSION_GRANTED
        val exactAlarm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.ALARM_SERVICE) as AlarmManager).canScheduleExactAlarms()
        } else {
            true
        }
        val notifications = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        return mapOf(
            "overlayGranted" to overlay,
            "notificationListenerGranted" to notifListener,
            "calendarGranted" to calendar,
            "exactAlarmGranted" to exactAlarm,
            "notificationsGranted" to notifications
        )
    }

    private fun requestPermissionByType(type: String) {
        when (type) {
            "overlay" -> {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName")
                )
                startActivity(intent)
            }
            "notification_listener" -> {
                startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
            }
            "calendar" -> {
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.READ_CALENDAR),
                    3001
                )
            }
            "exact_alarm" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val intent = Intent(
                        Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                        Uri.parse("package:$packageName")
                    )
                    startActivity(intent)
                }
            }
            "notifications" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    ActivityCompat.requestPermissions(
                        this,
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        3002
                    )
                }
            }
        }
    }

    private fun fetchTodayCalendarEvents(): List<Map<String, Any>> {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALENDAR) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return emptyList()
        }
        val events = mutableListOf<Map<String, Any>>()
        try {
            val cal = Calendar.getInstance()
            val startOfDay = cal.apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            val endOfDay = startOfDay + 24L * 60L * 60L * 1000L

            val builder = CalendarContract.Instances.CONTENT_URI.buildUpon()
            android.content.ContentUris.appendId(builder, startOfDay)
            android.content.ContentUris.appendId(builder, endOfDay)

            val projection = arrayOf(
                CalendarContract.Instances.EVENT_ID,
                CalendarContract.Instances.TITLE,
                CalendarContract.Instances.BEGIN,
                CalendarContract.Instances.ALL_DAY
            )
            val timeFormat = DateFormat.getTimeFormat(this)

            contentResolver.query(
                builder.build(),
                projection,
                null,
                null,
                "${CalendarContract.Instances.BEGIN} ASC"
            )?.use { cursor ->
                while (cursor.moveToNext() && events.size < 20) {
                    val id = cursor.getLong(0)
                    val title = cursor.getString(1) ?: "Untitled"
                    val begin = cursor.getLong(2)
                    val allDay = cursor.getInt(3) == 1
                    val label = if (allDay) "All day" else timeFormat.format(Date(begin))
                    events.add(
                        mapOf(
                            "id" to id.toString(),
                            "title" to title,
                            "timeLabel" to label,
                            "startMillis" to begin
                        )
                    )
                }
            }
        } catch (_: Exception) {
        }
        return events
    }

    private fun scheduleExactAlarm(id: Int, hour: Int, minute: Int, label: String) {
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }
        scheduleAtMillis(id, cal.timeInMillis, label)
    }

    private fun snoozeAlarmBy9Minutes(id: Int, label: String) {
        scheduleAtMillis(id, System.currentTimeMillis() + 9L * 60L * 1000L, label)
    }

    private fun scheduleAtMillis(id: Int, triggerAtMillis: Long, label: String) {
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, AlarmReceiver::class.java).apply {
            putExtra("alarm_id", id)
            putExtra("alarm_label", label)
        }
        val pi = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            } else {
                val info = AlarmManager.AlarmClockInfo(triggerAtMillis, pi)
                am.setAlarmClock(info, pi)
            }
        } catch (_: Exception) {
            am.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        }
    }

    private fun cancelExactAlarm(id: Int) {
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, AlarmReceiver::class.java)
        val pi = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (pi != null) {
            am.cancel(pi)
            pi.cancel()
        }
    }

    private fun scheduleCalendarReminder(
        id: Int,
        triggerAtMillis: Long,
        title: String,
        subtitle: String
    ) {
        if (triggerAtMillis <= System.currentTimeMillis()) return
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, ReminderReceiver::class.java).apply {
            putExtra("reminder_id", id)
            putExtra("reminder_title", title)
            putExtra("reminder_subtitle", subtitle)
        }
        val pi = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            }
        } catch (_: Exception) {
            am.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        }
    }

    private fun cancelCalendarReminder(id: Int) {
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, ReminderReceiver::class.java)
        val pi = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (pi != null) {
            am.cancel(pi)
            pi.cancel()
        }
    }

    private fun toggleChargeMonitor(enabled: Boolean) {
        val serviceIntent = Intent(this, ChargeMonitorService::class.java)
        try {
            if (enabled) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    startForegroundService(serviceIntent)
                } else {
                    startService(serviceIntent)
                }
            } else {
                stopService(serviceIntent)
            }
        } catch (_: Exception) {
        }
    }
}
