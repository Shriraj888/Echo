# 04 — Session Engine and Accountability Workflow

## 1. Purpose

This document defines how a focus session behaves independently of whether activity comes from Android or Windows. The state machine belongs in shared Dart code.

The current repository README describes a browser-first state flow and a set of timing defaults. This document preserves that product experience while making intervention actions platform-aware.

## 2. Session configuration

A session contains:

```text
Session
- sessionId
- taskDescription
- startedAt
- plannedDuration
- languageMode
- voiceSource (clone | default)
- voiceId or defaultSpeaker
- status
- callCount
- breakUsed
- previousExcuses[]
- graceRecords[]
- cooldownUntil
- currentActivity (latest normalized observation)
- eventHistory[] (minimal, bounded)
```

Initial presets should mirror the existing product: 25, 50, and 90 minutes, with a custom duration from 1 to 180 minutes. These values should be configuration, not UI constants scattered across the app.

## 3. State machine

Recommended states:

- `idle`: No active session.
- `preparing`: Checking required permission, backend health, and voice readiness.
- `watching`: Session is active and activity is being observed.
- `suspect`: Current observation is classified as potentially drifting and the dwell timer is running.
- `ringing`: Accountability call/prompt is being presented.
- `listening`: User is speaking or preparing a typed explanation.
- `judging`: Backend is transcribing/evaluating the explanation.
- `probing`: One follow-up question is being presented.
- `grace`: Temporary accepted grace period is active.
- `closing`: A visible intervention countdown is active.
- `paused`: User has paused or taken a break.
- `interrupted`: Monitoring or application lifecycle interruption requires user attention.
- `completed`: Session duration ended normally.
- `stopped`: User ended the session.

```mermaid
stateDiagram-v2
    [*] --> idle
    idle --> preparing: Start session
    preparing --> watching: Checks pass
    preparing --> idle: User cancels / checks fail
    watching --> suspect: drifting classification
    suspect --> watching: on_task / unsure / activity changed
    suspect --> ringing: dwell threshold reached
    ringing --> listening: Answer
    ringing --> closing: Ring timeout / decline
    listening --> judging: Submit voice or text
    judging --> grace: accept
    judging --> probing: probe
    probing --> listening: Follow-up response
    judging --> closing: reject
    grace --> watching: Grace expires
    closing --> watching: Countdown completes / action handled
    watching --> paused: Break or pause
    suspect --> paused: Pause
    ringing --> paused: User pause / emergency stop
    listening --> paused: User pause / emergency stop
    paused --> watching: Resume
    watching --> interrupted: Collector unavailable
    interrupted --> watching: User confirms resume and collector recovers
    watching --> completed: Time expires
    watching --> stopped: End session
    paused --> stopped: End session
    completed --> [*]
    stopped --> [*]
```

The final transitions must be implemented with explicit guards. In particular, a user pause/end action must take precedence over an automated intervention.

## 4. Baseline timing and thresholds

The existing README documents these values. Make them centrally configurable and review them with evaluation data.

| Setting | Existing documented default | Notes |
|---|---:|---|
| Activity debounce | 1.5 seconds | Avoid classification on rapid tab/app switching. |
| Drifting dwell | 20 seconds | Require sustained drift before a call. |
| Accepted grace | 5 minutes | Current product baseline. |
| Call cooldown | 3 minutes | Prevent repeated calls. |
| Maximum calls per session | 4 | Safety/annoyance limit. |
| Break | 5 minutes, once/session | User-controlled break. |
| Ring timeout | 30 seconds | Existing browser baseline; keep configurable. |
| Answer timeout | 90 seconds | Voice or typed answer window. |
| Recorded speech limit | 29 seconds | Existing Saaras flow constraint in README. |
| Rejection countdown | 10 seconds | Visible countdown on Windows tab close; mobile action differs. |
| Drift threshold | 0.65 | Existing documented Prism threshold. |
| Solid threshold | 0.60 | Existing documented threshold. |
| Weak threshold | 0.60 | Existing documented threshold. |
| Repeat threshold | 0.70 | Existing documented repeat threshold. |

Threshold meanings and exact score fields must be verified against the current backend response schema before implementation.

## 5. Activity-to-decision flow

1. Receive `ActivityObservation`.
2. Ignore it when there is no active session, the session is paused, or the event is stale/duplicate.
3. Apply platform protection rules.
4. Apply debounce and cache.
5. Submit task + normalized activity + evidence granularity to backend.
6. Receive `on_task`, `unsure`, or `drifting`.
7. `on_task`: cancel any active drift timer and continue watching.
8. `unsure`: avoid an intrusive action; optionally retain low-impact context for the recap.
9. `drifting`: enter `suspect`; start or continue the dwell timer for the same activity identity.
10. If the activity changes or becomes on-task before the dwell expires, cancel the timer.
11. If the dwell expires and cooldown/call limits allow it, open an accountability interaction.

