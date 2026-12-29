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
  final Map<ActivitySource, DateTime> _latestObservedAtBySource =
      <ActivitySource, DateTime>{};

  void reset() {
    _seenOrder.clear();
    _seenIds.clear();
    _latestObservedAtBySource.clear();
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

    final nowUtc = now.toUtc();
    final observedUtc = raw.observedAt.toUtc();
    if (observedUtc.isAfter(nowUtc.add(maxFutureSkew))) {
      return const MappedObservation.rejected(ObservationDisposition.invalid);
    }

    if (raw.confidence != null &&
        (raw.confidence!.isNaN || raw.confidence! < 0 || raw.confidence! > 1)) {
      return const MappedObservation.rejected(ObservationDisposition.invalid);
    }

    final namespacedEventId = '${raw.source.name}:$eventId';
    if (_seenIds.contains(namespacedEventId)) {
      return const MappedObservation.rejected(ObservationDisposition.duplicate);
    }

    // Track watermarks independently per collector so delayed HTTP bridge
    // events never get dropped behind newer Win32 events.
    final latestForSource = _latestObservedAtBySource[raw.source];
    if (latestForSource != null && observedUtc.isBefore(latestForSource)) {
      return const MappedObservation.rejected(
        ObservationDisposition.outOfOrder,
      );
    }

    final normalizedTitle = _nullIfBlank(raw.title);
    final normalizedChannel = _nullIfBlank(raw.channel);

    final normalized = ActivityObservation(
      eventId: eventId,
      observedAt: observedUtc,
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

    _recordSeenId(namespacedEventId);
    // Clamp watermark advancement to `now` so a slightly future-skewed event
    // can never poison and drop subsequent real observations.
    final clampedWatermark = observedUtc.isAfter(nowUtc) ? nowUtc : observedUtc;
    if (latestForSource == null || clampedWatermark.isAfter(latestForSource)) {
      _latestObservedAtBySource[raw.source] = clampedWatermark;
    }
    return MappedObservation.accepted(normalized);
  }

  /// Parses a raw platform map payload into an [ActivityObservation] without
  /// fabricating missing fields or throwing on mismatched JSON field types.
  static ActivityObservation? fromPlatformMap(Map<String, Object?> map) {
    final eventId = _asTrimmedString(map['eventId']);
    final observedAtRaw = _asTrimmedString(map['observedAt']);
    final platformRaw = _asTrimmedString(map['platform']);
    final kindRaw = _asTrimmedString(map['kind']);
    final identifier = _asTrimmedString(map['identifier']);
    final displayName = _asTrimmedString(map['displayName']);
    final sourceRaw = _asTrimmedString(map['source']);
    final granularityRaw = _asTrimmedString(map['granularity']);

    if (eventId == null ||
        observedAtRaw == null ||
        identifier == null ||
        displayName == null) {
      return null;
    }

    final observedAt = DateTime.tryParse(observedAtRaw)?.toUtc();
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
      'win32_window' || 'win32Window' => ActivitySource.win32Window,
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
      title: _asTrimmedString(map['title']),
      channel: _asTrimmedString(map['channel']),
      source: source,
      granularity: granularity,
      confidence: _asDouble(map['confidence']),
      isProtected: _asBool(map['isProtected']),
      isForeground: _asBool(map['isForeground']),
      isIncognito: _asBool(map['isIncognito']),
      collectorVersion: _asTrimmedString(map['collectorVersion']),
    );
  }

  static String? _asTrimmedString(Object? value) {
    if (value is! String) return null;
    return _nullIfBlank(value);
  }

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return null;
  }

  static bool? _asBool(Object? value) {
    if (value is bool) return value;
    return null;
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
