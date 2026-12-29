import 'package:echo/domain/models/activity_observation.dart';
import 'package:echo/domain/services/activity_event_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final baseTime = DateTime.utc(2026, 12, 26, 10, 0, 0);

  ActivityObservation sample({
    String eventId = 'evt_1',
    DateTime? observedAt,
    ActivityPlatform platform = ActivityPlatform.android,
    ActivityKind kind = ActivityKind.application,
    String identifier = 'com.example.app',
    String displayName = 'Example App',
    String? title,
    ActivitySource source = ActivitySource.usageStats,
    ActivityGranularity granularity = ActivityGranularity.application,
    double? confidence,
    bool? isProtected,
    bool? isIncognito,
  }) {
    return ActivityObservation(
      eventId: eventId,
      observedAt: observedAt ?? baseTime,
      platform: platform,
      kind: kind,
      identifier: identifier,
      displayName: displayName,
      title: title,
      source: source,
      granularity: granularity,
      confidence: confidence,
      isProtected: isProtected,
      isIncognito: isIncognito,
    );
  }

  group('ActivityEventMapper', () {
    test('preserves null title for Android app observations', () {
      final mapper = ActivityEventMapper();
      final result = mapper.accept(sample(), now: baseTime);

      expect(result.isAccepted, isTrue);
      expect(result.observation!.kind, ActivityKind.application);
      expect(result.observation!.granularity, ActivityGranularity.application);
      expect(result.observation!.title, isNull);
    });

    test('normalizes blank title and channel to null', () {
      final mapper = ActivityEventMapper();
      final result = mapper.accept(
        sample(title: '   '),
        now: baseTime,
      );

      expect(result.isAccepted, isTrue);
      expect(result.observation!.title, isNull);
    });

    test('rejects duplicate event IDs', () {
      final mapper = ActivityEventMapper();
      expect(mapper.accept(sample(eventId: 'dup'), now: baseTime).isAccepted, isTrue);

      final second = mapper.accept(
        sample(eventId: 'dup', observedAt: baseTime.add(const Duration(seconds: 2))),
        now: baseTime.add(const Duration(seconds: 2)),
      );
      expect(second.disposition, ObservationDisposition.duplicate);
    });

    test('rejects out-of-order observations', () {
      final mapper = ActivityEventMapper();
      final later = baseTime.add(const Duration(seconds: 10));
      expect(
        mapper.accept(sample(eventId: 'e1', observedAt: later), now: later).isAccepted,
        isTrue,
      );
      final older = mapper.accept(
        sample(eventId: 'e2', observedAt: baseTime),
        now: later,
      );
      expect(older.disposition, ObservationDisposition.outOfOrder);
    });

    test('rejects invalid identifiers, names, confidence, and far-future timestamps', () {
      final mapper = ActivityEventMapper();
      expect(
        mapper.accept(sample(eventId: ''), now: baseTime).disposition,
        ObservationDisposition.invalid,
      );
      expect(
        mapper.accept(sample(identifier: ' '), now: baseTime).disposition,
        ObservationDisposition.invalid,
      );
      expect(
        mapper.accept(sample(displayName: ''), now: baseTime).disposition,
        ObservationDisposition.invalid,
      );
      expect(
        mapper.accept(sample(confidence: 1.5), now: baseTime).disposition,
        ObservationDisposition.invalid,
      );
      expect(
        mapper
            .accept(
              sample(observedAt: baseTime.add(const Duration(minutes: 10))),
              now: baseTime,
            )
            .disposition,
        ObservationDisposition.invalid,
      );
    });

    test('parses valid platform maps and rejects malformed ones', () {
      final android = ActivityEventMapper.fromPlatformMap({
        'eventId': 'a1',
        'observedAt': '2026-12-26T10:00:00.000Z',
        'platform': 'android',
        'kind': 'application',
        'identifier': 'com.google.android.youtube',
        'displayName': 'YouTube',
        'title': null,
        'source': 'usage_stats',
        'granularity': 'application',
      });
      expect(android, isNotNull);
      expect(android!.platform, ActivityPlatform.android);
      expect(android.title, isNull);

      final windows = ActivityEventMapper.fromPlatformMap({
        'eventId': 'w1',
        'observedAt': '2026-12-26T10:00:05.000Z',
        'platform': 'windows',
        'kind': 'website',
        'identifier': 'www.youtube.com',
        'displayName': 'YouTube',
        'title': 'Flutter Tutorial',
        'source': 'chrome_extension',
        'granularity': 'tab',
      });
      expect(windows, isNotNull);
      expect(windows!.granularity, ActivityGranularity.tab);
      expect(windows.title, 'Flutter Tutorial');

      expect(
        ActivityEventMapper.fromPlatformMap({'eventId': 'bad'}),
        isNull,
      );
    });

    test('keeps app-level and tab-level classification keys distinct', () {
      final app = sample(identifier: 'www.youtube.com');
      final tab = sample(
        eventId: 'evt_2',
        platform: ActivityPlatform.windows,
        kind: ActivityKind.website,
        identifier: 'www.youtube.com',
        displayName: 'YouTube',
        source: ActivitySource.chromeExtension,
        granularity: ActivityGranularity.tab,
      );
      expect(app.classificationKey, isNot(tab.classificationKey));
    });

    test('tracks watermarks independently per source and clamps future skew', () {
      final mapper = ActivityEventMapper();
      final win32Newer = sample(
        eventId: '1',
        observedAt: baseTime.add(const Duration(seconds: 10)),
        platform: ActivityPlatform.windows,
        source: ActivitySource.win32Window,
      );
      final chromeOlder = sample(
        eventId: '1',
        observedAt: baseTime.add(const Duration(seconds: 2)),
        platform: ActivityPlatform.windows,
        kind: ActivityKind.website,
        identifier: 'example.com',
        source: ActivitySource.chromeExtension,
        granularity: ActivityGranularity.tab,
      );
      expect(
        mapper.accept(win32Newer, now: baseTime.add(const Duration(seconds: 10))).isAccepted,
        isTrue,
      );
      // Same eventId from a different source and earlier timestamp is accepted.
      expect(
        mapper.accept(chromeOlder, now: baseTime.add(const Duration(seconds: 10))).isAccepted,
        isTrue,
      );

      // Slightly future-skewed event must not poison subsequent events at `now`.
      final skewed = sample(
        eventId: 'skew',
        observedAt: baseTime.add(const Duration(seconds: 100)),
        platform: ActivityPlatform.windows,
        source: ActivitySource.win32Window,
      );
      expect(
        mapper.accept(skewed, now: baseTime.add(const Duration(seconds: 15))).isAccepted,
        isTrue,
      );
      final normalAtNow = sample(
        eventId: 'real',
        observedAt: baseTime.add(const Duration(seconds: 15)),
        platform: ActivityPlatform.windows,
        source: ActivitySource.win32Window,
      );
      expect(
        mapper.accept(normalAtNow, now: baseTime.add(const Duration(seconds: 15))).isAccepted,
        isTrue,
      );
    });

    test('handles win32_window source and mismatched JSON types without throwing', () {
      final win32 = ActivityEventMapper.fromPlatformMap({
        'eventId': 'win32_1',
        'observedAt': '2026-12-26T10:00:05.000Z',
        'platform': 'windows',
        'kind': 'application',
        'identifier': 'discord.exe',
        'displayName': 'Discord',
        'title': '#general',
        'source': 'win32_window',
        'granularity': 'application',
        'confidence': 'bad-type',
        'isProtected': 'yes',
      });
      expect(win32, isNotNull);
      expect(win32!.source, ActivitySource.win32Window);
      expect(win32.confidence, isNull);
      expect(win32.isProtected, isNull);
    });
  });
}
