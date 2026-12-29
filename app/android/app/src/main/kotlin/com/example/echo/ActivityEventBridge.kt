package com.example.echo

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * In-process bridge forwarding normalized activity observations and collector
 * status events between [EchoMonitoringService] and [MainActivity].
 */
object ActivityEventBridge {
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    var observationSink: EventChannel.EventSink? = null

    @Volatile
    var statusSink: EventChannel.EventSink? = null

    @Volatile
    var isServiceRunning: Boolean = false

    @Volatile
    private var pendingAction: String? = null

    fun emitObservation(payload: Map<String, Any?>) {
        mainHandler.post {
            observationSink?.success(payload)
        }
    }

    fun emitStatus(type: String, message: String? = null) {
        if (type == "notification_stop_requested") {
            val sink = statusSink
            if (sink == null) {
                pendingAction = "stop"
                return
            }
            mainHandler.post {
                val activeSink = statusSink
                if (activeSink != null) {
                    activeSink.success(
                        mapOf(
                            "type" to type,
                            "message" to message,
                        ),
                    )
                } else {
                    pendingAction = "stop"
                }
            }
            return
        }

        mainHandler.post {
            statusSink?.success(
                mapOf(
                    "type" to type,
                    "message" to message,
                ),
            )
        }
    }

    fun emitOverlayAction(type: String, text: String? = null) {
        mainHandler.post {
            statusSink?.success(
                mapOf(
                    "type" to type,
                    "message" to text,
                ),
            )
        }
    }

    fun emitOverlayAudio(wavBytes: ByteArray) {
        mainHandler.post {
            statusSink?.success(
                mapOf(
                    "type" to "overlay_submit_audio",
                    "audioBytes" to wavBytes,
                ),
            )
        }
    }

    fun emitVoiceSample(wavBytes: ByteArray) {
        mainHandler.post {
            statusSink?.success(
                mapOf(
                    "type" to "voice_sample_ready",
                    "audioBytes" to wavBytes,
                ),
            )
        }
    }

    fun consumePendingAction(): String? {
        val action = pendingAction
        pendingAction = null
        return action
    }
}
