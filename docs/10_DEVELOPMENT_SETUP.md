# 10 — Development Setup and Project Layout

## 1. Target development environment

The following reflects the environment output shared during setup on 26 December 2026. It is a snapshot, not a permanent requirement for all contributors.

| Component | Reported local configuration |
|---|---|
| OS | Windows 11, 26H2 |
| Flutter | 3.50.4, stable channel |
| Dart | 3.14.4 (bundled with Flutter) |
| Flutter SDK path | `C:\Users\Shantanu\Flutter\flutter` |
| Android SDK path | `C:\Users\Shantanu\AppData\Local\Android\sdk` |
| Android platform | API 36 |
| Android Build Tools | 35.0.1 |
| Java | Android Studio bundled OpenJDK 25 |
| Windows toolchain | Visual Studio Build Tools 2026 |
| Android emulator | Android 16 / API 36 x86_64, device ID `emulator-5554` when running |

The shared `flutter doctor -v` output reported no issues and all Android licenses accepted. An Android build was then attempted and Gradle reported that NDK `28.2.13676358` was required but unavailable at the configured SDK path. Install that exact side-by-side NDK version through Android Studio SDK Manager if the current project still requests it. Do not arbitrarily pin or upgrade Gradle/Kotlin/AGP to work around a missing NDK.

## 2. Tools

Required for the first Android + Windows app:

- Flutter stable SDK (Dart is bundled; do not install a separate unrelated Dart SDK).
- VS Code with Flutter and Dart extensions, or another Flutter-capable IDE.
- Android SDK Platform and Build Tools for the project's compile SDK.
- Android SDK Platform-Tools (`adb`).
- Android SDK Command-line Tools.
- NDK side-by-side and CMake if required by the generated Android project/plugins.
- A compatible JDK/Gradle/Android Gradle Plugin combination.
- Visual Studio C++ desktop build workload for Flutter Windows builds.
- Node.js/npm for the existing Express backend and Chrome extension.
- Chrome for the Windows browser collector.

Android Studio is useful for SDK management, emulator management, Gradle inspection, and Logcat. It is not necessary to edit every Dart or Kotlin file; VS Code can remain the primary editor.

## 3. Create a Flutter app

From the parent directory where the project should live:

```powershell
flutter create --platforms=android,windows echo_app
cd echo_app
code .
```

Run on Windows:

```powershell
flutter run -d windows
```

List devices:

```powershell
flutter devices
```

Run on the Android emulator when it is running:

```powershell
flutter run -d emulator-5554
```

The device name is not the literal string `android`; use the ID shown by `flutter devices`.

## 4. Verify toolchain

```powershell
flutter --version
dart --version
flutter doctor -v
flutter doctor --android-licenses
```

If the new Android CLI prints a deprecation warning for the old `sdkmanager`/`--licenses` command but Flutter reports all Android licenses accepted, treat the Flutter doctor result as the relevant toolchain check. Do not follow unrelated CLI tips unless a specific Flutter/Android task requires them.

## 5. Suggested project structure

```text
echo_app/
├── android/
│   └── app/src/main/kotlin/       # Kotlin adapter and Android manifest/config
├── windows/                       # Flutter Windows runner
├── lib/
│   ├── main.dart
│   ├── app/                       # App bootstrap, routes, theme
│   ├── core/                      # Common utilities, errors, clock
│   ├── domain/
│   │   ├── models/                # ActivityObservation, Session, Verdict
│   │   ├── interfaces/            # ActivityMonitor, repositories
│   │   └── services/              # Session policy and coordinators
│   ├── data/
│   │   ├── api/                   # Express API client and DTOs
│   │   └── storage/               # Local settings/session persistence
│   ├── platform/
│   │   ├── android/               # Dart-facing Android adapter
│   │   └── windows/               # Chrome extension bridge adapter
│   └── presentation/
│       ├── screens/
│       ├── widgets/
│       └── state/
├── test/
│   ├── unit/
│   ├── contract/
│   └── widget/
├── integration_test/
├── pubspec.yaml
└── analysis_options.yaml
```

Do not create all these directories empty at the start. Add them when the corresponding feature is being implemented.

## 6. Android/Kotlin integration

The Kotlin implementation should remain small and focused on Android APIs:

- Check Usage Access status.
- Open the appropriate Android Settings screen.
- Start/stop the collector for an active session.
- Query usage events and deduplicate them.
- Emit normalized event payloads to Dart.
- Report collector status/errors.

The Dart adapter converts platform-channel payloads into the shared `ActivityObservation` class. The state machine, classification calls, grace rules, and intervention decisions remain in Dart.

Use `MethodChannel` for request/command operations and `EventChannel` for event streams, unless a maintained Flutter plugin already provides the necessary capability and fits the product requirements.

## 7. Backend and extension development

The public repository README documents:

- Node.js 20+ and npm.
- `server/` as the Express/TypeScript backend.
- `extension/` as the Chrome MV3 React/TypeScript/Vite extension.
- A local backend default of `127.0.0.1:8787`.
- `SARVAM_API_KEY` in `server/.env`.

Use the repository's current package scripts rather than assuming scripts remain unchanged. The README's documented quick-start pattern is:

```powershell
cd server
npm install
npm run dev
```

And for the extension:

```powershell
cd extension
npm install
npm run build
```

Load `extension/dist` as an unpacked extension in Chrome developer mode, following the repository's current instructions.

Never put `SARVAM_API_KEY` in Flutter `.env` assets, Dart constants, Android resources, Windows resources, or extension source.

## 8. Android emulator networking

When the backend runs on the Windows host and Flutter runs inside the Android emulator, `127.0.0.1` inside the emulator refers to the emulator itself. Configure the development API base URL to reach the host machine using the Android emulator's host-loopback alias, or use a suitable LAN/tunnel setup for a physical phone.

Keep development and release network configuration separate. Production traffic should use HTTPS. Avoid broad cleartext traffic allowances in release builds.

## 9. Build and quality commands

From the Flutter app directory:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d windows
flutter run -d emulator-5554
```

Release build commands:

```powershell
flutter build apk
flutter build windows
```

Build availability depends on all platform prerequisites being installed and compatible.

## 10. Setup troubleshooting

### `No supported devices found with name or id matching 'android'`

Run `flutter devices` and use the actual device ID, for example `emulator-5554`.

### Required NDK version missing

Open Android Studio → SDK Manager → SDK Tools → Show Package Details → NDK (Side by side), then install the exact version named by Gradle. In the earlier setup log, that version was `28.2.13676358`.

### Android emulator cannot reach backend

Do not use the development computer's `127.0.0.1` as the Android emulator API host. Use the emulator host alias or a reachable development endpoint.

### Windows build toolchain missing

Install the Visual Studio C++ desktop workload and required Windows SDK components. Visual Studio Code alone is not the native Windows compiler toolchain.

### Kotlin/Gradle mismatch

Do not independently update Kotlin, Gradle, Android Gradle Plugin, Java, and NDK together. Inspect the generated project's declared versions and the exact Gradle error, then make the smallest compatible change.
