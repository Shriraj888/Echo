package com.example.echo

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaDataSource
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Base64

/**
 * Plays Echo's base64-encoded WAV responses strictly from memory using
 * [MediaDataSource] (never writes audio to disk or logs) and manages
 * transient [AudioManager] focus so background music/video pauses during
 * accountability calls.
 */
class EchoAudioPlayer(context: Context) {
    private val appContext = context.applicationContext
    private val audioManager =
        appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private var mediaPlayer: MediaPlayer? = null
    private var focusRequest: AudioFocusRequest? = null
    private var callFocusHeld: Boolean = false

    private val speechAttributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    private val focusChangeListener = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS ||
            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
        ) {
            stopPlaybackOnly()
        }
    }

    fun setCallAudioFocus(active: Boolean) {
        mainHandler.post {
            if (active) {
                callFocusHeld = true
                requestFocus()
            } else {
                callFocusHeld = false
                if (mediaPlayer == null) {
                    abandonFocus()
                }
            }
        }
    }

    fun playWavBase64(audioB64: String): Boolean {
        if (audioB64.isBlank()) return false
        val bytes = try {
            Base64.decode(audioB64, Base64.DEFAULT)
        } catch (_: IllegalArgumentException) {
            return false
        }
        if (bytes.isEmpty()) return false

        mainHandler.post {
            stopPlaybackOnly()
            requestFocus()

            val player = MediaPlayer()
            mediaPlayer = player
            try {
                player.setAudioAttributes(speechAttributes)
                player.setDataSource(InMemoryByteDataSource(bytes))
                player.setOnPreparedListener { mp ->
                    try {
                        mp.start()
                    } catch (_: IllegalStateException) {
                        stopPlaybackOnly()
                        if (!callFocusHeld) abandonFocus()
                    }
                }
                player.setOnCompletionListener {
                    stopPlaybackOnly()
                    if (!callFocusHeld) abandonFocus()
                }
                player.setOnErrorListener { _, _, _ ->
                    stopPlaybackOnly()
                    if (!callFocusHeld) abandonFocus()
                    true
                }
                player.prepareAsync()
            } catch (_: Exception) {
                stopPlaybackOnly()
                if (!callFocusHeld) abandonFocus()
            }
        }
        return true
    }

    fun stopAll() {
        mainHandler.post {
            callFocusHeld = false
            stopPlaybackOnly()
            abandonFocus()
        }
    }

    private fun stopPlaybackOnly() {
        val player = mediaPlayer ?: return
        mediaPlayer = null
        try {
            if (player.isPlaying) {
                player.stop()
            }
        } catch (_: IllegalStateException) {
            // Ignore invalid state during teardown.
        }
        try {
            player.reset()
        } catch (_: Exception) {
            // Ignore during teardown.
        }
        try {
            player.release()
        } catch (_: Exception) {
            // Ignore during teardown.
        }
    }

    private fun requestFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (focusRequest == null) {
                focusRequest = AudioFocusRequest.Builder(
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE,
                )
                    .setAudioAttributes(speechAttributes)
                    .setAcceptsDelayedFocusGain(false)
                    .setOnAudioFocusChangeListener(focusChangeListener)
                    .build()
            }
            focusRequest?.let { audioManager.requestAudioFocus(it) }
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                focusChangeListener,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE,
            )
        }
    }

    private fun abandonFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(focusChangeListener)
        }
    }

    private class InMemoryByteDataSource(private val data: ByteArray) : MediaDataSource() {
        override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
            if (position >= data.size) return -1
            val remaining = data.size - position.toInt()
            val count = minOf(size, remaining)
            System.arraycopy(data, position.toInt(), buffer, offset, count)
            return count
        }

        override fun getSize(): Long = data.size.toLong()

        override fun close() {
            // Byte array lives in memory and is collected with this source.
        }
    }
}
