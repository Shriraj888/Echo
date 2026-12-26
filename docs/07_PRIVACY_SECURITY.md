# 07 — Privacy, Security, and User Control

## 1. Principles

Echo observes personal activity and may process voice recordings. Privacy is therefore a core product requirement, not a later polish task.

Principles:

- Explicit, informed user consent.
- Least-privilege permissions.
- Data minimisation.
- No stealth monitoring.
- No hidden audio capture.
- No raw keystroke, message, password, or form collection.
- User-accessible pause, stop, and deletion.
- Fail-open behaviour when a service or collector fails.

## 2. Android Usage Access

Usage Access is a special permission that allows an app to query application usage information. It is more sensitive than an ordinary UI preference.

Before sending the user to Settings, Echo must explain:

- That it observes which app is in the foreground during a user-started focus session.
- That the purpose is task-relevance classification and accountability prompts.
- That it does not, through UsageStatsManager alone, read the screen, browser URL, message text, or app contents.
- That access can be revoked in Android Settings.
- How to pause or stop monitoring in Echo.

Request it only after the user chooses to enable activity monitoring. Re-check status at session start and when the app resumes from Settings.

## 3. Microphone and voice cloning

- Microphone permission is requested when the user chooses voice recording or spoken answers.
- Recording must have a visible, accessible indicator.
- Recording must start only after a clear user action.
- The user must explicitly consent to voice cloning before the sample is uploaded.
- Do not treat general microphone permission as voice-cloning consent.
- Provide a default synthetic voice option.
- Provide a delete-clone action and communicate whether the provider deletion succeeded.
- Do not store raw voice samples unless a separately documented feature requires it.

The existing repository README documents in-memory audio handling by the Express backend. Preserve and test this property. Do not write uploaded recordings to disk, analytics, crash reports, or application logs.

## 4. Data minimisation

### Android

Send only the minimum application-level context required for classification, for example:

- Package identifier or app display name.
- Observation timestamp.
- Platform and source type.
- Current task description.
- Optional session-safe metadata.

Do not request Accessibility Service access to read other apps' UI for the first release.

### Windows browser

Preserve existing rules:

- Send hostname and title, plus channel metadata only where already supported/needed.
- Do not send full URLs unless an explicitly justified feature requires them.
- Do not collect page body text, form values, or keystrokes.
- Do not monitor incognito tabs or browser-internal pages.
- Preserve protected-site exclusions for development resources, webmail, and banking.

### Audio and text

- Send only the user-submitted audio or typed excuse required for the current interaction.
- Keep raw audio in memory on the backend where possible.
- Do not retain raw audio after processing.
- Bound and minimise previous-excuse context.
- Do not include sensitive activity history in diagnostic logs.

## 5. API key and transport security

- `SARVAM_API_KEY` remains server-side only.
- Do not embed provider keys in Dart assets, Android resources, Windows binaries, or extension bundles.
- Use HTTPS for deployed backend traffic.
- Restrict CORS/origin policy for browser clients, but do not treat CORS as authentication.
- Validate all request fields and upload types/sizes on the server.
- Apply rate limits and upstream timeouts.
- Avoid logging request bodies containing transcripts or voice data.
- Use a real authentication/session mechanism before exposing user-specific data over the public internet.

## 6. Prompt injection and untrusted content

Browser titles, application names, task descriptions, and user excuses are data. They must never be concatenated into system instructions without clear data boundaries.

- Treat page titles and app names as untrusted input.
- Do not permit untrusted activity strings to alter the classification or judgement system prompt.
- Keep model outputs schema-constrained and validate them before taking action.
- Unknown or malformed verdicts must be handled conservatively.
- The client must not close a tab or initiate an intervention merely because a free-form model string requests it.

## 7. User control and intervention safety

- Always provide pause, end session, and emergency stop controls.
- Never close a browser tab before a visible countdown and the configured policy checks.
- Never attempt to close an arbitrary Android app.
- A rejected explanation on Android displays a user-dismissible call-style overlay modal (requiring `SYSTEM_ALERT_WINDOW` with prior explanation and falling back to a notification if declined) with a 3-consecutive-tap `×` dismissal gate — never forced app termination. Emergency stop always bypasses the gate.
- API/network errors must not trigger a destructive action.
- Stale activity observations must not trigger an intervention.
- Keep call limits and cooldowns to avoid repeated interruptions.

## 8. Data retention and deletion

Initial release recommendation:

- Keep session state locally for active-session recovery only.
- Retain completed recaps locally only if the user chooses to keep history.
- Do not retain raw activity event streams indefinitely.
- Keep no raw voice samples after upload processing.
- Provide “Clear local history” and “Delete voice clone” actions.
- Document the difference between deleting local profile metadata and deleting the provider-side voice clone.

If cloud accounts or synchronisation are introduced later, add a separate data inventory, retention policy, authentication design, and deletion flow.

## 9. Android distribution considerations

Before public distribution, review the current Android/Google Play policies governing Usage Access, foreground services, microphone use, and user data. The permitted implementation may depend on the exact app purpose, target SDK, service type, disclosures, and distribution channel. Do not assume that a permission being technically available means every use case is automatically approved for store distribution.

## 10. Privacy acceptance checklist

- [ ] Monitoring is off until the user starts a session.
- [ ] Usage Access explanation appears before opening Settings.
- [ ] Permission revocation is detected and shown.
- [ ] Microphone capture requires a direct user action.
- [ ] Voice clone consent is separate from microphone permission.
- [ ] Sarvam key is absent from client builds.
- [ ] No raw audio is written to logs or persistent storage.
- [ ] No page body, keystroke, password, message, or form content is collected.
- [ ] Incognito/internal/protected browser pages remain excluded.
- [ ] Emergency stop works while an accountability prompt is active.
- [ ] Backend errors fail open.
- [ ] User can delete local data and request voice clone deletion.
