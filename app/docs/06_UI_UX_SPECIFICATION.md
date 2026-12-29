# 06 — UI/UX Specification

## 1. Design direction

Echo should feel like a calm accountability companion, not an aggressive blocker. It should communicate focus, confidence, and control. The experience should be consistent across Android and Windows while adapting layout and system affordances to each platform.

The current extension includes a side-panel setup/session experience, a call window, and a recap/celebration view. The Flutter app should preserve these core concepts while giving them a unified navigation model.

## 2. Navigation structure

Recommended top-level areas:

- **Home:** Current status, quick start, recent session summary.
- **Focus:** Configure and run a session.
- **Voice:** Clone/default voice, preview, language.
- **History:** Past session recaps.
- **Settings:** Permissions, monitoring, protected apps/sites, privacy, data deletion, backend status.

On Android, use bottom navigation or a compact navigation pattern. On Windows, use a navigation rail/sidebar with a wider content area. The underlying routes and state should be shared.

## 3. Screen specifications

### 3.1 Welcome/onboarding

Purpose: Explain Echo before requesting access.

Content:

- Echo value proposition: “Your own voice, calling you back.”
- Short explanation of task-aware accountability.
- Platform-specific explanation: Windows browser context versus Android foreground-app context.
- Privacy summary and link to detailed policy.
- Continue button.

Acceptance:

- Does not ask for Usage Access immediately without explanation.
- Does not imply Android can read browser URLs or app content.

### 3.2 Voice setup

Options:

1. Clone my voice.
2. Use a default voice.

Voice cloning flow:

- Clear explanation of what is recorded and why.
- Explicit, unchecked consent control.
- Guided recording/teleprompter.
- Recording progress, retake, preview, submit.
- Success state with voice profile name.
- Delete-clone action in settings.

Default voice flow:

- List backend-provided voices.
- Preview voice.
- Select voice and language.

The UI must not assume the README's current list is permanently fixed. Retrieve defaults from the backend.

### 3.3 Permissions and monitoring readiness

Show a checklist:

- Microphone permission (when voice input is used).
- Android Usage Access (Android only).
- Notification permission where required by the supported OS version/feature.
- Backend connectivity.
- Voice readiness.

Each item must show `granted`, `not granted`, `not required`, or `unavailable`. Provide an explanation and an action button to open the relevant settings screen.

### 3.4 Home/dashboard

Show:

- Greeting and current date/time if useful.
- Primary “Start focus session” action.
- Current monitoring state, if a session is active.
- Last session summary.
- Selected voice and language.
- Backend availability status without exposing secrets or internal configuration.

Avoid presenting monitoring as active when the collector has stopped or permission has been revoked.

### 3.5 Session setup

Fields:

- Task description (required, concrete wording encouraged).
- Duration: 25, 50, 90 minute presets and custom 1–180 minutes.
- Language: `en-IN`, `hi-IN`, `hinglish` for first parity release.
- Voice source/profile.
- Monitoring permission/status.

Before starting, show what Echo will monitor on this device. Android must say “foreground app usage” rather than “websites/tabs.”

### 3.6 Active focus session

Show:

- Task description.
- Remaining time and elapsed time.
- Monitoring active/paused/interrupted indicator.
- Current observed app/website label, where appropriate and privacy-safe.
- Number of prompts so far, within the configured limit.
- Pause, take break, and end session controls.

Do not show raw package names to ordinary users unless useful for troubleshooting. Prefer app display names.

### 3.7 Accountability call

This is the central Echo interaction.

Show:

- “Future you”/selected voice identity.
- Short generated opening line.
- Answer button.
- Type instead option.
- Dismiss/pause/emergency stop according to policy.
- Clear ring timeout indicator.

When recording:

- Recording indicator and timer.
- Stop and submit controls.
- Clear microphone status.
- Typed fallback.

When judging:

- Loading state and cancellation handling.
- No false indication that the backend has decided before a response arrives.

### 3.8 Verdict and follow-up

For `accept`:

- Display a concise reason/reply.
- Show grace expiry time.
- Return to session.

For `probe`:

- Display one follow-up question.
- Allow one response.
- Explain if the interaction cannot continue due to timeout/network failure.

For `reject`:

- Explain the verdict without insulting or shaming the user.
- Start the platform-specific visible intervention countdown.
- Always provide the user control defined in the session policy.

### 3.9 Session recap

Show:

- Focus duration versus planned duration.
- Number of classifications/interventions.
- Accepted/probed/rejected interactions.
- Grace time.
- Pauses/breaks.
- Monitoring interruptions.
- A neutral summary or encouraging next step.

Do not infer a clinical diagnosis, personality trait, or moral judgement from session activity.

### 3.10 Settings

Sections:

- Voice profile and delete clone.
- Language and default voice.
- Android usage access status (Android only).
- Microphone/notification permission status.
- Windows extension connection status (Windows only).
- Protected app/site list.
- Activity visibility and data-retention controls.
- Backend connection status.
- Clear local data.
- Privacy information and version/about.

## 4. Platform-specific UI behaviour

### Android

- Use system back behaviour consistently.
- Use notification controls only where the active session requires background operation.
- Make it clear that Android activity context is app-level, not page-level.
- Show an ongoing session notification if the selected execution model requires a foreground service.
- Do not present a fake “close app” operation.

### Windows

- Use keyboard shortcuts and focus management where suitable.
- Show Chrome extension connection status.
- Provide a way to reconnect the extension.
- Display tab title/hostname only where permitted by the existing privacy rules.
- A tab-close countdown must be visible and cancellable according to policy.

## 5. Responsive layout

The UI should use shared Flutter widgets and adaptive layout breakpoints:

- Compact: phone portrait.
- Medium: phone landscape/tablet/narrow desktop.
- Expanded: desktop window.

Avoid separate Android and Windows screen implementations when a responsive shared screen is sufficient. Platform-specific controls should be injected through view models/services rather than duplicated entire pages.

## 6. Accessibility requirements

- All interactive elements have semantic labels.
- Text contrast and touch target sizes meet platform guidance.
- The call can be read as text if audio is unavailable.
- Recording state is visual and accessible.
- Countdown is not communicated only through sound/colour.
- Reduce-motion preference is respected.
- Windows screens support keyboard navigation and visible focus.
- Android screens support TalkBack.

## 7. UI states to design explicitly

Every network- or permission-dependent screen needs:

- Loading.
- Success.
- Empty.
- Permission missing.
- Offline/backend unavailable.
- Provider timeout/rate limit.
- Recoverable error.
- Interrupted session.
- User-cancelled state.

Avoid silent failures and avoid showing stale “monitoring active” states.
