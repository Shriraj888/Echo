# 02 — Target System Architecture

## 1. Architecture principles

1. **One shared product engine:** Session rules and decision orchestration belong in Dart, not duplicated in Kotlin and TypeScript.
2. **Platform adapters at the boundary:** Android and Windows provide different observations through the same Dart interface.
3. **Backend owns secrets and AI provider integration:** The Sarvam API key stays on the Express server.
4. **One session authority:** During a session, one coordinator owns state transitions. Do not run competing state machines in Flutter and the Chrome extension.
5. **Evidence-aware decisions:** An Android package name is less informative than a browser tab title. The system must carry source and granularity so classification does not pretend these are equivalent.
6. **Fail open:** If monitoring, classification, or AI services fail, Echo must not forcibly close or control unrelated applications.
7. **Explicit user control:** Session start, pause, stop, voice consent, and monitoring permission must be transparent.

## 2. High-level component view

```mermaid
flowchart TB
    subgraph Clients[Flutter application - shared Dart code]
        UI[Flutter UI]
        Session[EchoSessionController]
        Rules[Shared session and intervention rules]
        API[EchoApiClient]
        UI --> Session
        Session --> Rules
        Session --> API
    end

    subgraph Platform[Platform activity adapters]
        Android[AndroidActivityMonitor - Kotlin bridge]
        Windows[WindowsExtensionMonitor - extension bridge]
        Android -->|ActivityObservation| Session
        Windows -->|ActivityObservation| Session
    end

    Extension[Chrome MV3 extension - tab collector] --> Windows
    API --> Backend[Existing Express / TypeScript backend]
    Backend --> Prism[Sarvam Prism]
    Backend --> STT[Saaras v4]
    Backend --> TTS[Bulbul v3]
    Backend --> Voice[Voice cloning]
    Backend --> Chat[Sarvam 105B Conversations]
```

The diagram describes the target architecture. The Windows extension bridge is a new integration point to be designed and implemented; it is not claimed to exist in the current repository.

## 3. Proposed Flutter layers

### Presentation layer

Responsibilities:

- Onboarding and permission explanation.
- Dashboard and session configuration.
- Focus session status.
- Accountability call UI.
- Microphone capture controls and typed fallback.
- Session recap and settings.

The presentation layer must not query `UsageStatsManager`, call Chrome APIs, or contain Sarvam-specific model logic.

### Application/domain layer

Suggested services:

- `EchoSessionController`: owns the live session lifecycle.
- `SessionPolicy`: evaluates timers, call limits, breaks, grace, and intervention rules.
- `ActivityClassifier`: calls the backend with normalized activity context.
- `AccountabilityCoordinator`: orchestrates opening line, listening, judging, probe, and verdict.
- `VoiceCoordinator`: manages selected voice configuration and audio playback state.
- `SessionRecapBuilder`: creates recap metrics from local session events.

### Platform abstraction layer

- `ActivityMonitor`: common contract for activity collection.
- `AndroidActivityMonitor`: Dart facade over Kotlin implementation.
- `WindowsExtensionMonitor`: Dart facade over the browser-extension bridge.
- `MicrophoneRecorder`: common recording contract with platform-specific recording implementation as needed.
- `NotificationGateway`: common notification interface with Android/Windows implementations.

### Data/infrastructure layer

- `EchoApiClient`: typed REST client for the Express backend.
- `LocalSessionStore`: persists the minimum state needed to recover an interrupted session.
- `SettingsStore`: stores preferences and permission status hints.
- `Clock` and `TimerScheduler`: abstractions to make time-dependent logic testable.
- `ActivityEventMapper`: validates and normalizes platform payloads.

## 4. Activity event contract

The collectors should emit the same logical shape. A recommended first version is:

```json
{
  "eventId": "unique-event-id",
  "observedAt": "2026-12-26T10:00:00.000Z",
  "platform": "android",
  "kind": "application",
  "identifier": "com.example.videoapp",
  "displayName": "Video App",
  "title": null,
  "channel": null,
  "source": "usage_stats",
  "granularity": "application",
  "confidence": 1.0
}
```

For Windows Chrome, `kind` can be `website`, `identifier` can be a hostname, and `title` can contain the tab title. `granularity` should be `tab` or `website` where appropriate. Fields not available on a platform must be `null`, not fabricated.

The contract should also include optional metadata such as `isForeground`, `isProtected`, `isIncognito`, and `collectorVersion` where relevant. Only add a field when there is a clear use and privacy justification.

## 5. Windows integration strategy

The current Windows browser collector is the Chrome MV3 extension. Keep it as a separate JavaScript/TypeScript component because Chrome extension APIs are not available from Flutter.

Recommended evolution:

