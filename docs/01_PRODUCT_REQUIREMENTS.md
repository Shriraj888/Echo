# 01 — Product Requirements

## 1. Product summary

**Product name:** Echo  
**Product statement:** Your own voice, calling you back.  
**Category:** Personal productivity and self-accountability assistant.  
**Target clients:** Android and Windows desktop, using a shared Flutter/Dart application codebase.  
**Existing companion component:** Chrome Manifest V3 extension for detailed browser context on Windows.

Echo helps a user stay aligned with a self-selected task. It detects potentially distracting activity, waits long enough to avoid reacting to brief app switches, and asks the user to explain the context. It uses voice interaction and AI-assisted evaluation to encourage a deliberate return to the task.

Echo is designed for voluntary self-accountability. It is not a parental-control product, employee surveillance product, device-management product, or security enforcement tool.

## 2. Problem statement

Conventional website blockers often treat a whole domain as distracting. That approach can block useful activity as well as entertainment: a user may need YouTube for a lesson, a browser for documentation, or a messaging app for a task-related conversation. Users can also disable a blocker without considering why they left the task.

Echo takes a more contextual approach:

1. Ask the user what they intend to work on.
2. Observe only the activity signals needed for that session.
3. Estimate whether the activity supports the stated task.
4. Give the user an opportunity to explain uncertain or drifting activity.
5. Respond proportionately, with an easy pause and emergency stop.
6. Summarise the session so the user can learn from patterns.

## 3. Product goals

### G1 — Preserve the defining Echo experience

The cross-platform app must retain task-aware accountability, the user's selected voice, spoken or typed explanations, an optional follow-up, grace time, repeat-excuse awareness, and a session recap.

### G2 — Provide a real Android experience

Android users must be able to start a focus session and receive accountability prompts based on foreground-application usage, after explicitly granting Usage Access. The mobile experience must be useful even though app-level monitoring provides less context than a browser extension.

### G3 — Provide a Windows desktop experience

Windows users must be able to use a Flutter desktop interface while retaining detailed Chrome tab context through the existing extension. The extension should not need to be rewritten in Flutter.

### G4 — Share logic wherever it is meaningful

Session rules, data models, API client, state transitions, timers, verdict handling, voice workflow orchestration, and recap calculations should live in shared Dart modules. Only operating-system and browser data collection, plus platform-specific intervention actions, should differ.

### G5 — Reuse the current AI backend

The existing Express backend and its Sarvam integrations should remain the trusted service boundary. The Flutter client must not contain the Sarvam API key.

### G6 — Make monitoring transparent and controllable

The user must understand what Echo observes, why a permission is needed, when monitoring is active, what data leaves the device, and how to pause or stop monitoring.

## 4. Non-goals

The first release is not expected to:

- Inspect every running process or every background service on Android.
- Read the contents of other applications, private messages, keystrokes, passwords, or form values.
- Identify exact browser URLs or tabs on Android using UsageStatsManager alone.
- Silently close or control another Android application's screen.
- Prevent a determined user from force-stopping or uninstalling Echo.
- Provide enterprise-grade device enforcement.
- Synchronise full session history across multiple devices unless a later authenticated account/sync feature is explicitly designed.
- Replace the existing landing page or immediately remove the existing Chrome extension.

## 5. User stories

### Onboarding and preferences

- As a new user, I can understand what Echo does before enabling monitoring.
- As a user, I can choose voice cloning or a default synthetic voice.
- As a user, I must explicitly consent before Echo creates a clone of my voice.
- As a user, I can select a supported spoken language or mode.
- As a user, I can grant or revoke the relevant platform permissions and see their status.

### Focus session

- As a user, I can enter a concrete task and choose a duration.
- As a user, I can start, pause, resume, end, or take a break from a session.
- As a user, I can see whether monitoring is active and which platform signal is available.
- As a user, I can receive an accountability prompt when sufficiently strong evidence indicates drifting activity.

### Accountability conversation

- As a user, I can answer in speech or type an explanation.
- As a user, I can hear a response in my selected cloned/default voice.
- As a user, I can receive one follow-up question when my answer is borderline.
- As a user, I can receive grace time when the explanation is accepted.
- As a user, I can stop an interaction without being trapped in it.

### Recap

