# 03 — Cross-Platform Activity Monitoring

## 1. Objective

Provide one shared Dart interface for observing the user's current activity while allowing each platform to use the most appropriate native collection mechanism.

The objective is **one shared monitoring contract and one shared decision pipeline**, not identical low-level code. Android and Windows expose different information. The system must preserve those differences honestly.

## 2. Common interface

Suggested Dart contract:

```dart
abstract interface class ActivityMonitor {
  Future<PermissionStatus> getPermissionStatus();
  Future<PermissionStatus> requestPermission();
  Stream<ActivityObservation> get observations;
  Future<void> startMonitoring(MonitoringOptions options);
  Future<void> stopMonitoring();
  Future<bool> get isMonitoring;
}
```

`PermissionStatus` should be an application-level enum, for example:

- `granted`
- `denied`
- `permanentlyDeniedOrRestricted`
- `notRequired`
- `unknown`

The exact mapping differs by platform. Do not expose Android-specific permission constants to shared UI code.

## 3. Normalized activity model

Suggested Dart model:

```dart
class ActivityObservation {
  final String eventId;
  final DateTime observedAt;
  final ActivityPlatform platform;
  final ActivityKind kind;
  final String identifier;
  final String displayName;
  final String? title;
  final String? channel;
  final ActivitySource source;
  final ActivityGranularity granularity;
  final double? confidence;
  final bool? isProtected;
}
```

Suggested enums:

```dart
enum ActivityPlatform { android, windows }
enum ActivityKind { application, website }
enum ActivitySource { usageStats, chromeExtension }
enum ActivityGranularity { application, website, tab }
```

Model rules:

- `identifier` is a package name for Android app observations and a hostname for website observations.
- `title` is optional. Android UsageStatsManager does not supply a browser page title.
- `observedAt` is the source event time when available, not the time the network request finishes.
- `eventId` supports deduplication.
- `confidence` is a collector confidence measure only; it is not the AI classification score.
- Missing fields remain null. Do not create synthetic URLs or titles.
- Never place raw page body, user input, messages, or keystrokes in this model.

## 4. Android collector

### 4.1 API

Use Android's `UsageStatsManager` and usage-event APIs. Relevant event types include foreground/activity transitions such as `ACTIVITY_RESUMED` and `ACTIVITY_PAUSED` on modern Android versions. The implementation should support the minimum OS version selected for the product and map older event names if older versions are supported.

The API provides usage-event data and usage statistics. It is not a general-purpose live process enumeration API and should not be described as detecting every process running on the device.

### 4.2 Permission

The app requires the user to grant Usage Access through Android Settings. The app should:

1. Explain the feature before opening Settings.
2. Deep-link to the Usage Access settings screen using the supported Android intent.
3. Re-check permission status when the user returns to Echo.
4. Show a clear disabled state if permission is absent or revoked.
5. Never imply that permission was granted merely because the settings page opened.

The permission is special app access, not an ordinary runtime permission dialog. The manifest and settings flow must be tested on real devices.

### 4.3 Event polling and lifecycle

`UsageStatsManager.queryEvents()` returns events over a time range. It is queried; it does not provide a direct Dart stream callback by itself.

A Kotlin collector can poll a short recent time window while a focus session is active, process unseen events, and emit normalized observations. Design considerations:

- Keep a last-processed timestamp and event identity/deduplication strategy.
- Query a slightly overlapping time window to avoid missing boundary events, then deduplicate.
- Use bounded polling frequency and measure battery use. Start with a configurable interval (for example, a few seconds) and tune after real-device tests; do not treat an example interval as a platform guarantee.
- Stop querying immediately when the session is paused or ended.
- Do not poll continuously when no Echo session is active.
- Handle screen lock, screen off, user profile changes, permission revocation, process death, and device reboot.
- If monitoring cannot continue, notify Dart and show an interrupted/limited state. Do not silently claim monitoring remains active.

### 4.4 Background execution

Android restricts background execution. If monitoring must continue while Echo is not visible, the implementation must be designed around current background-execution and foreground-service rules for the selected target SDK. A visible, user-initiated focus session and an ongoing notification may be required for the chosen execution model.

