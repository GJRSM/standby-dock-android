package com.standby.dock.standby_dock

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Icon
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.view.KeyEvent
import androidx.core.app.NotificationManagerCompat
import java.io.ByteArrayOutputStream
import java.util.concurrent.ConcurrentHashMap

class StandByMediaListener : NotificationListenerService() {
    companion object {
        @Volatile
        private var instance: StandByMediaListener? = null

        @Volatile
        var currentController: MediaController? = null

        @Volatile
        var listener: ((Map<String, Any?>) -> Unit)? = null

        @Volatile
        var lastSnapshot: Map<String, Any?> = emptySnapshot()

        private val notificationArtworkByPkg = ConcurrentHashMap<String, ByteArray>()

        private fun emptySnapshot(): Map<String, Any?> = mapOf(
            "hasSession" to false,
            "isPlaying" to false,
            "title" to "",
            "artist" to "",
            "album" to "",
            "packageName" to "",
            "appLabel" to "",
            "durationMs" to 0L,
            "positionMs" to 0L,
            "playbackSpeed" to 1.0,
            "syncedAtEpochMs" to System.currentTimeMillis(),
            "artKey" to "",
            "artworkBytes" to null
        )

        fun isPermissionGranted(context: Context): Boolean {
            return NotificationManagerCompat.getEnabledListenerPackages(context)
                .contains(context.packageName)
        }

        fun requestRebindIfAllowed(context: Context) {
            if (!isPermissionGranted(context)) return
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    requestRebind(ComponentName(context, StandByMediaListener::class.java))
                }
            } catch (_: Exception) {
            }
            instance?.refreshSessions(forceArt = false)
        }

        fun refreshNow(forceArt: Boolean = true) {
            instance?.refreshSessions(forceArt = forceArt)
        }

        fun playPause(context: Context) {
            val ctrl = currentController
            if (ctrl != null) {
                val state = ctrl.playbackState?.state
                try {
                    if (state == PlaybackState.STATE_PLAYING || state == PlaybackState.STATE_BUFFERING) {
                        ctrl.transportControls.pause()
                    } else {
                        ctrl.transportControls.play()
                    }
                    instance?.scheduleDelayedRefresh()
                    return
                } catch (_: Exception) {
                }
            }
            dispatchMediaKey(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
        }

        fun next(context: Context) {
            val ctrl = currentController
            if (ctrl != null) {
                try {
                    ctrl.transportControls.skipToNext()
                    instance?.scheduleDelayedRefresh()
                    return
                } catch (_: Exception) {
                }
            }
            dispatchMediaKey(context, KeyEvent.KEYCODE_MEDIA_NEXT)
        }

        fun previous(context: Context) {
            val ctrl = currentController
            if (ctrl != null) {
                try {
                    ctrl.transportControls.skipToPrevious()
                    instance?.scheduleDelayedRefresh()
                    return
                } catch (_: Exception) {
                }
            }
            dispatchMediaKey(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        }

        fun seekTo(context: Context, positionMs: Long) {
            val target = positionMs.coerceAtLeast(0L)
            val ctrl = currentController
            if (ctrl != null) {
                try {
                    ctrl.transportControls.seekTo(target)
                    instance?.scheduleDelayedRefresh()
                    return
                } catch (_: Exception) {
                }
            }
            val currentPos = computeLivePosition(ctrl)
            dispatchMediaKey(
                context,
                if (target >= currentPos) KeyEvent.KEYCODE_MEDIA_FAST_FORWARD else KeyEvent.KEYCODE_MEDIA_REWIND
            )
        }

        fun skipByMs(context: Context, deltaMs: Long) {
            val ctrl = currentController
            if (ctrl != null) {
                val duration = (ctrl.metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L)
                    .coerceAtLeast(0L)
                val basePos = computeLivePosition(ctrl)
                val target = if (duration > 0L) {
                    (basePos + deltaMs).coerceIn(0L, duration)
                } else {
                    (basePos + deltaMs).coerceAtLeast(0L)
                }
                seekTo(context, target)
                return
            }
            dispatchMediaKey(
                context,
                if (deltaMs >= 0) KeyEvent.KEYCODE_MEDIA_FAST_FORWARD else KeyEvent.KEYCODE_MEDIA_REWIND
            )
        }

        private fun computeLivePosition(controller: MediaController?): Long {
            val playback = controller?.playbackState ?: return 0L
            val rawPos = playback.position.coerceAtLeast(0L)
            val isPlaying = playback.state == PlaybackState.STATE_PLAYING
            val duration = (controller.metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L)
                .coerceAtLeast(0L)
            val pos = if (isPlaying && playback.lastPositionUpdateTime > 0L) {
                val elapsed = (SystemClock.elapsedRealtime() - playback.lastPositionUpdateTime)
                    .coerceAtLeast(0L)
                val speed = if (playback.playbackSpeed > 0f) playback.playbackSpeed else 1f
                rawPos + (elapsed * speed).toLong()
            } else {
                rawPos
            }
            return if (duration > 0L) pos.coerceIn(0L, duration) else pos
        }

        private fun dispatchMediaKey(context: Context, keyCode: Int) {
            try {
                val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                val time = SystemClock.uptimeMillis()
                am.dispatchMediaKeyEvent(KeyEvent(time, time, KeyEvent.ACTION_DOWN, keyCode, 0))
                am.dispatchMediaKeyEvent(KeyEvent(time, time, KeyEvent.ACTION_UP, keyCode, 0))
            } catch (_: Exception) {
            }
        }
    }

    private var sessionManager: MediaSessionManager? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastArtKey: String = ""
    private var lastArtBytes: ByteArray? = null
    private var lastTrackKey: String = ""

    private val tickRunnable = object : Runnable {
        override fun run() {
            if (listener != null && currentController != null) {
                val state = currentController?.playbackState?.state
                if (state == PlaybackState.STATE_PLAYING || state == PlaybackState.STATE_BUFFERING) {
                    pushSnapshot(forceArt = false)
                }
            }
            mainHandler.postDelayed(this, 1000L)
        }
    }

    private val controllerCallback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) {
            pushSnapshot(forceArt = true)
        }

        override fun onPlaybackStateChanged(state: PlaybackState?) {
            pushSnapshot(forceArt = false)
        }

        override fun onSessionDestroyed() {
            refreshSessions(forceArt = true)
        }
    }

    private val sessionsChangedListener =
        MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
            selectBestController(controllers, forceArt = true)
        }

    override fun onListenerConnected() {
        super.onListenerConnected()
        instance = this
        try {
            sessionManager = getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            val component = ComponentName(this, StandByMediaListener::class.java)
            sessionManager?.addOnActiveSessionsChangedListener(sessionsChangedListener, component)
            selectBestController(sessionManager?.getActiveSessions(component), forceArt = true)
            // Cache artwork from any existing active media notifications
            activeNotifications?.forEach { cacheNotificationArt(it) }
        } catch (_: Exception) {
        }
        mainHandler.removeCallbacks(tickRunnable)
        mainHandler.postDelayed(tickRunnable, 1000L)
    }

    override fun onListenerDisconnected() {
        mainHandler.removeCallbacks(tickRunnable)
        instance = null
        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn != null) {
            cacheNotificationArt(sbn)
        }
        refreshSessions(forceArt = false)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        if (sbn != null && sbn.notification.category == Notification.CATEGORY_TRANSPORT) {
            notificationArtworkByPkg.remove(sbn.packageName)
        }
        refreshSessions(forceArt = false)
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(tickRunnable)
        instance = null
        try {
            sessionManager?.removeOnActiveSessionsChangedListener(sessionsChangedListener)
        } catch (_: Exception) {
        }
        try {
            currentController?.unregisterCallback(controllerCallback)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    private fun scheduleDelayedRefresh() {
        mainHandler.postDelayed({ refreshSessions(forceArt = false) }, 260L)
        mainHandler.postDelayed({ refreshSessions(forceArt = false) }, 850L)
    }

    private fun refreshSessions(forceArt: Boolean) {
        try {
            if (sessionManager == null) {
                sessionManager = getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            }
            val component = ComponentName(this, StandByMediaListener::class.java)
            selectBestController(sessionManager?.getActiveSessions(component), forceArt = forceArt)
        } catch (_: Exception) {
        }
    }

    private fun selectBestController(controllers: List<MediaController>?, forceArt: Boolean) {
        val list = controllers.orEmpty()
        val next = list.firstOrNull {
            it.playbackState?.state == PlaybackState.STATE_PLAYING
        } ?: list.firstOrNull {
            it.playbackState?.state == PlaybackState.STATE_BUFFERING
        } ?: list.firstOrNull {
            val title = it.metadata?.getString(MediaMetadata.METADATA_KEY_TITLE)
            !title.isNullOrBlank()
        } ?: list.firstOrNull()

        val changed = currentController?.sessionToken != next?.sessionToken
        if (changed) {
            try {
                currentController?.unregisterCallback(controllerCallback)
            } catch (_: Exception) {
            }
            currentController = next
            try {
                currentController?.registerCallback(controllerCallback, mainHandler)
            } catch (_: Exception) {
            }
        }
        pushSnapshot(forceArt = forceArt || changed)
    }

    private fun pushSnapshot(forceArt: Boolean) {
        val controller = currentController
        if (controller == null) {
            lastTrackKey = ""
            lastArtKey = ""
            lastArtBytes = null
            val empty = emptySnapshot()
            lastSnapshot = empty
            mainHandler.post { listener?.invoke(empty) }
            return
        }

        val metadata = controller.metadata
        val playback = controller.playbackState
        val state = playback?.state
        val isPlaying = state == PlaybackState.STATE_PLAYING || state == PlaybackState.STATE_BUFFERING
        val pkg = controller.packageName ?: ""

        val title = metadata?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
            ?: ""
        val artist = metadata?.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE)
            ?: ""
        val album = metadata?.getString(MediaMetadata.METADATA_KEY_ALBUM) ?: ""
        val durationMs = (metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L)
            .coerceAtLeast(0L)
        val positionMs = computeLivePosition(controller)
        val speed = if ((playback?.playbackSpeed ?: 0f) > 0f) {
            playback!!.playbackSpeed.toDouble()
        } else {
            1.0
        }

        val trackKey = "$pkg|$title|$artist|$album|$durationMs"
        val needArtReload = forceArt || trackKey != lastTrackKey || lastArtBytes == null
        var sendArtBytes: ByteArray? = null

        if (needArtReload) {
            val loaded = extractArtworkBytes(metadata, pkg)
            if (loaded != null && loaded.isNotEmpty()) {
                val contentHash = loaded.contentHashCode().toString()
                val newArtKey = "$trackKey#$contentHash"
                if (newArtKey != lastArtKey || forceArt) {
                    lastArtKey = newArtKey
                    lastArtBytes = loaded
                    sendArtBytes = loaded
                }
            } else if (trackKey != lastTrackKey) {
                lastArtKey = "$trackKey#none"
                lastArtBytes = null
                sendArtBytes = null
            }
            lastTrackKey = trackKey
        }

        val snapshot = mapOf<String, Any?>(
            "hasSession" to (title.isNotEmpty() || playback != null),
            "isPlaying" to isPlaying,
            "title" to title,
            "artist" to artist,
            "album" to album,
            "packageName" to pkg,
            "appLabel" to friendlyAppName(pkg),
            "durationMs" to durationMs,
            "positionMs" to positionMs,
            "playbackSpeed" to speed,
            "syncedAtEpochMs" to System.currentTimeMillis(),
            "artKey" to lastArtKey,
            "artworkBytes" to (if (forceArt || sendArtBytes != null) lastArtBytes else null),
            "artIncluded" to (forceArt || sendArtBytes != null)
        )
        lastSnapshot = mapOf(
            "hasSession" to (title.isNotEmpty() || playback != null),
            "isPlaying" to isPlaying,
            "title" to title,
            "artist" to artist,
            "album" to album,
            "packageName" to pkg,
            "appLabel" to friendlyAppName(pkg),
            "durationMs" to durationMs,
            "positionMs" to positionMs,
            "playbackSpeed" to speed,
            "syncedAtEpochMs" to System.currentTimeMillis(),
            "artKey" to lastArtKey,
            "artworkBytes" to lastArtBytes,
            "artIncluded" to true
        )
        mainHandler.post { listener?.invoke(snapshot) }
    }

    private fun extractArtworkBytes(metadata: MediaMetadata?, pkg: String): ByteArray? {
        // 1. Direct bitmap keys in MediaMetadata
        val directBmp = metadata?.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
            ?: metadata?.getBitmap(MediaMetadata.METADATA_KEY_ART)
            ?: metadata?.getBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON)
        if (directBmp != null) {
            return compressBitmap(directBmp)
        }

        // 2. URI keys (content:// or android.resource://)
        val uriStr = metadata?.getString(MediaMetadata.METADATA_KEY_ALBUM_ART_URI)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_ART_URI)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_DISPLAY_ICON_URI)
        if (!uriStr.isNullOrBlank() && (uriStr.startsWith("content://") || uriStr.startsWith("file://") || uriStr.startsWith("android.resource://"))) {
            try {
                contentResolver.openInputStream(Uri.parse(uriStr))?.use { stream ->
                    val bmp = BitmapFactory.decodeStream(stream)
                    if (bmp != null) {
                        val compressed = compressBitmap(bmp)
                        if (compressed != null) return compressed
                    }
                }
            } catch (_: Exception) {
            }
        }

        // 3. Cached large icon from the player's media notification
        val cached = notificationArtworkByPkg[pkg]
        if (cached != null && cached.isNotEmpty()) {
            return cached
        }
        return null
    }

    private fun cacheNotificationArt(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras ?: return
        val hasMedia = sbn.notification.category == Notification.CATEGORY_TRANSPORT ||
            extras.containsKey(Notification.EXTRA_MEDIA_SESSION)
        if (!hasMedia) return

        try {
            var bmp: Bitmap? = null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                bmp = extras.getParcelable(Notification.EXTRA_LARGE_ICON_BIG, Bitmap::class.java)
                    ?: extras.getParcelable(Notification.EXTRA_LARGE_ICON, Bitmap::class.java)
            } else {
                @Suppress("DEPRECATION")
                bmp = (extras.get(Notification.EXTRA_LARGE_ICON_BIG) as? Bitmap)
                    ?: (extras.get(Notification.EXTRA_LARGE_ICON) as? Bitmap)
            }

            if (bmp == null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val icon: Icon? = sbn.notification.getLargeIcon()
                val drawable = icon?.loadDrawable(this)
                if (drawable is BitmapDrawable && drawable.bitmap != null) {
                    bmp = drawable.bitmap
                } else if (drawable != null && drawable.intrinsicWidth > 0 && drawable.intrinsicHeight > 0) {
                    val out = Bitmap.createBitmap(
                        drawable.intrinsicWidth.coerceAtMost(384),
                        drawable.intrinsicHeight.coerceAtMost(384),
                        Bitmap.Config.ARGB_8888
                    )
                    val canvas = Canvas(out)
                    drawable.setBounds(0, 0, canvas.width, canvas.height)
                    drawable.draw(canvas)
                    bmp = out
                }
            }

            if (bmp != null) {
                val compressed = compressBitmap(bmp)
                if (compressed != null) {
                    notificationArtworkByPkg[sbn.packageName] = compressed
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun compressBitmap(bitmap: Bitmap): ByteArray? {
        return try {
            val maxDim = 384
            val scaled = if (bitmap.width > maxDim || bitmap.height > maxDim) {
                val ratio = minOf(maxDim.toFloat() / bitmap.width, maxDim.toFloat() / bitmap.height)
                Bitmap.createScaledBitmap(
                    bitmap,
                    (bitmap.width * ratio).toInt().coerceAtLeast(1),
                    (bitmap.height * ratio).toInt().coerceAtLeast(1),
                    true
                )
            } else {
                bitmap
            }
            val out = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.JPEG, 86, out)
            out.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    private fun friendlyAppName(pkg: String): String {
        val lower = pkg.lowercase()
        return when {
            lower.contains("spotify") -> "Spotify"
            lower.contains("youtube.music") -> "YT Music"
            lower.contains("youtube") -> "YouTube"
            lower.contains("apple.android.music") -> "Apple Music"
            lower.contains("jio.media") || lower.contains("saavn") -> "JioSaavn"
            lower.contains("gaana") -> "Gaana"
            lower.contains("wynk") -> "Wynk"
            lower.contains("soundcloud") -> "SoundCloud"
            lower.contains("vlc") -> "VLC"
            lower.contains("amazon.mp3") -> "Amazon Music"
            else -> {
                try {
                    val info = packageManager.getApplicationInfo(pkg, 0)
                    packageManager.getApplicationLabel(info).toString()
                } catch (_: Exception) {
                    "Media"
                }
            }
        }
    }
}
