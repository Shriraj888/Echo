package com.example.echo

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * User-initiated foreground service active ONLY during a running Echo focus
 * session. Shows a transparent ongoing notification with `Open Echo` and
 * `End session` actions (no 1-tap `Pause`).
 */
class EchoMonitoringService : Service() {
    private lateinit var eventReader: UsageEventReader
    private var workerThread: HandlerThread? = null
    private var workerHandler: Handler? = null

    private var pollIntervalMs: Long = DEFAULT_POLL_INTERVAL_MS
    private var taskLabel: String = "Focus session"
    private var sessionStartMs: Long = 0L
    private var lastQueryEndMs: Long = 0L
    private var isScreenInteractive: Boolean = true
    private var isPolling: Boolean = false
    private var receiverRegistered: Boolean = false

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    ActivityEventBridge.emitStatus("screen_off")
                }
                Intent.ACTION_SCREEN_ON -> {
                    isScreenInteractive = true
                    // Avoid replaying stale pre-sleep transitions.
                    lastQueryEndMs = System.currentTimeMillis()
                    ActivityEventBridge.emitStatus("screen_on")
                }
            }
        }
    }

    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!isPolling) return

            if (!UsageEventReader.hasUsageStatsPermission(this@EchoMonitoringService)) {
                ActivityEventBridge.emitStatus(
                    "permission_revoked",
                    "Usage Access was revoked during your focus session.",
                )
                stopSelfSafely()
                return
            }

            if (isScreenInteractive) {
                val nowMs = System.currentTimeMillis()
                val windowStart = maxOf(
                    sessionStartMs,
                    lastQueryEndMs - OVERLAP_WINDOW_MS,
                )
                try {
                    val observations = eventReader.readNewForegroundEvents(windowStart, nowMs)
                    for (obs in observations) {
                        ActivityEventBridge.emitObservation(obs)
                    }
                    lastQueryEndMs = nowMs
                } catch (err: Exception) {
                    ActivityEventBridge.emitStatus(
                        "collector_error",
                        err.message ?: "Failed to read usage events.",
                    )
                    stopSelfSafely()
                    return
                }
            }

            workerHandler?.postDelayed(this, pollIntervalMs)
        }
    }

    override fun onCreate() {
        super.onCreate()
        eventReader = UsageEventReader(applicationContext)
        ensureNotificationChannels(this)
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        isScreenInteractive = powerManager?.isInteractive ?: true

        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(screenReceiver, filter)
        }
        receiverRegistered = true

        workerThread = HandlerThread("EchoUsagePoller").also { it.start() }
        workerHandler = Handler(workerThread!!.looper)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP_FROM_NOTIFICATION -> {
                ActivityEventBridge.emitStatus(
                    "notification_stop_requested",
                    "Session ended from notification.",
                )
                stopSelfSafely()
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                stopSelfSafely()
                return START_NOT_STICKY
            }
            else -> {
                if (!UsageEventReader.hasUsageStatsPermission(this)) {
                    ActivityEventBridge.emitStatus(
                        "permission_revoked",
                        "Usage Access is required to start monitoring.",
                    )
                    stopSelfSafely()
                    return START_NOT_STICKY
                }
                taskLabel = intent?.getStringExtra(EXTRA_TASK_LABEL)
                    ?.takeIf { it.isNotBlank() }
                    ?: "Focus session"
                pollIntervalMs = (intent?.getLongExtra(
                    EXTRA_POLL_INTERVAL_MS,
                    DEFAULT_POLL_INTERVAL_MS,
                ) ?: DEFAULT_POLL_INTERVAL_MS).coerceIn(MIN_POLL_INTERVAL_MS, MAX_POLL_INTERVAL_MS)

                startInForeground()
                startPollingLoop()
                return START_NOT_STICKY
            }
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Never leave a zombie monitoring notification running after the user
        // swipes Echo away from Recents; next launch restores as `interrupted`.
        stopSelfSafely()
        super.onTaskRemoved(rootIntent)
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        isPolling = false
        workerHandler?.removeCallbacksAndMessages(null)
        workerThread?.quitSafely()
        workerThread = null
        workerHandler = null

        if (receiverRegistered) {
            try {
                unregisterReceiver(screenReceiver)
            } catch (_: IllegalArgumentException) {
                // Receiver already unregistered.
            }
            receiverRegistered = false
        }
        cancelPromptNotification(this)
        dismissOverlay(this)
        stopAudio()
        cancelRecording()
        ActivityEventBridge.isServiceRunning = false
        super.onDestroy()
    }

    private fun startInForeground() {
        val notification = buildOngoingNotification(taskLabel)
        val fgsType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
        } else {
            0
        }
        ServiceCompat.startForeground(this, ONGOING_NOTIFICATION_ID, notification, fgsType)
        ActivityEventBridge.isServiceRunning = true
    }

    private fun startPollingLoop() {
        val now = System.currentTimeMillis()
        sessionStartMs = now
        lastQueryEndMs = now
        eventReader.resetSession()
        isPolling = true
        workerHandler?.removeCallbacks(pollRunnable)
        workerHandler?.postDelayed(pollRunnable, pollIntervalMs)
    }

    private fun stopSelfSafely() {
        isPolling = false
        workerHandler?.removeCallbacksAndMessages(null)
        dismissOverlay(this)
        stopAudio()
        cancelRecording()
        ActivityEventBridge.isServiceRunning = false
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun buildOngoingNotification(task: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val stopIntent = Intent(this, EchoMonitoringService::class.java).apply {
            action = ACTION_STOP_FROM_NOTIFICATION
        }
        val stopPendingIntent = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_FOCUS_SESSION)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Focus session active · $task")
            .setContentText("Monitoring foreground app usage only")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(openPendingIntent)
            .addAction(0, "Open Echo", openPendingIntent)
            .addAction(0, "End session", stopPendingIntent)
            .build()
    }

    companion object {
        const val ACTION_START = "com.example.echo.action.START_MONITORING"
        const val ACTION_STOP = "com.example.echo.action.STOP_MONITORING"
        const val ACTION_STOP_FROM_NOTIFICATION = "com.example.echo.action.STOP_FROM_NOTIFICATION"

        const val EXTRA_SESSION_ID = "sessionId"
        const val EXTRA_TASK_LABEL = "taskLabel"
        const val EXTRA_POLL_INTERVAL_MS = "pollIntervalMs"

        const val CHANNEL_FOCUS_SESSION = "echo_focus_session"
        const val CHANNEL_ACCOUNTABILITY_PROMPT = "echo_accountability_prompt"

        const val ONGOING_NOTIFICATION_ID = 1001
        const val PROMPT_NOTIFICATION_ID = 1002

        private const val DEFAULT_POLL_INTERVAL_MS = 3000L
        private const val MIN_POLL_INTERVAL_MS = 1000L
        private const val MAX_POLL_INTERVAL_MS = 15000L
        private const val OVERLAP_WINDOW_MS = 1500L

        fun ensureNotificationChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return

            val sessionChannel = NotificationChannel(
                CHANNEL_FOCUS_SESSION,
                "Active focus session",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Shown while Echo is actively monitoring foreground apps during a focus session."
                setShowBadge(false)
            }

            val promptChannel = NotificationChannel(
                CHANNEL_ACCOUNTABILITY_PROMPT,
                "Accountability check-ins",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Alerts when Echo wants to check in about a drifting app or deliver a gentle reminder."
            }

            manager.createNotificationChannel(sessionChannel)
            manager.createNotificationChannel(promptChannel)
        }

        fun showPromptNotification(
            context: Context,
            title: String,
            body: String,
        ) {
            if (UsageEventReader.getNotificationPermissionStatus(context) == "denied") {
                return
            }
            ensureNotificationChannels(context)
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPendingIntent = PendingIntent.getActivity(
                context,
                2,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val notification = NotificationCompat.Builder(context, CHANNEL_ACCOUNTABILITY_PROMPT)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setContentIntent(openPendingIntent)
                .addAction(0, "Open Echo", openPendingIntent)
                .build()

            manager.notify(PROMPT_NOTIFICATION_ID, notification)
        }

        fun cancelPromptNotification(context: Context) {
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
            manager.cancel(PROMPT_NOTIFICATION_ID)
        }

        @Volatile
        private var overlayController: EchoOverlayController? = null

        private fun getOrCreateOverlay(context: Context): EchoOverlayController {
            val existing = overlayController
            if (existing != null) return existing
            return synchronized(this) {
                overlayController ?: EchoOverlayController(context.applicationContext).also {
                    overlayController = it
                }
            }
        }

        fun showOverlay(context: Context, payload: Map<String, Any?>): Boolean {
            return getOrCreateOverlay(context).showOrUpdate(payload)
        }

        fun dismissOverlay(context: Context) {
            overlayController?.dismiss()
        }

        @Volatile
        private var audioPlayer: EchoAudioPlayer? = null

        private fun getOrCreateAudioPlayer(context: Context): EchoAudioPlayer {
            val existing = audioPlayer
            if (existing != null) return existing
            return synchronized(this) {
                audioPlayer ?: EchoAudioPlayer(context.applicationContext).also {
                    audioPlayer = it
                }
            }
        }

        fun playAudioB64(context: Context, audioB64: String): Boolean {
            return getOrCreateAudioPlayer(context).playWavBase64(audioB64)
        }

        fun setCallAudioFocus(context: Context, active: Boolean) {
            getOrCreateAudioPlayer(context).setCallAudioFocus(active)
        }

        fun stopAudio() {
            audioPlayer?.stopAll()
        }

        @Volatile
        private var audioRecorder: EchoAudioRecorder? = null

        private fun getOrCreateAudioRecorder(context: Context): EchoAudioRecorder {
            val existing = audioRecorder
            if (existing != null) return existing
            return synchronized(this) {
                audioRecorder ?: EchoAudioRecorder(context.applicationContext).also {
                    audioRecorder = it
                }
            }
        }

        fun startRecording(
            context: Context,
            maxDurationMs: Long,
            onMaxDurationReached: ((ByteArray) -> Unit)? = null,
        ): Boolean {
            return getOrCreateAudioRecorder(context).startRecording(
                maxDurationMs = maxDurationMs,
                onMaxDurationReached = onMaxDurationReached,
            )
        }

        fun stopRecording(): ByteArray? = audioRecorder?.stopRecording()

        fun cancelRecording() {
            audioRecorder?.cancelRecording()
        }

        fun isRecording(): Boolean = audioRecorder?.isRecording == true
    }
}
