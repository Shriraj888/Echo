import '../../core/config/session_defaults.dart';
import '../models/activity_observation.dart';

enum ObservationDisposition { accepted, duplicate, outOfOrder, invalid }

final class MappedObservation {
  const MappedObservation._({required this.disposition, this.observation});

  const MappedObservation.accepted(ActivityObservation obs)
    : this._(disposition: ObservationDisposition.accepted, observation: obs);

  const MappedObservation.rejected(ObservationDisposition disposition)
    : this._(disposition: disposition);

  final ObservationDisposition disposition;
  final ActivityObservation? observation;

  bool get isAccepted =>
      disposition == ObservationDisposition.accepted && observation != null;
}

/// Validates, deduplicates, and normalizes incoming [ActivityObservation]s
/// before they reach the session engine.
final class ActivityEventMapper {
  ActivityEventMapper({this.defaults = SessionDefaults.baseline});

  final SessionDefaults defaults;

  final List<String> _seenOrder = <String>[];
  final Set<String> _seenIds = <String>{};
  DateTime? _latestObservedAt;

  void reset() {
    _seenOrder.clear();
    _seenIds.clear();
    _latestObservedAt = null;
  }

  /// Validates and deduplicates an observation.
  ///
  /// Null optional fields stay `null`; invalid identifiers, empty names, or
  /// timestamps far in the future are rejected.
  MappedObservation accept(
    ActivityObservation raw, {
    required DateTime now,
    Duration maxFutureSkew = const Duration(minutes: 2),
  }) {
    final eventId = raw.eventId.trim();
    final identifier = raw.identifier.trim();
    final displayName = raw.displayName.trim();

    if (eventId.isEmpty || identifier.isEmpty || displayName.isEmpty) {
      return const MappedObservation.rejected(ObservationDisposition.invalid);
    }

    if (raw.observedAt.isAfter(now.add(maxFutureSkew))) {
      return const MappedObservation.rejected(ObservationDisposition.invalid);
    }

    if (raw.confidence != null &&
        (raw.confidence!.isNaN || raw.confidence! < 0 || raw.confidence! > 1)) {
      return const MappedObservation.rejected(ObservationDisposition.invalid);
    }

    if (_seenIds.contains(eventId)) {
      return const MappedObservation.rejected(ObservationDisposition.duplicate);
    }

    if (_latestObservedAt != null &&
        raw.observedAt.isBefore(_latestObservedAt!)) {
      return const MappedObservation.rejected(
        ObservationDisposition.outOfOrder,
      );
    }

    final normalizedTitle = _nullIfBlank(raw.title);
    final normalizedChannel = _nullIfBlank(raw.channel);

    final normalized = ActivityObservation(
      eventId: eventId,
      observedAt: raw.observedAt,
      platform: raw.platform,
      kind: raw.kind,
      identifier: identifier,
      displayName: displayName,
      title: normalizedTitle,
      channel: normalizedChannel,
      source: raw.source,
      granularity: raw.granularity,
      confidence: raw.confidence,
      isProtected: raw.isProtected,
      isForeground: raw.isForeground,
      isIncognito: raw.isIncognito,
      collectorVersion: raw.collectorVersion,
    );

    _recordSeenId(eventId);
    _latestObservedAt = raw.observedAt;
    return MappedObservation.accepted(normalized);
  }

  /// Parses a raw platform map payload (used later by Android/Windows adapters)
  /// into an [ActivityObservation] without fabricating missing fields.
  static ActivityObservation? fromPlatformMap(Map<String, Object?> map) {
    final eventId = (map['eventId'] as String?)?.trim();
    final observedAtRaw = map['observedAt'] as String?;
    final platformRaw = map['platform'] as String?;
    final kindRaw = map['kind'] as String?;
    final identifier = (map['identifier'] as String?)?.trim();
    final displayName = (map['displayName'] as String?)?.trim();
    final sourceRaw = map['source'] as String?;
    final granularityRaw = map['granularity'] as String?;

    if (eventId == null ||
        eventId.isEmpty ||
        observedAtRaw == null ||
        identifier == null ||
        identifier.isEmpty ||
        displayName == null ||
        displayName.isEmpty) {
      return null;
    }

    final observedAt = DateTime.tryParse(observedAtRaw);
    if (observedAt == null) return null;

    final platform = switch (platformRaw) {
      'android' => ActivityPlatform.android,
      'windows' => ActivityPlatform.windows,
      _ => null,
    };
    final kind = switch (kindRaw) {
      'application' => ActivityKind.application,
      'website' => ActivityKind.website,
      _ => null,
    };
    final source = switch (sourceRaw) {
      'usage_stats' || 'usageStats' => ActivitySource.usageStats,
      'chrome_extension' || 'chromeExtension' => ActivitySource.chromeExtension,
      _ => null,
    };
    final granularity = switch (granularityRaw) {
      'application' => ActivityGranularity.application,
      'website' => ActivityGranularity.website,
      'tab' => ActivityGranularity.tab,
      _ => null,
    };

    if (platform == null ||
        kind == null ||
        source == null ||
        granularity == null) {
      return null;
    }

    return ActivityObservation(
      eventId: eventId,
      observedAt: observedAt,
      platform: platform,
      kind: kind,
      identifier: identifier,
      displayName: displayName,
      title: _nullIfBlank(map['title'] as String?),
      channel: _nullIfBlank(map['channel'] as String?),
      source: source,
      granularity: granularity,
      confidence: (map['confidence'] as num?)?.toDouble(),
      isProtected: map['isProtected'] as bool?,
      isForeground: map['isForeground'] as bool?,
      isIncognito: map['isIncognito'] as bool?,
      collectorVersion: _nullIfBlank(map['collectorVersion'] as String?),
    );
  }

  void _recordSeenId(String eventId) {
    _seenIds.add(eventId);
    _seenOrder.add(eventId);
    while (_seenOrder.length > defaults.maxSeenEventIds) {
      final evicted = _seenOrder.removeAt(0);
      _seenIds.remove(evicted);
    }
  }

  static String? _nullIfBlank(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
