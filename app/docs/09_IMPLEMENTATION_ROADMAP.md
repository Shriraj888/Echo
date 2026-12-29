# 09 — Implementation Roadmap

## 1. Delivery approach

Build the application in vertical slices. Do not begin by recreating every existing feature in Flutter at once. First prove the cross-platform foundation and the Android activity adapter, then connect the backend, then migrate the full session experience.

The current Chrome extension and Express backend should remain usable while the Flutter app is developed.

## Phase 0 — Baseline and environment

**Goal:** Make the existing and new projects reproducible.

Tasks:

- Keep a known-good commit of the current Echo repository.
- Inspect the actual server route and schema files before writing a Dart API client.
- Decide whether Flutter lives under `app/` in the current repository or in a separate repository during development.
- Verify Flutter stable, bundled Dart, Android SDK, JDK/Gradle compatibility, and Windows build tools.
- Create a blank Flutter app targeting Android and Windows.
- Run it on Windows and the Android emulator.

Exit criteria:

- `flutter analyze` passes.
- App launches on Windows.
- App launches on Android emulator.
- A repeatable build command is documented.

## Phase 1 — Shared Flutter foundation

**Goal:** Establish app structure before platform monitoring.

Tasks:

- Create theme, navigation, responsive layout, and screen scaffolding.
- Add typed domain models: `Session`, `ActivityObservation`, `ClassificationResult`, `ExcuseVerdict`, and `VoiceProfile`.
- Add `ActivityMonitor` interface and a fake/mock implementation for development.
- Add state management and navigation approach; choose one and use it consistently.
- Add local settings storage and an injectable clock/timer abstraction.

Exit criteria:

- Same basic UI launches on Windows and Android.
- Unit tests can drive the session state machine with fake activity observations.
- UI contains no platform API calls.

## Phase 2 — Android activity-monitoring proof of concept

**Goal:** Prove the mobile-specific signal can be collected and normalised.

Tasks:

- Add Android Usage Access explanation and settings flow.
- Implement Kotlin usage-event query and deduplication.
- Expose permission checks and events through platform channels or a maintained plugin.
- Start monitoring only for an explicitly started focus session.
- Stop collection on pause/end.
- Surface revocation, interruption, and unavailable states.
- Add physical-device battery and event-latency tests.

Exit criteria:

- Android emits valid `ActivityObservation` events.
- Dart consumes them through the shared interface.
- The UI clearly labels app-level evidence.
- No exact URL/page-content claims are made.
- Monitoring stops when session ends.

## Phase 3 — Backend integration

**Goal:** Connect Flutter to the existing Echo server.

Tasks:

- Verify existing API schemas in source.
- Create typed Dart API client and configuration strategy.
- Add backend health and voice-default retrieval.
- Add voice preview and voice clone lifecycle.
- Add classification payload support for application and website activity.
- Add opening and judgement flows.
- Preserve legacy extension payloads during migration.
- Add robust timeouts, retries, and rate-limit handling.

Exit criteria:

- No Sarvam key in client builds.
- Typed voice/classification/opening/judge flows work from Flutter.
- Legacy extension remains functional.
- Provider failures fail open.

## Phase 4 — Shared session and accountability engine

**Goal:** Port the current Echo product behaviour into Dart.

Tasks:

- Implement the full session state machine.
- Add debounce/cache/dwell policy.
- Add ring/listening/judging/probe/accept/reject states.
- Add grace, cooldown, max calls, break, session timer, and recap.
- Add audio capture/playback abstractions and typed fallback.
- Add recovery and idempotency behaviour.

Exit criteria:

- Shared Dart tests cover all state transitions.
- Android end-to-end session reaches recap.
- No platform-specific decision logic is duplicated in Kotlin.

## Phase 5 — Windows Flutter client and Chrome bridge

**Goal:** Use the same Flutter product engine on Windows while preserving browser-level context.

Tasks:

- Design and select Chrome-to-Flutter bridge.
- Modify extension to emit normalized events.
- Preserve current host/title/channel context and exclusions.
- Add connection health and reconnect handling.
- Migrate session state ownership from extension to Flutter in controlled steps.
- Ensure only one component owns dwell timers and verdict decisions.

Exit criteria:

- Windows Flutter app receives tab events.
- Existing Chrome context quality is retained.
- No duplicate accountability calls occur.
- Windows can complete the full session and recap.

## Phase 6 — Evaluation, privacy, and hardening

**Goal:** Verify correctness and safe operation.

Tasks:

- Expand app-level evaluation datasets.
- Measure false positives by evidence granularity.
- Test low connectivity, provider rate limits, process death, and permission revocation.
- Review Android background execution and distribution policies.
- Review desktop bridge authentication and local attack surface.
- Audit logs and build artifacts for secrets and sensitive data.
- Measure battery, CPU, memory, and network use.

Exit criteria:

- Release gates in `08_TESTING_ACCEPTANCE.md` pass.
- Privacy checklist in `07_PRIVACY_SECURITY.md` passes.
- Known limitations are documented.

## 2. Recommended build order for an individual developer

1. Create the blank Flutter application and confirm both platform builds.
2. Implement the common `ActivityObservation` and `ActivityMonitor` interface.
3. Use fake observations to build the session UI and state machine.
4. Implement Android Usage Access/Kotlin adapter.
5. Connect the existing Express backend.
6. Complete the Android end-to-end path.
7. Build the Windows extension bridge and migrate the browser path.
8. Expand evaluation and harden both platforms.

This sequence avoids debugging UI, Android permissions, backend changes, and Chrome IPC simultaneously.

## 3. Features to postpone

Do not add these until the core flow is stable:

- Cloud account and multi-device sync.
- Complex analytics dashboard.
- Full website tracking on Android through accessibility-based screen reading.
- Arbitrary app closure or device locking.
- AI agent autonomy beyond the established classification/accountability flow.
- Many additional languages before current language modes are reliable.
- A new backend/database unless a concrete requirement appears.

## 4. Definition of first useful release

The first useful cross-platform release is complete when:

- Android can run a user-started session using app-level foreground observations.
- Windows can run a user-started session using Chrome tab observations.
- Both use the same Dart session engine and backend contracts.
- Both support voice or typed excuse, verdict handling, pause/end, and recap.
- Android uses a non-destructive intervention.
- Windows preserves the existing visible tab-close countdown rules.
- Privacy controls, permission explanations, and fail-open behaviour work.
