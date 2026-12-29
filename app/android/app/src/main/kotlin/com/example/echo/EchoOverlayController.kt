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
import android.widget.ScrollView
import android.widget.TextView

/**
 * Native Android `TYPE_APPLICATION_OVERLAY` modal simulating an incoming Echo
 * check-in call over the current app, styled to match Echo's midnight-cerulean
 * horizon palette (`sky`, `sea`, `coral`), borderless squircle cards, glowing
 * orb badge, and pill CTAs.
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
    private var cardView: LinearLayout? = null
    private var orbView: EchoSignalOrbView? = null
    private var statusDotView: View? = null
    private var statusBadgeView: TextView? = null
    private var callerView: TextView? = null
    private var taskPillView: TextView? = null
    private var openedPillView: TextView? = null
    private var messageBoxView: LinearLayout? = null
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

    fun isRecording(): Boolean = isOverlayRecording

    fun showOrUpdate(payload: Map<String, Any?>): Boolean {
        if (!hasOverlayPermission(appContext)) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false

        val update = {
            if (!hasOverlayPermission(appContext)) {
                false
            } else {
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

                if (isOverlayRecording && nextState != "listening" && nextState != "probing") {
                    stopOverlayRecording(submit = false)
                }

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
                if (rootView == null) {
                    currentState = "idle"
                    false
                } else {
                    applyFocusFlags(needsKeyboard = nextState == "listening" || nextState == "probing")
                    applyMoodTheme(nextState)
                    bindContent(
                        state = nextState,
                        voiceName = voiceName,
                        task = task,
                        activityLabel = activityLabel,
                        message = message,
                    )
                    true
                }
            }
        }

        return if (Looper.myLooper() == Looper.getMainLooper()) {
            update()
        } else {
            mainHandler.post { update() }
            true
        }
    }

    private var isOverlayRecording: Boolean = false
    private var recordSecondsElapsed: Int = 0
    private var recordTickRunnable: Runnable? = null

    fun dismiss() {
        mainHandler.post {
            stopOverlayRecording(submit = false)
            resetCloseTaps(updateUi = false)
            EchoMonitoringService.stopAudio()
            val view = rootView
            if (view != null) {
                try {
                    windowManager.removeView(view)
                } catch (_: RuntimeException) {
                    // Already detached or invalid window token.
                }
            }
            clearViewRefs()
            currentState = "idle"
        }
    }

    private fun clearViewRefs() {
        rootView = null
        cardView = null
        orbView = null
        statusDotView = null
        statusBadgeView = null
        callerView = null
        taskPillView = null
        openedPillView = null
        messageBoxView = null
        messageView = null
        hintView = null
        closeButton = null
        excuseInput = null
        primaryButton = null
        secondaryButton = null
        progressBar = null
        emergencyLink = null
    }

    private fun createView() {
        val backdrop = FrameLayout(appContext).apply {
            background = skyBackdrop()
            setPadding(dp(20), dp(28), dp(20), dp(28))
            // Tapping outside the card resets a partial 3-tap close streak.
            setOnClickListener {
                if (currentState == "closing" && consecutiveCloseTaps > 0) {
                    resetCloseTaps(updateUi = true)
                }
            }
        }

        val card = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            background = roundedRect(Color.parseColor("#CC051320"), dp(28))
            setPadding(dp(22), dp(20), dp(22), dp(20))
            isClickable = true
            elevation = dp(16).toFloat()
            setOnClickListener {
                if (currentState == "closing" && consecutiveCloseTaps > 0) {
                    resetCloseTaps(updateUi = true)
                }
            }
        }
        cardView = card

        // Top row: minimal dot + status label, and circular × button.
        val topBar = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }

        val statusPill = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            background = roundedRect(Color.parseColor("#2E62AEF0"), dp(999))
            setPadding(dp(11), dp(6), dp(12), dp(6))
        }
        statusDotView = View(appContext).apply {
            background = circleDrawable(Color.parseColor("#CFE9FF"))
            layoutParams = LinearLayout.LayoutParams(dp(6), dp(6)).apply {
                marginEnd = dp(7)
            }
        }
        statusBadgeView = TextView(appContext).apply {
            text = "Incoming check-in"
            setTextColor(Color.parseColor("#CFE9FF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            letterSpacing = 0.01f
        }
        statusPill.addView(statusDotView)
        statusPill.addView(statusBadgeView)

        val spacer = View(appContext).apply {
            layoutParams = LinearLayout.LayoutParams(0, 0, 1f)
        }

        closeButton = TextView(appContext).apply {
            text = "×"
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#E6F2F8FC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            background = circleDrawable(Color.parseColor("#26D4ECFC"))
            contentDescription = "Close accountability prompt"
            layoutParams = LinearLayout.LayoutParams(dp(30), dp(30))
            setOnClickListener { handleCloseTap() }
        }

        topBar.addView(statusPill)
        topBar.addView(spacer)
        topBar.addView(closeButton)
        card.addView(topBar)

        // Same GPU-accelerated 3D swirling orb as Echo's in-app SignalOrb.
        orbView = EchoSignalOrbView(appContext).apply {
            setMood("ringing")
            layoutParams = LinearLayout.LayoutParams(dp(116), dp(116)).apply {
                topMargin = dp(18)
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }
        card.addView(orbView)

        // Caller identity.
        callerView = TextView(appContext).apply {
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#F2F8FC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            letterSpacing = -0.02f
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(12) }
        }
        card.addView(callerView)

        // Quiet borderless context pills (Task + Opened app).
        val chipsColumn = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(10) }
        }

        taskPillView = TextView(appContext).apply {
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#E2F1FA"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            maxLines = 2
            background = roundedRect(Color.parseColor("#14D6EEFF"), dp(999))
            setPadding(dp(14), dp(6), dp(14), dp(6))
        }
        openedPillView = TextView(appContext).apply {
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#CFE9FF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            maxLines = 1
            background = roundedRect(Color.parseColor("#2462AEF0"), dp(999))
            setPadding(dp(12), dp(5), dp(12), dp(5))
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(6) }
        }
        chipsColumn.addView(taskPillView)
        chipsColumn.addView(openedPillView)
        card.addView(chipsColumn)

        // Spoken prompt / reply caption container (soft borderless tint).
        val msgBox = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            background = roundedRect(Color.parseColor("#59020A12"), dp(18))
            setPadding(dp(16), dp(14), dp(16), dp(14))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(16) }
        }
        messageView = TextView(appContext).apply {
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#F2F8FC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.create(Typeface.SERIF, Typeface.NORMAL)
            setLineSpacing(dp(4).toFloat(), 1f)
        }
        msgBox.addView(messageView)
        messageBoxView = msgBox
        card.addView(msgBox)

        // Progress bar for `judging`.
        progressBar = ProgressBar(appContext).apply {
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                dp(32),
                dp(32),
            ).apply {
                topMargin = dp(16)
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }
        card.addView(progressBar)

        // Borderless rounded excuse input for `listening` / `probing`.
        excuseInput = EditText(appContext).apply {
            hint = "Explain what you're checking…"
            setHintTextColor(Color.parseColor("#80D2E8F6"))
            setTextColor(Color.parseColor("#F2F8FC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            minLines = 2
            maxLines = 4
            background = roundedRect(Color.parseColor("#66020A12"), dp(16))
            setPadding(dp(14), dp(12), dp(14), dp(12))
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(14) }
        }
        card.addView(excuseInput)

        // Hint line (3-tap feedback / voice phase note).
        hintView = TextView(appContext).apply {
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#B8E2F1FA"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(12) }
        }
        card.addView(hintView)

        // Luminous pill primary CTA (`#EEF6FB` with `#061826` ink).
        primaryButton = Button(appContext).apply {
            isAllCaps = false
            stateListAnimator = null
            setTextColor(Color.parseColor("#061826"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14.5f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            background = roundedRect(Color.parseColor("#EEF6FB"), dp(999))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(50),
            ).apply { topMargin = dp(18) }
        }
        card.addView(primaryButton)

        // Soft translucent pill secondary CTA.
        secondaryButton = Button(appContext).apply {
            isAllCaps = false
            stateListAnimator = null
            setTextColor(Color.parseColor("#F2F8FC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            background = roundedRect(Color.parseColor("#1FD6EEFF"), dp(999))
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(46),
            ).apply { topMargin = dp(9) }
        }
        card.addView(secondaryButton)

        // Quiet safety exit — never trap the user during a real emergency.
        emergencyLink = TextView(appContext).apply {
            text = "Emergency stop"
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#FFCBC0"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            setPadding(dp(12), dp(14), dp(12), dp(2))
            setOnClickListener {
                ActivityEventBridge.emitStatus(
                    "notification_stop_requested",
                    "Session ended via emergency stop on overlay.",
                )
                dismiss()
            }
        }
        card.addView(emergencyLink)

        val scrollView = ScrollView(appContext).apply {
            isVerticalScrollBarEnabled = false
            overScrollMode = View.OVER_SCROLL_IF_CONTENT_SCROLLS
            addView(
                card,
                ViewGroup.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                ),
            )
        }
        val scrollParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER,
        )
        backdrop.addView(scrollView, scrollParams)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.CENTER
            softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        }

        try {
            windowManager.addView(backdrop, params)
            rootView = backdrop
        } catch (_: RuntimeException) {
            clearViewRefs()
        }
    }

    private fun applyMoodTheme(state: String) {
        val backdrop = rootView ?: return
        val card = cardView ?: return
        val orb = orbView ?: return
        val statusDot = statusDotView ?: return
        val statusText = statusBadgeView ?: return
        val statusContainer = statusText.parent as? LinearLayout

        orb.setMood(state)
        when (state) {
            "grace" -> {
                backdrop.background = seaBackdrop()
                card.background = roundedRect(Color.parseColor("#CC062023"), dp(28))
                statusContainer?.background = roundedRect(Color.parseColor("#335FC4BC"), dp(999))
                statusDot.background = circleDrawable(Color.parseColor("#C6F2EC"))
                statusText.setTextColor(Color.parseColor("#C6F2EC"))
                openedPillView?.background = roundedRect(Color.parseColor("#2E5FC4BC"), dp(999))
                openedPillView?.setTextColor(Color.parseColor("#C6F2EC"))
            }

            "closing" -> {
                backdrop.background = coralBackdrop()
                card.background = roundedRect(Color.parseColor("#CC260C08"), dp(28))
                statusContainer?.background = roundedRect(Color.parseColor("#38F64932"), dp(999))
                statusDot.background = circleDrawable(Color.parseColor("#FFCBC0"))
                statusText.setTextColor(Color.parseColor("#FFCBC0"))
                openedPillView?.background = roundedRect(Color.parseColor("#30F64932"), dp(999))
                openedPillView?.setTextColor(Color.parseColor("#FFCBC0"))
            }

            else -> {
                backdrop.background = skyBackdrop()
                card.background = roundedRect(Color.parseColor("#CC051320"), dp(28))
                statusContainer?.background = roundedRect(Color.parseColor("#2E62AEF0"), dp(999))
                statusDot.background = circleDrawable(Color.parseColor("#CFE9FF"))
                statusText.setTextColor(Color.parseColor("#CFE9FF"))
                openedPillView?.background = roundedRect(Color.parseColor("#2462AEF0"), dp(999))
                openedPillView?.setTextColor(Color.parseColor("#CFE9FF"))
            }
        }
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
            } catch (_: RuntimeException) {
                // Ignore if detached mid-transition or token invalidated.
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
        taskPillView?.text = "Task: $task"
        if (activityLabel.isNotEmpty()) {
            openedPillView?.visibility = View.VISIBLE
            openedPillView?.text = "Opened: $activityLabel"
        } else {
            openedPillView?.visibility = View.GONE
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
                statusBadgeView?.text = "Incoming check-in"
                primaryButton?.apply {
                    visibility = View.VISIBLE
                    text = "Answer & explain"
                    setTextColor(Color.parseColor("#061826"))
                    background = roundedRect(Color.parseColor("#EEF6FB"), dp(999))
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
                    if (state == "probing") "Follow-up question" else "Listening"
                excuseInput?.visibility = View.VISIBLE
                val canRecord = EchoAudioRecorder.hasMicPermission(appContext)
                hintView?.apply {
                    visibility = View.VISIBLE
                    setTextColor(Color.parseColor("#B8E2F1FA"))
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
                        setTextColor(Color.WHITE)
                        background = roundedRect(Color.parseColor("#E32D14"), dp(999))
                        setOnClickListener { stopOverlayRecording(submit = true) }
                    } else {
                        text = "Submit explanation"
                        setTextColor(Color.parseColor("#061826"))
                        background = roundedRect(Color.parseColor("#EEF6FB"), dp(999))
                        setOnClickListener {
                            val text = excuseInput?.text?.toString()?.trim() ?: ""
                            if (text.isEmpty()) {
                                hintView?.text = "Write a brief reason or record your voice."
                                hintView?.setTextColor(Color.parseColor("#FFCBC0"))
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
                statusBadgeView?.text = "Evaluating"
                progressBar?.visibility = View.VISIBLE
                closeButton?.visibility = View.INVISIBLE
            }

            "grace" -> {
                statusBadgeView?.text = "Grace active"
                primaryButton?.apply {
                    visibility = View.VISIBLE
                    text = "Back to task"
                    setTextColor(Color.parseColor("#061826"))
                    background = roundedRect(Color.parseColor("#EEF6FB"), dp(999))
                    setOnClickListener { dismiss() }
                }
            }

            "closing" -> {
                statusBadgeView?.text = "No good reason"
                hintView?.apply {
                    visibility = View.VISIBLE
                    setTextColor(Color.parseColor("#FFCBC0"))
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
            hintView?.setTextColor(Color.parseColor("#FFCBC0"))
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
            btn.background = circleDrawable(Color.parseColor("#E32D14"))
            btn.contentDescription =
                "Close prompt, $consecutiveCloseTaps of $requiredCloseTaps consecutive taps"
        } else {
            btn.text = "×"
            btn.setTextColor(Color.parseColor("#E6F2F8FC"))
            btn.background = circleDrawable(Color.parseColor("#26D4ECFC"))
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
                    if (!isOverlayRecording || rootView == null) return@post
                    clearRecordingTimer()
                    isOverlayRecording = false
                    ActivityEventBridge.emitOverlayAudio(wav)
                }
            },
        )
        if (!started) {
            hintView?.text = "Microphone busy — type your reason below."
            hintView?.setTextColor(Color.parseColor("#FFCBC0"))
            return
        }
        isOverlayRecording = true
        recordSecondsElapsed = 0
        primaryButton?.apply {
            text = "Stop & submit (0s / 29s)"
            setTextColor(Color.WHITE)
            background = roundedRect(Color.parseColor("#E32D14"), dp(999))
            setOnClickListener { stopOverlayRecording(submit = true) }
        }
        secondaryButton?.visibility = View.GONE
        hintView?.apply {
            setTextColor(Color.parseColor("#C6F2EC"))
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
                hintView?.setTextColor(Color.parseColor("#FFCBC0"))
                primaryButton?.apply {
                    text = "Submit explanation"
                    setTextColor(Color.parseColor("#061826"))
                    background = roundedRect(Color.parseColor("#EEF6FB"), dp(999))
                    setOnClickListener {
                        val text = excuseInput?.text?.toString()?.trim() ?: ""
                        if (text.isEmpty()) {
                            hintView?.text = "Write a brief reason or record your voice."
                            hintView?.setTextColor(Color.parseColor("#FFCBC0"))
                            return@setOnClickListener
                        }
                        excuseInput?.setText("")
                        ActivityEventBridge.emitOverlayAction(
                            "overlay_submit_excuse",
                            text = text,
                        )
                    }
                }
                if (EchoAudioRecorder.hasMicPermission(appContext)) {
                    secondaryButton?.apply {
                        visibility = View.VISIBLE
                        text = "Record voice answer (max 29s)"
                        setOnClickListener { startOverlayRecording() }
                    }
                }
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

    private fun skyBackdrop(): GradientDrawable = GradientDrawable(
        GradientDrawable.Orientation.TOP_BOTTOM,
        intArrayOf(
            Color.parseColor("#E604080B"),
            Color.parseColor("#E6052746"),
            Color.parseColor("#E00C497E"),
            Color.parseColor("#DA2A7DB8"),
        ),
    )

    private fun seaBackdrop(): GradientDrawable = GradientDrawable(
        GradientDrawable.Orientation.TOP_BOTTOM,
        intArrayOf(
            Color.parseColor("#E604080B"),
            Color.parseColor("#E6072B30"),
            Color.parseColor("#E0165E61"),
            Color.parseColor("#DA45A29D"),
        ),
    )

    private fun coralBackdrop(): GradientDrawable = GradientDrawable(
        GradientDrawable.Orientation.TOP_BOTTOM,
        intArrayOf(
            Color.parseColor("#E6040608"),
            Color.parseColor("#E6220B09"),
            Color.parseColor("#E0591F16"),
            Color.parseColor("#DAA84A36"),
        ),
    )

    private fun circleDrawable(fillColor: Int): GradientDrawable {
        return GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(fillColor)
        }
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
