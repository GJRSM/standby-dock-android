package com.standby.dock.standby_dock

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.ToneGenerator
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

object AlarmAudioPlayer {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null

    fun startAlarm(context: Context) {
        stopAlarm()
        try {
            val mp = MediaPlayer.create(context.applicationContext, R.raw.alarm)
            if (mp != null) {
                mp.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                mp.isLooping = true
                mp.start()
                mediaPlayer = mp
            }
        } catch (_: Exception) {
        }

        val prefs = context.getSharedPreferences("standby_dock_prefs", Context.MODE_PRIVATE)
        val vibrateEnabled = prefs.getBoolean("alarm_vibrate_enabled", true)
        val patternName = prefs.getString("alarm_vibrate_pattern", "pulse") ?: "pulse"
        val intensity = prefs.getInt("vibration_intensity", 200).coerceIn(40, 255)
        if (vibrateEnabled) {
            startVibration(context, patternName, intensity, repeat = true)
        }
    }

    fun startVibration(
        context: Context,
        patternName: String,
        intensity: Int = 200,
        repeat: Boolean = false
    ) {
        try {
            val vib = getVibrator(context) ?: return
            if (!vib.hasVibrator()) return
            if (repeat) {
                vibrator?.cancel()
                vibrator = vib
            }

            val amp = intensity.coerceIn(40, 255)
            val timings: LongArray
            val amps: IntArray

            when (patternName) {
                "gentle" -> {
                    timings = longArrayOf(0, 240, 620, 240, 900)
                    amps = intArrayOf(0, (amp * 0.55f).toInt().coerceAtLeast(30), 0, (amp * 0.55f).toInt().coerceAtLeast(30), 0)
                }
                "heartbeat" -> {
                    timings = longArrayOf(0, 110, 120, 180, 680)
                    amps = intArrayOf(0, (amp * 0.85f).toInt().coerceAtLeast(40), 0, amp, 0)
                }
                "strong" -> {
                    timings = longArrayOf(0, 700, 260, 700, 260)
                    amps = intArrayOf(0, 255, 0, 255, 0)
                }
                "off" -> return
                else -> { // pulse
                    timings = longArrayOf(0, 480, 320, 480, 620)
                    amps = intArrayOf(0, amp, 0, amp, 0)
                }
            }

            val repeatIndex = if (repeat) 0 else -1
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = if (vib.hasAmplitudeControl()) {
                    VibrationEffect.createWaveform(timings, amps, repeatIndex)
                } else {
                    VibrationEffect.createWaveform(timings, repeatIndex)
                }
                vib.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(timings, repeatIndex)
            }
        } catch (_: Exception) {
        }
    }

    fun playOneShotHaptic(context: Context, durationMs: Long = 18, intensity: Int = 140) {
        try {
            val prefs = context.getSharedPreferences("standby_dock_prefs", Context.MODE_PRIVATE)
            if (!prefs.getBoolean("haptics_enabled", true)) return
            val vib = getVibrator(context) ?: return
            if (!vib.hasVibrator()) return
            val amp = intensity.coerceIn(30, 255)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = if (vib.hasAmplitudeControl()) {
                    VibrationEffect.createOneShot(durationMs, amp)
                } else {
                    VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
                }
                vib.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(durationMs)
            }
        } catch (_: Exception) {
        }
    }

    fun playShredHaptic(context: Context) {
        try {
            val prefs = context.getSharedPreferences("standby_dock_prefs", Context.MODE_PRIVATE)
            if (!prefs.getBoolean("haptics_enabled", true)) return
            val vib = getVibrator(context) ?: return
            if (!vib.hasVibrator()) return
            val timings = longArrayOf(0, 18, 28, 16, 26, 20, 24, 28)
            val amps = intArrayOf(0, 120, 0, 160, 0, 190, 0, 110)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = if (vib.hasAmplitudeControl()) {
                    VibrationEffect.createWaveform(timings, amps, -1)
                } else {
                    VibrationEffect.createWaveform(timings, -1)
                }
                vib.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(timings, -1)
            }
        } catch (_: Exception) {
        }
    }

    fun stopAlarm() {
        try {
            mediaPlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
            }
        } catch (_: Exception) {
        }
        mediaPlayer = null

        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        vibrator = null
    }

    fun stopVibration(context: Context) {
        try {
            vibrator?.cancel()
            getVibrator(context)?.cancel()
        } catch (_: Exception) {
        }
    }

    fun playPomodoroChime(context: Context) {
        try {
            val tone = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 80)
            tone.startTone(ToneGenerator.TONE_PROP_BEEP2, 320)
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    tone.release()
                } catch (_: Exception) {
                }
            }, 500)
        } catch (_: Exception) {
        }

        val prefs = context.getSharedPreferences("standby_dock_prefs", Context.MODE_PRIVATE)
        val intensity = prefs.getInt("vibration_intensity", 200).coerceIn(40, 255)
        startVibration(context, "gentle", intensity, repeat = false)
    }

    private fun getVibrator(context: Context): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }
}
