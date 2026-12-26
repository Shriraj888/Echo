# 08 — Testing Plan and Acceptance Criteria

## 1. Testing strategy

Echo must be tested at four levels:

1. **Dart unit tests:** shared models, session state machine, thresholds, timers, grace, cooldown, and recap logic.
2. **Adapter tests:** Android and Windows collectors translate platform events into the common contract.
3. **Backend integration tests:** API request/response schemas, Sarvam failure handling, audio processing, and classification.
4. **End-to-end platform tests:** complete session flow on Android emulator/physical devices and Windows with Chrome extension.

The current repository's tab and excuse evaluation datasets should remain part of the test suite. New application-level activity fixtures must be added separately.

## 2. Unit tests

### Activity model and mapper

- Valid Android package event maps to `kind=application` and `granularity=application`.
- Valid Chrome tab event maps to website/tab granularity.
- Missing title remains null.
- Invalid timestamps and identifiers are rejected or quarantined.
- Duplicate event IDs are ignored.
- Out-of-order events do not overwrite newer current-activity state.

### Session engine

- Start requires valid task and readiness checks.
- Pause stops dwell timers and classifier requests.
- Resume restarts observation without duplicating previous interactions.
- End session cancels active calls and timers.
- Session duration expiry completes the session.
- Call limit and cooldown are respected.
- Grace expires at the correct time.
- One break per session is enforced.
- `unsure` does not trigger destructive intervention.
- `on_task` cancels the drift dwell.
- Changing activity resets the relevant dwell timer.
- Stale events never trigger a call.
- Duplicate backend responses do not create duplicate interventions.

Use injected clock/timer abstractions so tests do not need to wait real minutes.

### Verdict handling

- `accept` creates grace.
- `probe` creates exactly one follow-up opportunity.
- Second response is evaluated with the first response and probe question in context.
- `reject` starts a visible countdown only after policy checks.
- Unknown verdict is treated conservatively and does not perform destructive action.
- Network failure does not become `reject` by default.

## 3. Android adapter tests

- Usage Access missing: monitoring cannot start and UI explains why.
- Usage Access granted: collector can query and emit representative usage events.
- Permission revoked during session: collector reports interruption.
- User switches applications: foreground event is detected and mapped.
- Screen off/lock: session state follows the documented policy.
- App moves to background: service/lifecycle handling follows the selected Android design.
- Process killed/restarted: no silent unannounced monitoring restart.
- Duplicate/overlapping query windows do not emit duplicate effective observations.
- Polling stops after pause/end.
- Battery use is measured on a representative real device.
- Unsupported OS/device behaviour is shown as limited rather than falsely active.

Emulator tests are useful for development, but at least one physical-device test is required before calling Android monitoring reliable.

## 4. Windows collector tests

- Chrome tab activation emits an observation.
- Navigation/title update emits a debounced observation.
- YouTube SPA/Shorts context continues to work as in the existing extension.
- Incognito/internal pages are ignored.
- Protected development, mail, and banking hosts are ignored.
- Extension disconnect is detected by Flutter.
- Flutter restart and extension service-worker restart recover cleanly.
- Bridge rejects unauthenticated or malformed messages.
- The session engine, not the extension, owns verdict decisions after migration.

## 5. Backend contract tests

- Health route returns a stable readiness result without exposing secrets.
- Default voice list has a stable schema.
- Voice clone creation rejects missing consent.
- Voice clone deletion returns a clear success/not-found result.
- Classification accepts legacy tab input and the selected new activity contract during migration.
- Application-level context is treated more conservatively than detailed tab context.
- Opening generation returns text and valid audio information.
- Judge accepts speech or typed input according to schema.
- Probe round includes first answer and probe question.
- Rate limits and provider timeouts are handled safely.
- Audio upload size and format validation are enforced.
- Logs do not contain API keys or raw audio.

## 6. Existing evaluation suite and expansion

The current README documents:

- `eval/tabs.json`: 42 labelled tab cases.
- `eval/excuses.json`: 34 labelled excuse cases.

Keep these datasets stable as regression baselines. Add new datasets such as:

- `eval/apps.json`: Android foreground-application cases.
- `eval/activity-mapping.json`: normalisation and source-quality fixtures.
- `eval/cross-platform-sessions.json`: shared session behaviour using equivalent and non-equivalent activity evidence.

Example app-level cases:

| Task | App observation | Expected starting label | Reason |
|---|---|---|---|
| Learn React Native | IDE | on_task | Strongly consistent with task, depending on app identity |
| Study a lecture | Video platform | unsure | App name alone does not identify content |
| Write an essay | Game | drifting | Likely unrelated, but allow context/exception |
| Prepare a presentation | Messaging app | unsure | Could be coordinating with a teammate |
| Attend an online class | Meeting app | on_task | Likely task-relevant |
| Read documentation | Browser app | unsure | App-level evidence lacks URL/page detail |

Do not mix app and tab metrics into one accuracy number without reporting evidence granularity.

## 7. End-to-end acceptance scenarios

### Scenario A — Android happy path

1. Install Echo on a supported Android device.
2. Complete onboarding and choose a voice.
3. Grant Usage Access and microphone permission when requested.
4. Start a task session.
5. Switch between multiple applications.
6. Confirm observations reach the shared Dart engine.
7. Confirm relevant/uncertain/drifting classifications are handled appropriately.
8. Complete a voice or typed accountability interaction.
9. See the verdict and platform-appropriate prompt.
10. End session and view recap.

**Pass condition:** No false claim of website-level monitoring; no arbitrary app closure; pause/end works at every stage.

### Scenario B — Windows browser happy path

1. Install/run Flutter desktop client.
2. Connect the existing Chrome extension.
3. Start a session and open relevant and irrelevant tabs.
4. Confirm host/title events reach the shared session engine.
5. Receive accountability interaction after dwell/cooldown conditions.
6. Provide excuse and receive verdict.
7. If rejected, see countdown and expected tab intervention.
8. View recap.

**Pass condition:** Existing extension safety exclusions remain intact and duplicate state machines do not produce duplicate calls.

### Scenario C — Backend unavailable

1. Start session.
2. Disconnect backend or simulate a provider timeout.
3. Continue switching applications/tabs.
4. Confirm Echo reports limited functionality and does not close anything.

**Pass condition:** Fail-open behaviour.

### Scenario D — Permission revoked

1. Start an Android session with Usage Access.
2. Revoke access in Android Settings.
3. Return to Echo.

**Pass condition:** Echo detects the loss, marks monitoring interrupted, and requires user action before resuming.

### Scenario E — User emergency stop

1. Trigger an accountability call.
2. Press emergency stop/end session.

**Pass condition:** Audio, active timers, and monitoring stop promptly; no tab closure or other punitive action is performed afterward.

## 8. Release gates

A release candidate should not be declared ready until:

- All critical unit and backend contract tests pass.
- Android activity monitoring has been tested on a physical device.
- Windows extension bridge has been tested after app and extension restarts.
- Battery use and event latency have been measured.
- App-level false-positive rate is reported independently.
- No secrets are present in release artifacts.
- Permission and privacy explanations are present and accurate.
- Emergency stop and fail-open scenarios pass.
- Installation and troubleshooting instructions are written.