- As a user, I can see focus duration, interruptions, decisions, grace periods, and a summary of the session.
- As a user, I can clear local session history and delete my voice clone.

## 6. Functional requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-001 | User can create a session with a task description and duration. | Must |
| FR-002 | User can select a supported voice source: cloned voice or default voice. | Must |
| FR-003 | Voice cloning requires explicit, informed consent. | Must |
| FR-004 | User can select `en-IN`, `hi-IN`, or `hinglish` for the initial parity release. | Must |
| FR-005 | Client requests required monitoring permission only when the user enables monitoring. | Must |
| FR-006 | Platform collector emits normalized activity observations. | Must |
| FR-007 | Shared session engine applies debounce, classification, dwell, cooldown, and call-limit rules. | Must |
| FR-008 | Classification supports `on_task`, `unsure`, and `drifting` outcomes. | Must |
| FR-009 | The system can open a call interaction and play a generated opening line. | Must |
| FR-010 | User can submit speech or typed excuse. | Must |
| FR-011 | The backend transcribes speech and evaluates the excuse. | Must |
| FR-012 | The system supports one follow-up turn for a `probe` verdict. | Must |
| FR-013 | An accepted explanation creates a configurable grace period. | Must |
| FR-014 | Repeated excuses can be flagged using session history. | Should |
| FR-015 | Rejected explanations cause a platform-appropriate, visible intervention. | Must |
| FR-016 | User can always pause or stop the session. | Must |
| FR-017 | A recap is generated at session end. | Must |
| FR-018 | API failures and uncertain classifications fail open: they do not forcibly close or block activity. | Must |
| FR-019 | User can inspect and delete local preferences/session data. | Should |
| FR-020 | Existing browser protection exclusions are preserved in the Windows collector. | Must |

## 7. Non-functional requirements

### Reliability

- A missed activity event must not corrupt the session state machine.
- Timers must use monotonic elapsed time where available and persist enough timestamps to recover after process suspension.
- On app restart, the product must either safely restore a session or clearly mark it as interrupted. It must not silently resume enforcement without user awareness.
- Duplicate activity events must be idempotently ignored or coalesced.

### Performance

- Activity collection must be lightweight and rate-limited.
- Classification requests must be debounced and cached where context is equivalent.
- The UI must remain responsive while audio or network operations are in progress.
- Audio capture must have a clear maximum duration and explicit recording state.

### Accessibility and usability

- Every spoken action must also have an accessible visual representation.
- Typed excuse input must remain available when microphone permission is unavailable.
- Controls must support keyboard navigation on Windows and screen-reader semantics on Android.
- The application must not rely on audio alone to communicate a countdown or verdict.

### Compatibility

- The initial target is Android API 36 development, with an agreed minimum Android version to be set before release.
- Windows desktop support must be built and tested using the Flutter Windows desktop toolchain.
- Flutter stable and its bundled Dart SDK should be used; pin exact versions only after CI builds are repeatable.

## 8. Platform capability expectations

| Capability | Windows | Android |
|---|---|---|
| Foreground application | Available through Windows/browser integration | Available through UsageStatsManager events/statistics with user-granted access |
| Browser hostname/title | Chrome extension can provide it where permissions allow | Not provided by UsageStatsManager alone |
| Classify current activity | Yes | Yes, but with application-level context |
| Close a browser tab after countdown | Possible in the controlled Chrome extension | Not available for arbitrary third-party app screens |
| Accountability prompt | Desktop call/dialog/audio | Notification and/or in-app call UI with a user-visible service where required |
| Shared session rules | Same Dart implementation | Same Dart implementation |

## 9. Success measures

The project should measure:

- Successful session start and completion rate.
- Activity event delivery latency and dropped/duplicate event rate.
- Classification latency and `unsure` rate.
- False-positive `drifting` rate on relevant activities.
- False-negative rate on intentionally distracting activities.
- Percentage of accountability interactions completed.
- Speech transcription success and fallback-to-typed rate.
- Crash-free sessions and service interruption rate.
- Battery impact during a representative session.
- Percentage of users who understand and can revoke monitoring permissions.

The existing evaluation datasets should be extended rather than discarded. App-level activity cases must be labelled separately from browser-tab cases because their evidence granularity differs.