A cached classification can be reused only when the task and activity identity are equivalent. On Android, app-level classification should not be treated as equivalent to a browser-tab classification.

## 6. Accountability interaction

### Opening

The backend generates a short, context-aware opening line and synthesizes it using either the cloned voice or selected default voice. The UI should display the same message as text so that the user is not dependent on audio playback.

### User response

- Prefer speech when microphone permission is available and the user chooses it.
- Always allow typed response as fallback.
- Show recording state, elapsed time, and stop/submit controls.
- Do not upload audio before the user submits the response.
- Respect the maximum recording and answer windows.

### Judgement

The backend returns one of:

- `accept`: the explanation is considered sufficiently grounded in the task.
- `probe`: the explanation is borderline and needs one clarification.
- `reject`: the explanation does not justify the diversion under the session policy.

The response should include a machine-readable decision and a user-facing reply. The client should validate the response schema and handle unknown decisions safely.

### Probe

- Allow one follow-up question per interaction.
- Include the first response and follow-up question in the second evaluation context.
- Do not count the first borderline response as a repeat excuse before the final decision.
- If the follow-up times out or is abandoned, apply a documented safe fallback. The default should be non-destructive on Android.

## 7. Platform-specific intervention policy

### Windows

The existing Chrome extension can close the specific tab it monitors after the visible countdown, subject to the user's extension permissions and the existing safety rules. Preserve the current emergency stop, pause, and protected-site handling.

### Android

Echo must not claim it can close or control an arbitrary third-party application. After sustained drift (and with explicit user-granted `SYSTEM_ALERT_WINDOW` permission), Echo can simulate a phone-call-style check-in modal over the current app (falling back to a high-priority notification if overlay permission is not granted).

- The caller identity asks about the current task; the user can explain by text (voice input arrives in Phase 4).
- **Decision update (26 Dec 2026):** If no good reason is found (`reject`), dismissing the modal requires **3 consecutive taps** on the small `×` button (resetting on tap elsewhere or after 4 seconds of inactivity) to break autopilot without force-closing another app.
- A separate Emergency stop / End session control always remains immediately accessible.

Do not use Accessibility Services merely to imitate tab closure or force another app to close. That is outside the initial scope and creates substantial policy, privacy, and reliability concerns.

## 8. Grace, cooldown, and repeat memory

- An accepted excuse creates a time-bounded grace record for the relevant activity identity.
- A grace record expires automatically and must not be extended indefinitely by repeated prompts.
- Cooldown applies even when the user switches away and back.
- Repeat memory should be session-scoped in the first release.
- Keep only the minimal textual/context representation needed for repeat detection; do not store raw audio.
- At session end, clear transient state according to the data-retention policy.

For Android, decide whether grace applies to a package name, a package plus category, or a broader activity key. Do not reuse Windows host-level grace semantics blindly.

## 9. Pause, break, stop, and emergency control

These actions must be available and must not be interpreted as a rejected excuse:

- `Pause`: stops activity evaluation and intervention timers.
- `Take break`: applies the configured break duration and usage limit.
- `End session`: immediately ends the session without penalty.
- `Emergency stop`: dismisses active prompt/audio, stops collector activity, and ends or pauses the session according to a clearly documented user choice.

The Android ongoing notification, when required for background execution, must provide an obvious way back to Echo and a supported stop/pause action.

## 10. Session recap

Suggested metrics:

- Planned and actual focus duration.
- Total time in active session.
- Number of activity observations classified as on-task/unsure/drifting.
- Number of accountability prompts.
- Accepted, probed, and rejected explanations.
- Total grace time granted.
- Number of manual pauses/breaks.
- Monitoring interruption duration and reason.

Do not equate number of app switches with productivity or shame the user. Explain that estimates are based on observed signals and may be incomplete.

## 11. Recovery and idempotency

- Every state transition should have a timestamp and reason code.
- Every activity event should have an ID or deduplication key.
- Every interaction should have an interaction ID so duplicate submissions do not create multiple judgements.
- Timers should be reconstructed from persisted expiry timestamps, not only in-memory delayed callbacks.
- After process death, ask the user to resume where appropriate; do not silently restart monitoring.
- Stale events must never trigger a call or tab/app intervention.
