# Echo App Documentation

> **Purpose:** Product and engineering specification for evolving Echo from its current browser-first Chrome extension into a Flutter application for Android and Windows.
>
> **Document status:** Proposed target design. This documentation is not a claim that the Flutter application or the platform adapters have already been implemented.
>
> **Repository reviewed:** [Shriraj888/Echo](https://github.com/Shriraj888/Echo)  
> **Baseline reviewed:** 26 December 2026, using the public repository README.

## 1. What Echo is

Echo is a personal accountability agent. Instead of permanently blocking a domain, it compares a person's current activity with a task they chose, gives them a chance to explain a distraction, and uses an AI voice interaction to help them return to the task.

The existing repository describes a Chrome Manifest V3 extension, a React + TypeScript extension UI, an Express 5 + TypeScript backend, Sarvam AI integrations, a landing page, and evaluation datasets. The current workflow includes tab-intent classification, dwell detection, a voice call, spoken or typed excuses, one follow-up for borderline explanations, grace periods, repeat-excuse detection, an intervention countdown, and a session recap.

The new app should preserve this product identity while adding:

- An Android application that can observe foreground-application usage with explicit user-granted Usage Access.
- A Windows desktop application built with Flutter.
- A shared Dart application layer for session management, classification orchestration, intervention rules, voice interaction state, and recap generation.
- Platform-specific activity collectors that translate different operating-system signals into one common event model.
- Continued reuse of the existing Express backend and Sarvam integration wherever practical.

## 2. Documentation map

| File | What it defines |
|---|---|
| [01_PRODUCT_REQUIREMENTS.md](01_PRODUCT_REQUIREMENTS.md) | Product vision, scope, users, functional and non-functional requirements. |
| [02_SYSTEM_ARCHITECTURE.md](02_SYSTEM_ARCHITECTURE.md) | Target components, data flow, shared-code boundaries, and architecture decisions. |
| [03_ACTIVITY_MONITORING.md](03_ACTIVITY_MONITORING.md) | Common activity interface and Android/Windows collection adapters. |
| [04_SESSION_ENGINE.md](04_SESSION_ENGINE.md) | Session state machine, timers, verdict handling, and platform-specific interventions. |
| [05_BACKEND_SARVAM_INTEGRATION.md](05_BACKEND_SARVAM_INTEGRATION.md) | Existing API baseline, proposed cross-platform contract, and Sarvam responsibilities. |
| [06_UI_UX_SPECIFICATION.md](06_UI_UX_SPECIFICATION.md) | Screens, navigation, responsive behaviour, and interaction requirements. |
| [07_PRIVACY_SECURITY.md](07_PRIVACY_SECURITY.md) | Consent, permissions, data minimisation, security, and user controls. |
| [08_TESTING_ACCEPTANCE.md](08_TESTING_ACCEPTANCE.md) | Unit, integration, platform, privacy, and release acceptance criteria. |
| [09_IMPLEMENTATION_ROADMAP.md](09_IMPLEMENTATION_ROADMAP.md) | Phased development plan and definition of done. |
| [10_DEVELOPMENT_SETUP.md](10_DEVELOPMENT_SETUP.md) | Suggested project layout, local toolchain, commands, and setup notes. |

## 3. Current implementation versus target design

The distinction below is important when using these documents to guide coding work.

| Area | Existing repository baseline | Proposed app target |
|---|---|---|
| Main client | Chrome MV3 extension with React + TypeScript | Flutter + Dart application for Android and Windows |
| Browser monitoring | Chrome tab/content-script context collection | Retain a Chrome extension as the Windows browser collector |
| Android monitoring | Not part of the documented current product | Kotlin adapter using Android UsageStats APIs, subject to permission and OS constraints |
| Session orchestration | Extension service worker and `chrome.storage.local` | Shared Dart session engine; one authoritative session state per running client |
| Backend | Node 20+ / Express 5 / TypeScript | Retain and extend the existing backend |
| AI services | Sarvam voice cloning, Bulbul v3, Prism, Saaras v4, 105B Conversations | Reuse server-side Sarvam integration; do not expose API key in Flutter |
| Evaluation | Labeled tab and excuse datasets with runner | Extend evaluation to application-level activity and cross-platform event cases |
| Intervention | Browser call UI and tab close after visible countdown | Shared accountability logic; platform-appropriate intervention actions |

## 4. Important design principle

**Share the product logic, not the platform's raw activity APIs.**

Android produces application-usage events. Chrome produces tab and page context. Those signals are inherently different. Each collector must convert its native signal into a common `ActivityObservation` model. The shared Dart session engine then consumes that model and makes the same product decisions wherever the available evidence is sufficient.

This is not a promise that Android can identify every website inside every browser. Usage Access can identify application usage and activity transitions; it does not, by itself, reveal the exact URL, browser tab, page content, or video currently open.

## 5. Baseline facts taken from the repository README

The current README documents these behaviours and service roles:

- Session durations: 25, 50, and 90 minute presets, plus a custom duration from 1 to 180 minutes.
- Supported spoken modes: `en-IN`, `hi-IN`, and `hinglish`.
- Tab classification after a 1.5 second debounce, with per-session caching.
- A 20 second dwell period on a drifting tab before an accountability call.
- A 5 minute grace period for accepted explanations.
- One follow-up question for borderline explanations.
- A visible 10 second countdown before the browser tab is closed after a rejected explanation.
- A 3 minute cooldown, up to 4 calls per session, one 5 minute break per session, and a 90 second answer timeout.
- Voice cloning with explicit consent, optional default Bulbul voices, and an option to delete the clone.
- Minimal browser context submission and documented protected-site exclusions.
- An evaluation suite containing 42 tab cases and 34 excuse cases.

These are the product's documented current defaults. The Flutter implementation should treat them as configurable defaults, not scatter them as hard-coded constants across screens or platform adapters.

## 6. How to use these documents

1. Read the product requirements and architecture before implementing screens.
2. Implement and test the common data models and `ActivityMonitor` interface before building the Android collector.
3. Keep the Express backend as the AI orchestration boundary. The Flutter client should not call Sarvam directly with a secret API key.
4. Preserve existing Chrome extension functionality while changing the extension from a full session owner into a Windows activity collector over time.
5. Do not claim parity when a platform cannot provide the same activity detail. Make confidence and source information visible to the decision engine.
6. Update these documents when a deliberate architecture or behaviour change is made.

## 7. Source and verification note

The current-state summary is based on the public repository README, not a line-by-line audit of every source file or a live execution of the current extension. Before changing a backend route, validate its exact TypeScript/Zod schema and response shape in the checked-out source. Proposed payloads in this documentation are design recommendations, not existing API guarantees.
