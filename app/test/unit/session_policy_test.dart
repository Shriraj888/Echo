import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/models/language_mode.dart';
import 'package:echo/domain/models/session.dart';
import 'package:echo/domain/models/voice_profile.dart';
import 'package:echo/domain/services/session_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = SessionPolicy();
  final start = DateTime.utc(2026, 12, 26, 10, 0, 0);

  SessionConfig validConfig({
    String task = 'Write unit tests',
    Duration duration = const Duration(minutes: 25),
    VoiceProfile voice = VoiceProfile.defaultFallback,
  }) {
    return SessionConfig(
      taskDescription: task,
      plannedDuration: duration,
      languageMode: LanguageMode.enIn,
      voiceProfile: voice,
    );
  }

  test('validates task, duration bounds, and voice readiness', () {
    expect(policy.validateSessionConfig(validConfig()), isNull);
    expect(policy.validateSessionConfig(validConfig(task: '   ')), isNotNull);
    expect(
      policy.validateSessionConfig(validConfig(duration: Duration.zero)),
      isNotNull,
    );
    expect(
      policy.validateSessionConfig(
        validConfig(duration: const Duration(minutes: 181)),
      ),
      isNotNull,
    );
    expect(
      policy.validateSessionConfig(
        validConfig(
          voice: const VoiceProfile(
            source: VoiceSource.clone,
            language: LanguageMode.enIn,
            displayName: 'Unconsented clone',
            voiceId: 'voice_123',
            cloneConsentGranted: false,
          ),
        ),
      ),
      isNotNull,
    );
  });

  test('maps interventions honestly by platform and collector source', () {
    final androidApp = ActivityObservation(
      eventId: 'e1',
      observedAt: start,
      platform: ActivityPlatform.android,
      kind: ActivityKind.application,
      identifier: 'com.instagram.android',
      displayName: 'Instagram',
      source: ActivitySource.usageStats,
      granularity: ActivityGranularity.application,
    );
    final windowsTab = ActivityObservation(
      eventId: 'e2',
      observedAt: start,
      platform: ActivityPlatform.windows,
      kind: ActivityKind.website,
      identifier: 'www.youtube.com',
      displayName: 'YouTube',
      title: 'Funny videos',
      source: ActivitySource.chromeExtension,
      granularity: ActivityGranularity.tab,
    );

    expect(policy.interventionFor(androidApp), InterventionType.reminder);
    expect(policy.interventionFor(windowsTab), InterventionType.tabClose);
  });
}
