package com.example.echo

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicBoolean

/**
 * In-memory PCM -> WAV microphone recorder using Android [AudioRecord].
 *
 * Strictly adheres to Echo's privacy guarantee: audio bytes are held only in
 * memory and never written to disk, logs, or analytics.
 */
class EchoAudioRecorder(private val context: Context) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val recordingFlag = AtomicBoolean(false)

    private var audioRecord: AudioRecord? = null
    private var captureThread: Thread? = null
    private var pcmBuffer: ByteArrayOutputStream? = null
    private var autoStopRunnable: Runnable? = null

    val isRecording: Boolean
        get() = recordingFlag.get()

    @SuppressLint("MissingPermission")
    fun startRecording(
        maxDurationMs: Long = DEFAULT_MAX_DURATION_MS,
        onMaxDurationReached: ((ByteArray) -> Unit)? = null,
    ): Boolean {
        if (!hasMicPermission(context)) return false
        if (recordingFlag.get()) return true

        val minBuf = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        if (minBuf <= 0) return false

        val bufferSize = maxOf(minBuf * 2, SAMPLE_RATE / 2)
        val recorder = try {
            AudioRecord(
                MediaRecorder.AudioSource.MIC,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                bufferSize,
            )
        } catch (_: Exception) {
            return false
        }

        if (recorder.state != AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            return false
        }

        val out = ByteArrayOutputStream(SAMPLE_RATE * 2 * 10)
        pcmBuffer = out
        audioRecord = recorder
        recordingFlag.set(true)

        try {
            recorder.startRecording()
        } catch (_: IllegalStateException) {
            recordingFlag.set(false)
            recorder.release()
            audioRecord = null
            pcmBuffer = null
            return false
        }

        val maxBytes = ((SAMPLE_RATE * BYTES_PER_SAMPLE) * (maxDurationMs / 1000.0)).toInt()
            .coerceAtLeast(SAMPLE_RATE * BYTES_PER_SAMPLE)

        val thread = Thread({
            val chunk = ByteArray(minOf(4096, bufferSize))
            while (recordingFlag.get()) {
                val read = try {
                    recorder.read(chunk, 0, chunk.size)
                } catch (_: Exception) {
                    break
                }
                if (read > 0) {
                    synchronized(out) {
                        val remaining = maxBytes - out.size()
                        if (remaining <= 0) {
                            recordingFlag.set(false)
                        } else {
                            out.write(chunk, 0, minOf(read, remaining))
                        }
                    }
                }
            }
        }, "EchoAudioRecorder")
        captureThread = thread
        thread.start()

        val runnable = Runnable {
            if (recordingFlag.get()) {
                val wav = stopRecording()
                if (wav != null && wav.size > WAV_HEADER_SIZE) {
                    onMaxDurationReached?.invoke(wav)
                }
            }
        }
        autoStopRunnable = runnable
        mainHandler.postDelayed(runnable, maxDurationMs.coerceIn(1000L, HARD_MAX_DURATION_MS))
        return true
    }

    fun stopRecording(): ByteArray? {
        autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
        autoStopRunnable = null

        val wasRecording = recordingFlag.getAndSet(false)
        val recorder = audioRecord
        val thread = captureThread
        val out = pcmBuffer
        audioRecord = null
        captureThread = null
        pcmBuffer = null

        if (recorder != null) {
            try {
                if (wasRecording && recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    recorder.stop()
                }
            } catch (_: IllegalStateException) {
                // Ignore if already stopped.
            }
            try {
                recorder.release()
            } catch (_: Exception) {
                // Ignore release error.
            }
        }

        if (thread != null) {
            try {
                thread.join(400L)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
        }

        val pcmBytes = out?.let {
            synchronized(it) { it.toByteArray() }
        } ?: return null

        if (pcmBytes.isEmpty()) return null
        return wrapPcmAsWav(pcmBytes)
    }

    fun cancelRecording() {
        stopRecording()
    }

    private fun wrapPcmAsWav(pcm: ByteArray): ByteArray {
        val totalDataLen = pcm.size + 36
        val byteRate = SAMPLE_RATE * CHANNELS * BYTES_PER_SAMPLE
        val header = ByteBuffer.allocate(WAV_HEADER_SIZE).order(ByteOrder.LITTLE_ENDIAN)

        header.put('R'.code.toByte())
        header.put('I'.code.toByte())
        header.put('F'.code.toByte())
        header.put('F'.code.toByte())
        header.putInt(totalDataLen)
        header.put('W'.code.toByte())
        header.put('A'.code.toByte())
        header.put('V'.code.toByte())
        header.put('E'.code.toByte())
        header.put('f'.code.toByte())
        header.put('m'.code.toByte())
        header.put('t'.code.toByte())
        header.put(' '.code.toByte())
        header.putInt(16) // PCM subchunk size
        header.putShort(1) // AudioFormat = PCM
        header.putShort(CHANNELS.toShort())
        header.putInt(SAMPLE_RATE)
        header.putInt(byteRate)
        header.putShort((CHANNELS * BYTES_PER_SAMPLE).toShort()) // Block align
        header.putShort(16) // Bits per sample
        header.put('d'.code.toByte())
        header.put('a'.code.toByte())
        header.put('t'.code.toByte())
        header.put('a'.code.toByte())
        header.putInt(pcm.size)

        val wav = ByteArray(WAV_HEADER_SIZE + pcm.size)
        System.arraycopy(header.array(), 0, wav, 0, WAV_HEADER_SIZE)
        System.arraycopy(pcm, 0, wav, WAV_HEADER_SIZE, pcm.size)
        return wav
    }

    companion object {
        const val SAMPLE_RATE = 16000
        const val CHANNELS = 1
        const val BYTES_PER_SAMPLE = 2
        const val WAV_HEADER_SIZE = 44
        const val DEFAULT_MAX_DURATION_MS = 29000L
        const val HARD_MAX_DURATION_MS = 29000L

        fun hasMicPermission(context: Context): Boolean {
            return ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.RECORD_AUDIO,
            ) == PackageManager.PERMISSION_GRANTED
        }
    }
}