Do not choose a foreground-service type simply to bypass operating-system restrictions. Verify the applicable service type, permission declarations, start restrictions, and Google Play policy before release. A foreground service improves execution visibility and lifecycle handling; it does not guarantee uninterrupted execution on every device.

### 4.5 What Android can and cannot tell us

Can generally identify, subject to permission and OS/device behaviour:

- Which app package generated a foreground activity event.
- When supported activity transitions occurred.
- Recent usage summaries.

Cannot be assumed from UsageStatsManager alone:

- The exact URL or browser tab.
- The title of a page inside Chrome.
- Which video or post is visible inside a social app.
- Contents of messages, forms, or application screens.
- All background processes or hidden services.
- Guaranteed instant delivery of every transition.

Therefore, Android classification should use application-level context and task description. Where the signal is insufficient, return `unsure` and avoid an intrusive intervention.

## 5. Windows collector

The existing Chrome extension should remain the source of detailed browser observations. Its README documents content context such as hostname, title, and optional YouTube channel. It also documents exclusions for incognito/internal pages and protected development, email, and banking sites.

Recommended changes:

1. Keep Chrome-specific APIs in the extension.
2. Convert extension events to the common activity contract.
3. Deliver events to the Flutter Windows client through a narrow bridge.
4. Keep the bridge local and authenticated.
5. Move session decision-making into Dart only after the bridge can reliably deliver events.

### Bridge implementation options

| Option | Advantages | Costs/risks |
|---|---|---|
| Chrome Native Messaging | Purpose-built extension-to-native-host communication | Requires native host manifest/installation and packaging work |
| Localhost WebSocket/HTTP | Straightforward prototype and easy to inspect | Requires origin/authentication/port/firewall hardening and lifecycle handling |
| Backend-mediated event channel | Reuses the API server and can later support remote clients | Adds backend session/event routing and may be unnecessarily complex for a local app |

For a prototype, a restricted localhost bridge can be reasonable if it is authenticated and loopback-only. For a distributable desktop product, assess Native Messaging or a carefully packaged local service. Record the decision before implementation.

### Chrome event rules

- Do not inspect incognito tabs.
- Do not inspect browser-internal pages.
- Preserve protected host exclusions from the existing extension.
- Debounce rapid navigation and duplicate events.
- Avoid sending full URLs when hostname and title are enough.
- Do not send page body text, form values, or keystrokes.
- Mark browser observations as `website`/`tab` granularity.

## 6. Shared Dart monitoring pipeline

The shared layer should:

1. Subscribe to the platform adapter.
2. Validate and deduplicate incoming observations.
3. Apply protection/exclusion rules.
4. Apply debounce and cache policy.
5. Send an eligible observation plus the current task to the backend classifier.
6. Feed the returned classification into the shared session state machine.

The platform adapter should not decide whether an activity is distracting, grant grace, judge an excuse, or close anything.

## 7. Classification input should carry evidence granularity

Recommended conceptual request:

```json
{
  "task": "Learn React Native navigation",
  "activity": {
    "platform": "android",
    "kind": "application",
    "identifier": "com.google.android.youtube",
    "displayName": "YouTube",
    "title": null,
    "granularity": "application",
    "source": "usage_stats"
  }
}
```

The classifier must understand that Android has identified YouTube, not the exact video. It should not infer that the user is watching entertainment or a tutorial without supporting context. A safe default for broad or ambiguous app categories is `unsure`.

## 8. Error handling

Expected adapter states include:

- Permission not granted.
- Permission revoked mid-session.
- No recent events.
- Duplicate/out-of-order events.
- Query or bridge unavailable.
- Extension disconnected.
- Flutter process restarted.
- Unsupported or protected activity.

On any collector error, the session engine must stop making fresh drift decisions until monitoring is healthy. It must not close an app or tab based on stale data.

## 9. Adapter acceptance criteria

- Android permission state is correctly detected before monitoring starts.
- Android emits normalized foreground app observations without exposing platform types to shared code.
- Android stops polling after pause/end.
- Android detects and reports permission revocation or collector interruption.
- Windows extension emits normalized tab/website observations.
- Windows protected-site and incognito exclusions remain in place.
- Both collectors pass the same shared contract tests using representative fixtures.
- Duplicate and stale events do not trigger repeated classifier requests.
- Shared code handles `application` and `website` observations without platform-specific branches leaking throughout the session engine.
