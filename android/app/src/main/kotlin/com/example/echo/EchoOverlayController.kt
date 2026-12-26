package com.example.echo

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView

/**
 * Native Android `TYPE_APPLICATION_OVERLAY` modal simulating an incoming Echo
 * check-in call over the current app.
 *
 * When an explanation is rejected ("closing" state), closing the modal requires
 * 3 consecutive taps on the small `×` button (resetting on tap elsewhere or
 * after 4 seconds of inactivity). A separate Emergency stop link always exits
 * the session cleanly so the user is never trapped.
 */
class EchoOverlayController(context: Context) {
    private val appContext = context.applicationContext
    private val windowManager =
        appContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private var rootView: View? = null
    private var callerView: TextView? = null
    private var taskView: TextView? = null
    private var statusBadgeView: TextView? = null
    private var messageView: TextView? = null
    private var hintView: TextView? = null
    private var closeButton: TextView? = null
    private var excuseInput: EditText? = null
    private var primaryButton: Button? = null
    private var secondaryButton: Button? = null
    private var progressBar: ProgressBar? = null
    private var emergencyLink: TextView? = null

    private var currentState: String = "idle"
    private var requiredCloseTaps: Int = 1
    private var consecutiveCloseTaps: Int = 0
    private var resetTapsRunnable: Runnable? = null

    fun showOrUpdate(payload: Map<String, Any?>): Boolean {
        if (!hasOverlayPermission(appContext)) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false

        mainHandler.post {
            val nextState = (payload["state"] as? String) ?: "ringing"
            val voiceName = (payload["voiceName"] as? String)?.takeIf { it.isNotBlank() }
                ?: "Future you"
            val task = (payload["task"] as? String)?.takeIf { it.isNotBlank() }
                ?: "Focus session"
            val activityLabel = (payload["activityLabel"] as? String)?.takeIf { it.isNotBlank() }
                ?: ""
            val message = (payload["message"] as? String)?.takeIf { it.isNotBlank() }
                ?: "Quick check-in on your focus session."
            val nextRequiredTaps = ((payload["requiredCloseTaps"] as? Number)?.toInt() ?: 1)
                .coerceAtLeast(1)

            val enteringNewReject =
                nextState == "closing" && currentState != "closing"
            currentState = nextState
            requiredCloseTaps = nextRequiredTaps
            if (enteringNewReject || nextState != "closing") {
                resetCloseTaps(updateUi = false)
            }

            if (rootView == null) {
                createView()
            }

            applyFocusFlags(needsKeyboard = nextState == "listening" || nextState == "probing")
            bindContent(
                state = nextState,
                voiceName = voiceName,
                task = task,
                activityLabel = activityLabel,
                message = message,
            )
        }
        return true
    }

    private var isOverlayRecording: Boolean = false
    private var recordSecondsElapsed: Int = 0
    private var recordTickRunnable: Runnable? = null

    fun dismiss() {
        mainHandler.post {
            stopOverlayRecording(submit = false)
            resetCloseTaps(updateUi = false)
            EchoMonitoringService.stopAudio()
            val view = rootView ?: return@post
            try {
                windowManager.removeView(view)
            } catch (_: IllegalArgumentException) {
                // Already detached.
            }
            rootView = null
            currentState = "idle"
        }
    }

    private fun createView() {
        val backdrop = FrameLayout(appContext).apply {
            setBackgroundColor(Color.parseColor("#B80C1214"))
            setPadding(dp(20), dp(24), dp(20), dp(24))
            // Tapping outside the card resets a partial 3-tap close streak.
            setOnClickListener {
                if (currentState == "closing" && consecutiveCloseTaps > 0) {
                    resetCloseTaps(updateUi = true)
                }
            }
        }

        val card = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            background = roundedRect(Color.parseColor("#162022"), dp(22), strokeColor = Color.parseColor("#2A3D40"))
            setPadding(dp(20), dp(18), dp(20), dp(18))
            isClickable = true
            setOnClickListener {
                if (currentState == "closing" && consecutiveCloseTaps > 0) {
                    resetCloseTaps(updateUi = true)
                }
            }
        }