1. Retain the existing manifest, tab/content-script context extraction, and protected-site exclusions.
2. Reduce the extension's responsibility over time to collecting browser context and delivering events.
3. Introduce a narrow, authenticated bridge from extension to the Flutter desktop companion. Evaluate Chrome Native Messaging versus a localhost WebSocket/HTTP bridge. For the first prototype, use the simplest bridge that can be secured, tested, and packaged reliably.
4. Flutter normalizes the event and passes it to the shared session engine.
5. Move session ownership out of the extension only after the bridge is stable. Avoid having both extension and Dart independently run dwell timers or make verdict decisions.

### Bridge requirements

- Bind local services to loopback only, never `0.0.0.0`, for a local-only bridge.
- Authenticate the extension/client using a short-lived session token or another robust local trust mechanism.
- Validate message schema, size, origin, and event timestamp.
- Reject messages when no user-started session is active.
- Prevent arbitrary web pages from using the bridge.
- Handle Flutter app restart and extension service-worker restart.
- Document installation and update behaviour for the extension.

## 6. Android integration strategy

The Android collector is a small Kotlin component. It should use Android usage APIs and report application-level activity observations to Flutter through a maintained plugin or a platform-channel boundary.

Recommended communication:

- `MethodChannel` for one-time operations: permission status, open Usage Access settings, start/stop monitoring, and configuration.
- `EventChannel` for streaming normalized activity events from Kotlin to Dart.

The Dart side should consume only `ActivityObservation`; it should not depend on Android `UsageEvents.Event` types.

The Android adapter is not a general process monitor. It observes foreground usage events that Android makes available to an app with Usage Access. It must not claim to inspect all running processes.

## 7. Backend architecture

Retain the existing Node.js/Express/TypeScript server as the service boundary for:

- Voice profile creation, preview, and deletion.
- Tab/application context classification.
- Dynamic call opening generation.
- Audio transcription.
- Excuse evaluation and repeat detection.
- Verdict response synthesis.

The current README documents routes under `/api/health`, `/api/voice/*`, `/api/classify`, `/api/opening`, and `/api/judge`. Before changing them, inspect the actual route handlers and Zod schemas in the checked-out repository. This specification's proposed normalized activity payload is a target contract, not the current route's verified payload.

## 8. Session-state ownership

For the Flutter app, `EchoSessionController` should be the single state owner during a session. Platform adapters emit observations, not verdicts. The backend returns classifications and excuse decisions, but does not own UI timers or local session navigation.

Persist state needed for recovery:

- Session ID and task.
- Start/end timestamps and status.
- Selected duration and language.
- Current session state and last transition timestamp.
- Last processed activity event ID/time.
- Cooldown/grace expiry timestamps.
- Call count and break usage.
- Minimal interaction history needed for the current session.

Do not persist raw audio. Do not persist full page content or private application data.

## 9. Recommended repository layout

```text
echo/
├── app/                         # Flutter Android + Windows client
│   ├── lib/
│   │   ├── app/
│   │   ├── core/
│   │   ├── domain/
│   │   ├── data/
│   │   ├── platform/
│   │   └── presentation/
│   ├── android/                 # Kotlin bridge and Android configuration
│   ├── windows/                 # Flutter Windows runner
│   └── test/
├── extension/                   # Existing Chrome MV3 extension
├── server/                      # Existing Express + TypeScript backend
├── eval/                        # Existing and expanded evaluation suite
├── web/                         # Existing landing page
└── docs/                        # These product and engineering documents
```

This is a suggested target layout. If the Flutter project is currently in a separate working directory, it can remain separate during initial development and be moved into a monorepo later.

## 10. Architecture decisions (initial)

| Decision | Choice | Reason |
|---|---|---|
| UI framework | Flutter | One UI codebase for Android and Windows |
| Shared language | Dart | One shared domain/session layer |
| Android native code | Kotlin adapter only | Android usage APIs are native platform capabilities |
| Android activity source | UsageStatsManager | Supported user-granted usage events/statistics; not all-process inspection |
| Windows browser source | Existing Chrome extension | It already captures browser-specific context |
| AI service boundary | Existing Express backend | Keeps Sarvam key off clients and reuses working orchestration |
| Activity data shape | Normalized `ActivityObservation` | Shared engine can process different source types |
| State owner | Flutter session controller | Prevents duplicated and conflicting session logic |
| Android intervention | Notification/in-app prompt | Android app cannot close arbitrary third-party app screens |
| Failure policy | Fail open | Avoids harmful or unexpected device control |

## 11. Open decisions before release

- Minimum supported Android OS version.
- Exact bridge technology and packaging for the Windows Chrome extension.
- Whether session recovery after process death is automatic or requires user confirmation.
- Whether local session history is retained by default and for how long.
- Whether any authenticated account/cloud sync is required.
- Android background execution design and the appropriate foreground-service category, if a foreground service is required by the final implementation.
- Final release distribution route and corresponding platform policy obligations.
