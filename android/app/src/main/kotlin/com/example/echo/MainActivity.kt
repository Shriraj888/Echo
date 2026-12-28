package com.example.echo

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingNotificationResult: MethodChannel.Result? = null
    private var pendingMicResult: MethodChannel.Result? = null
    private var myObservationSink: EventChannel.EventSink? = null
    private var myStatusSink: EventChannel.EventSink? = null
    private var startedRecordingInActivity: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EchoMonitoringService.ensureNotificationChannels(this)

        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getPermissionStatus" -> {
                    val granted = UsageEventReader.hasUsageStatsPermission(this)
                    result.success(if (granted) "granted" else "denied")
                }

                "requestPermission" -> {
                    openUsageAccessSettings()
                    val granted = UsageEventReader.hasUsageStatsPermission(this)
                    result.success(if (granted) "granted" else "denied")
                }

                "getNotificationPermissionStatus" -> {
                    result.success(UsageEventReader.getNotificationPermissionStatus(this))
                }

                "requestNotificationPermission" -> {
                    requestNotificationPermission(result)
                }

                "startMonitoring" -> {
                    if (!UsageEventReader.hasUsageStatsPermission(this)) {
                        result.error(
                            "PERMISSION_MISSING",
                            "Usage Access permission is required before starting monitoring.",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    val sessionId = call.argument<String>("sessionId") ?: ""
                    val taskLabel = call.argument<String>("taskLabel") ?: "Focus session"
                    val pollIntervalMs =
                        (call.argument<Number>("pollIntervalMs")?.toLong()) ?: 3000L

                    val serviceIntent = Intent(this, EchoMonitoringService::class.java).apply {
                        action = EchoMonitoringService.ACTION_START
                        putExtra(EchoMonitoringService.EXTRA_SESSION_ID, sessionId)
                        putExtra(EchoMonitoringService.EXTRA_TASK_LABEL, taskLabel)
                        putExtra(EchoMonitoringService.EXTRA_POLL_INTERVAL_MS, pollIntervalMs)
                    }
                    try {
                        ContextCompat.startForegroundService(this, serviceIntent)
                        result.success(true)
                    } catch (err: Exception) {
                        result.error(
                            "SERVICE_START_FAILED",
                            err.message ?: "Failed to start foreground monitoring service.",
                            null,
                        )
                    }
                }

                "stopMonitoring" -> {
                    val stopIntent = Intent(this, EchoMonitoringService::class.java).apply {
                        action = EchoMonitoringService.ACTION_STOP
                    }
                    stopService(stopIntent)
                    ActivityEventBridge.isServiceRunning = false
                    EchoMonitoringService.cancelPromptNotification(this)
                    EchoMonitoringService.dismissOverlay(this)
                    EchoMonitoringService.stopAudio()
                    result.success(true)
                }

                "isMonitoring" -> {
                    result.success(ActivityEventBridge.isServiceRunning)
                }

                "showPromptNotification" -> {
                    val title = call.argument<String>("title") ?: "Echo check-in"
                    val body = call.argument<String>("body") ?: "Open Echo to respond."
                    EchoMonitoringService.showPromptNotification(this, title, body)
                    result.success(true)
                }

                "cancelPromptNotification" -> {
                    EchoMonitoringService.cancelPromptNotification(this)
                    result.success(true)
                }

                "getOverlayPermissionStatus" -> {
                    val granted = EchoOverlayController.hasOverlayPermission(this)
                    result.success(if (granted) "granted" else "denied")
                }

                "requestOverlayPermission" -> {
                    openOverlaySettings()
                    val granted = EchoOverlayController.hasOverlayPermission(this)
                    result.success(if (granted) "granted" else "denied")
                }

                "showOverlayModal" -> {
                    val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any?>()
                    val payload = HashMap<String, Any?>()
                    for ((key, value) in args) {
                        if (key is String) payload[key] = value
                    }
                    result.success(EchoMonitoringService.showOverlay(this, payload))
                }

                "dismissOverlayModal" -> {
                    EchoMonitoringService.dismissOverlay(this)
                    result.success(true)
                }

                "playAudioB64" -> {
                    val audioB64 = call.argument<String>("audioB64") ?: ""
                    result.success(EchoMonitoringService.playAudioB64(this, audioB64))
                }

                "stopAudio" -> {
                    EchoMonitoringService.stopAudio()
                    result.success(true)
                }

                "setCallAudioFocus" -> {
                    val active = call.argument<Boolean>("active") ?: false
                    EchoMonitoringService.setCallAudioFocus(this, active)
                    result.success(true)
                }

                "getMicPermissionStatus" -> {
                    val granted = EchoAudioRecorder.hasMicPermission(this)
                    result.success(if (granted) "granted" else "denied")
                }

                "requestMicPermission" -> {
                    requestMicPermission(result)
                }

                "startRecording" -> {
                    if (!EchoAudioRecorder.hasMicPermission(this)) {
                        result.error(
                            "PERMISSION_MISSING",
                            "Microphone permission is required to record audio.",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    val maxDurationMs = (call.argument<Number>("maxDurationMs")?.toLong())
                        ?: EchoAudioRecorder.DEFAULT_MAX_DURATION_MS
                    val purpose = call.argument<String>("purpose") ?: "excuse"
                    EchoMonitoringService.stopAudio()
                    val started = EchoMonitoringService.startRecording(
                        context = this,
                        maxDurationMs = maxDurationMs,
                        onMaxDurationReached = { wav ->
                            startedRecordingInActivity = false
                            if (purpose == "voice_clone") {
                                ActivityEventBridge.emitOverlayAction("voice_sample_max_reached")
                                mainHandlerPostVoiceSample(wav)
                            } else {
                                ActivityEventBridge.emitStatus("recording_max_reached")
                                ActivityEventBridge.emitOverlayAudio(wav)
                            }
                        },
                    )
                    if (started) {
                        startedRecordingInActivity = true
                    }
                    result.success(started)
                }

                "stopRecording" -> {
                    startedRecordingInActivity = false
                    result.success(EchoMonitoringService.stopRecording())
                }

                "cancelRecording" -> {
                    startedRecordingInActivity = false
                    EchoMonitoringService.cancelRecording()
                    result.success(true)
                }

                "isRecording" -> {
                    result.success(EchoMonitoringService.isRecording())
                }

                "getInstalledApps" -> {
                    result.success(UsageEventReader.listLaunchableApps(this))
                }

                "consumePendingAction" -> {
                    result.success(ActivityEventBridge.consumePendingAction())
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, OBSERVATION_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    myObservationSink = events
                    ActivityEventBridge.observationSink = events
                }

                override fun onCancel(arguments: Any?) {
                    if (ActivityEventBridge.observationSink === myObservationSink) {
                        ActivityEventBridge.observationSink = null
                    }
                    myObservationSink = null
                }
            },
        )

        EventChannel(messenger, STATUS_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    myStatusSink = events
                    ActivityEventBridge.statusSink = events
                }

                override fun onCancel(arguments: Any?) {
                    if (ActivityEventBridge.statusSink === myStatusSink) {
                        ActivityEventBridge.statusSink = null
                    }
                    myStatusSink = null
                }
            },
        )
    }

    override fun onResume() {
        super.onResume()
        ActivityEventBridge.emitStatus("app_resumed")
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == NOTIFICATION_PERMISSION_REQUEST_CODE) {
            val callback = pendingNotificationResult
            pendingNotificationResult = null
            if (callback != null) {
                val granted = grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
                callback.success(if (granted) "granted" else "denied")
            }
            return
        }
        if (requestCode == MIC_PERMISSION_REQUEST_CODE) {
            val callback = pendingMicResult
            pendingMicResult = null
            if (callback != null) {
                val granted = grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
                callback.success(if (granted) "granted" else "denied")
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        if (myObservationSink != null && ActivityEventBridge.observationSink === myObservationSink) {
            ActivityEventBridge.observationSink = null
        }
        myObservationSink = null
        if (myStatusSink != null && ActivityEventBridge.statusSink === myStatusSink) {
            ActivityEventBridge.statusSink = null
        }
        myStatusSink = null
        pendingNotificationResult = null
        pendingMicResult = null
        if (startedRecordingInActivity && !EchoMonitoringService.isOverlayRecording()) {
            EchoMonitoringService.cancelRecording()
        }
        startedRecordingInActivity = false
        super.onDestroy()
    }

    private fun mainHandlerPostVoiceSample(wav: ByteArray) {
        ActivityEventBridge.emitVoiceSample(wav)
    }

    private fun openUsageAccessSettings() {
        val packageSpecific = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
            data = Uri.parse("package:$packageName")
        }
        try {
            startActivity(packageSpecific)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            startActivity(fallback)
        }
    }

    private fun openOverlaySettings() {
        val packageSpecific = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:$packageName"),
        )
        try {
            startActivity(packageSpecific)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
            startActivity(fallback)
        }
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success("notRequired")
            return
        }
        val alreadyGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (alreadyGranted) {
            result.success("granted")
            return
        }
        if (pendingNotificationResult != null) {
            result.error("REQUEST_IN_FLIGHT", "Notification permission request already active.", null)
            return
        }
        pendingNotificationResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST_CODE,
        )
    }

    private fun requestMicPermission(result: MethodChannel.Result) {
        if (EchoAudioRecorder.hasMicPermission(this)) {
            result.success("granted")
            return
        }
        if (pendingMicResult != null) {
            result.error("REQUEST_IN_FLIGHT", "Microphone permission request already active.", null)
            return
        }
        pendingMicResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            MIC_PERMISSION_REQUEST_CODE,
        )
    }

    companion object {
        private const val METHOD_CHANNEL = "echo/activity_monitor"
        private const val OBSERVATION_CHANNEL = "echo/activity_events"
        private const val STATUS_CHANNEL = "echo/activity_status"
        private const val NOTIFICATION_PERMISSION_REQUEST_CODE = 4201
        private const val MIC_PERMISSION_REQUEST_CODE = 4202
    }
}