        // Top row: badge + caller identity + small × close button.
        val headerRow = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val titleStack = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }

        statusBadgeView = TextView(appContext).apply {
            text = "ECHO CHECK-IN"
            setTextColor(Color.parseColor("#5EEAD4"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.08f
        }
        callerView = TextView(appContext).apply {
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(0, dp(2), 0, 0)
        }
        titleStack.addView(statusBadgeView)
        titleStack.addView(callerView)

        closeButton = TextView(appContext).apply {
            text = "×"
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#CBD5E1"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            background = roundedRect(Color.parseColor("#243336"), dp(14))
            contentDescription = "Close accountability prompt"
            layoutParams = LinearLayout.LayoutParams(dp(28), dp(28))
            setOnClickListener { handleCloseTap() }
        }

        headerRow.addView(titleStack)
        headerRow.addView(closeButton)
        card.addView(headerRow)

        // Task context pill.
        taskView = TextView(appContext).apply {
            setTextColor(Color.parseColor("#B2DFDB"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            background = roundedRect(Color.parseColor("#1D3233"), dp(10))
            setPadding(dp(10), dp(6), dp(10), dp(6))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(12) }
        }
        card.addView(taskView)

        // Main prompt / reply text.
        messageView = TextView(appContext).apply {
            setTextColor(Color.parseColor("#F1F5F9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            setLineSpacing(dp(3).toFloat(), 1f)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(16) }
        }
        card.addView(messageView)

        // Progress bar for `judging`.
        progressBar = ProgressBar(appContext).apply {
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(16)
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }
        card.addView(progressBar)

        // Typed excuse input for `listening` / `probing`.
        excuseInput = EditText(appContext).apply {
            hint = "Explain what you're checking…"
            setHintTextColor(Color.parseColor("#94A3B8"))
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            minLines = 2
            maxLines = 4
            background = roundedRect(
                Color.parseColor("#0F1718"),
                dp(12),
                strokeColor = Color.parseColor("#355054"),
            )
            setPadding(dp(12), dp(10), dp(12), dp(10))
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(14) }
        }
        card.addView(excuseInput)

        // Hint line (3-tap feedback / voice phase note).
        hintView = TextView(appContext).apply {
            setTextColor(Color.parseColor("#94A3B8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(10) }
        }
        card.addView(hintView)

        // Primary CTA.
        primaryButton = Button(appContext).apply {
            isAllCaps = false
            setTextColor(Color.WHITE)
            background = roundedRect(Color.parseColor("#0F766E"), dp(12))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(48),
            ).apply { topMargin = dp(16) }
        }
        card.addView(primaryButton)

        // Secondary CTA.
        secondaryButton = Button(appContext).apply {
            isAllCaps = false
            setTextColor(Color.parseColor("#CCFBF1"))
            background = roundedRect(
                Color.parseColor("#1D2A2C"),
                dp(12),
                strokeColor = Color.parseColor("#355054"),
            )
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(44),
            ).apply { topMargin = dp(8) }
        }
        card.addView(secondaryButton)

        // Safety exit — never trap the user during a real emergency.
        emergencyLink = TextView(appContext).apply {
            text = "Emergency stop session"
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#FCA5A5"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setPadding(dp(8), dp(12), dp(8), dp(2))
            setOnClickListener {
                ActivityEventBridge.emitStatus(
                    "notification_stop_requested",
                    "Session ended via emergency stop on overlay.",
                )
                dismiss()
            }
        }
        card.addView(emergencyLink)

        val cardParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER,
        )
        backdrop.addView(card, cardParams)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.CENTER
            softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        }

        windowManager.addView(backdrop, params)
        rootView = backdrop
    }

    private fun applyFocusFlags(needsKeyboard: Boolean) {
        val view = rootView ?: return
        val params = view.layoutParams as? WindowManager.LayoutParams ?: return
        val nextFlags = if (needsKeyboard) {
            params.flags and WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE.inv()
        } else {
            params.flags or WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        }
        if (nextFlags != params.flags) {
            params.flags = nextFlags
            try {
                windowManager.updateViewLayout(view, params)
            } catch (_: IllegalArgumentException) {
                // Ignore if detached mid-transition.
            }
        }
    }

    private fun bindContent(
        state: String,
        voiceName: String,
        task: String,
        activityLabel: String,
        message: String,
    ) {
        callerView?.text = voiceName
        taskView?.text = if (activityLabel.isNotEmpty()) {
            "Task: $task  ·  Opened: $activityLabel"
        } else {
            "Task: $task"
        }
        messageView?.text = message

        progressBar?.visibility = View.GONE
        excuseInput?.visibility = View.GONE
        hintView?.visibility = View.GONE
        primaryButton?.visibility = View.GONE
        secondaryButton?.visibility = View.GONE
        closeButton?.visibility = View.VISIBLE
        updateCloseButtonAppearance()

        when (state) {
            "ringing" -> {
                statusBadgeView?.text = "INCOMING CHECK-IN"
                primaryButton?.apply {
                    visibility = View.VISIBLE
                    text = "Answer & explain"
                    setOnClickListener {
                        ActivityEventBridge.emitOverlayAction("overlay_answer")
                    }
                }
                secondaryButton?.apply {
                    visibility = View.VISIBLE
                    text = "Open Echo"
                    setOnClickListener { openMainApp() }
                }
            }

            "listening", "probing" -> {
                statusBadgeView?.text =
                    if (state == "probing") "ONE FOLLOW-UP QUESTION" else "YOUR EXPLANATION"
                excuseInput?.visibility = View.VISIBLE
                val canRecord = EchoAudioRecorder.hasMicPermission(appContext)
                hintView?.apply {
                    visibility = View.VISIBLE
                    setTextColor(Color.parseColor("#94A3B8"))
                    text = if (canRecord) {
                        "Speak (up to 29s) or type a brief reason."
                    } else {
                        "Grant Microphone in Echo Settings to answer by voice, or type below."
                    }
                }
                primaryButton?.apply {
                    visibility = View.VISIBLE
                    if (isOverlayRecording) {
                        text = "Stop & submit (${recordSecondsElapsed}s / 29s)"
                        background = roundedRect(Color.parseColor("#B91C1C"), dp(12))
                        setOnClickListener { stopOverlayRecording(submit = true) }
                    } else {
                        text = "Submit typed explanation"
                        background = roundedRect(Color.parseColor("#0F766E"), dp(12))
                        setOnClickListener {
                            val text = excuseInput?.text?.toString()?.trim() ?: ""
                            if (text.isEmpty()) {
                                hintView?.text = "Write a brief reason or record your voice."
                                hintView?.setTextColor(Color.parseColor("#FCA5A5"))
                                return@setOnClickListener
                            }
                            excuseInput?.setText("")
                            ActivityEventBridge.emitOverlayAction(
                                "overlay_submit_excuse",
                                text = text,
                            )
                        }
                    }
                }
                if (canRecord && !isOverlayRecording) {
                    secondaryButton?.apply {
                        visibility = View.VISIBLE
                        text = "Record voice answer (max 29s)"
                        setOnClickListener { startOverlayRecording() }
                    }
                }
            }

            "judging" -> {
                statusBadgeView?.text = "EVALUATING"
                progressBar?.visibility = View.VISIBLE
                closeButton?.visibility = View.INVISIBLE
            }

            "grace" -> {
                statusBadgeView?.text = "EXCUSE ACCEPTED · GRACE ACTIVE"
                primaryButton?.apply {
                    visibility = View.VISIBLE
                    text = "Back to task"
                    setOnClickListener { dismiss() }
                }
            }

            "closing" -> {
                statusBadgeView?.text = "NO GOOD REASON FOUND"
                hintView?.apply {
                    visibility = View.VISIBLE
                    setTextColor(Color.parseColor("#FCA5A5"))
                    text = if (consecutiveCloseTaps == 0) {
                        "Tap the small × $requiredCloseTaps consecutive times to close."
                    } else {
                        val left = (requiredCloseTaps - consecutiveCloseTaps).coerceAtLeast(1)
                        "Tap × $left more time${if (left == 1) "" else "s"} consecutively to close."
                    }
                }
                secondaryButton?.apply {
                    visibility = View.VISIBLE
                    text = "Open Echo"
                    setOnClickListener { openMainApp() }
                }
            }
        }
    }

    private fun handleCloseTap() {
        if (currentState == "closing" && requiredCloseTaps > 1) {
            consecutiveCloseTaps++
            scheduleTapReset()
            if (consecutiveCloseTaps >= requiredCloseTaps) {
                resetCloseTaps(updateUi = false)
                ActivityEventBridge.emitOverlayAction("overlay_dismiss_after_reject")
                dismiss()
                return
            }
            updateCloseButtonAppearance()
            val left = requiredCloseTaps - consecutiveCloseTaps
            hintView?.visibility = View.VISIBLE
            hintView?.setTextColor(Color.parseColor("#FCA5A5"))
            hintView?.text =
                "Tap × $left more consecutive time${if (left == 1) "" else "s"} to close."
            return
        }

        if (currentState == "ringing") {
            ActivityEventBridge.emitOverlayAction("overlay_decline")
            return
        }

        ActivityEventBridge.emitOverlayAction("overlay_dismiss")
        dismiss()
    }

    private fun updateCloseButtonAppearance() {
        val btn = closeButton ?: return
        if (currentState == "closing" && consecutiveCloseTaps > 0) {
            btn.text = "$consecutiveCloseTaps"
            btn.setTextColor(Color.WHITE)
            btn.background = roundedRect(Color.parseColor("#B91C1C"), dp(14))
            btn.contentDescription =
                "Close prompt, $consecutiveCloseTaps of $requiredCloseTaps consecutive taps"
        } else {
            btn.text = "×"
            btn.setTextColor(Color.parseColor("#CBD5E1"))
            btn.background = roundedRect(Color.parseColor("#243336"), dp(14))
            btn.contentDescription = if (currentState == "closing") {
                "Close prompt — tap $requiredCloseTaps consecutive times"
            } else {
                "Close accountability prompt"
            }
        }
    }

    private fun scheduleTapReset() {
        resetTapsRunnable?.let { mainHandler.removeCallbacks(it) }
        val runnable = Runnable {
            if (currentState == "closing") {
                resetCloseTaps(updateUi = true)
            }
        }
        resetTapsRunnable = runnable
        mainHandler.postDelayed(runnable, CONSECUTIVE_TAP_TIMEOUT_MS)
    }

    private fun resetCloseTaps(updateUi: Boolean) {
        resetTapsRunnable?.let { mainHandler.removeCallbacks(it) }
        resetTapsRunnable = null
        consecutiveCloseTaps = 0
        if (updateUi) {
            updateCloseButtonAppearance()
            if (currentState == "closing") {
                hintView?.text =
                    "Tap the small × $requiredCloseTaps consecutive times to close."
            }
        }
    }

    private fun startOverlayRecording() {
        if (!EchoAudioRecorder.hasMicPermission(appContext)) return
        EchoMonitoringService.stopAudio()
        val started = EchoMonitoringService.startRecording(
            context = appContext,
            maxDurationMs = EchoAudioRecorder.DEFAULT_MAX_DURATION_MS,
            onMaxDurationReached = { wav ->
                mainHandler.post {
                    clearRecordingTimer()
                    isOverlayRecording = false
                    ActivityEventBridge.emitOverlayAudio(wav)
                }
            },
        )
        if (!started) {
            hintView?.text = "Microphone busy — type your reason below."
            hintView?.setTextColor(Color.parseColor("#FCA5A5"))
            return
        }
        isOverlayRecording = true
        recordSecondsElapsed = 0
        primaryButton?.apply {
            text = "Stop & submit (0s / 29s)"
            background = roundedRect(Color.parseColor("#B91C1C"), dp(12))
            setOnClickListener { stopOverlayRecording(submit = true) }
        }
        secondaryButton?.visibility = View.GONE
        hintView?.apply {
            setTextColor(Color.parseColor("#5EEAD4"))
            text = "Recording in memory (never saved to disk)…"
        }
        val tick = object : Runnable {
            override fun run() {
                if (!isOverlayRecording) return
                recordSecondsElapsed++
                primaryButton?.text = "Stop & submit (${recordSecondsElapsed}s / 29s)"
                mainHandler.postDelayed(this, 1000L)
            }
        }
        recordTickRunnable = tick
        mainHandler.postDelayed(tick, 1000L)
    }

    private fun stopOverlayRecording(submit: Boolean) {
        if (!isOverlayRecording) return
        isOverlayRecording = false
        clearRecordingTimer()
        if (submit) {
            val wav = EchoMonitoringService.stopRecording()
            if (wav != null && wav.size > EchoAudioRecorder.WAV_HEADER_SIZE) {
                ActivityEventBridge.emitOverlayAudio(wav)
            } else {
                hintView?.text = "Didn't catch any audio — try again or type below."
                hintView?.setTextColor(Color.parseColor("#FCA5A5"))
                primaryButton?.background = roundedRect(Color.parseColor("#0F766E"), dp(12))
            }
        } else {
            EchoMonitoringService.cancelRecording()
        }
    }

    private fun clearRecordingTimer() {
        recordTickRunnable?.let { mainHandler.removeCallbacks(it) }
        recordTickRunnable = null
    }

    private fun openMainApp() {
        val launchIntent = Intent(appContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        appContext.startActivity(launchIntent)
        dismiss()
    }

    private fun roundedRect(
        fillColor: Int,
        radiusPx: Int,
        strokeColor: Int? = null,
    ): GradientDrawable {
        return GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = radiusPx.toFloat()
            setColor(fillColor)
            if (strokeColor != null) {
                setStroke(dp(1), strokeColor)
            }
        }
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            appContext.resources.displayMetrics,
        ).toInt()
    }

    companion object {
        private const val CONSECUTIVE_TAP_TIMEOUT_MS = 4000L

        fun hasOverlayPermission(context: Context): Boolean {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Settings.canDrawOverlays(context)
            } else {
                true
            }
        }
    }
}
