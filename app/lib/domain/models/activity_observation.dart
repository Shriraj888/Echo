import 'dart:convert';

/// Operating-system family that emitted an activity observation.
enum ActivityPlatform { android, windows }

/// Whether an observation describes a whole application or a browser website.
enum ActivityKind { application, website }

/// Native collector that produced an observation.
enum ActivitySource { usageStats, chromeExtension, win32Window }

/// Evidence granularity carried alongside observations so decisions never
/// pretend app-level and tab-level signals contain equivalent detail.
enum ActivityGranularity { application, website, tab }

/// Normalized activity signal consumed by Echo's shared Dart session engine.
///
/// Missing platform fields remain `null` instead of being fabricated.
final class ActivityObservation {
  const ActivityObservation({
    required this.eventId,
    required this.observedAt,
    required this.platform,
    required this.kind,
    required this.identifier,
    required this.displayName,
    required this.source,
    required this.granularity,
    this.title,
    this.channel,
    this.confidence,
    this.isProtected,
    this.isForeground,
    this.isIncognito,
    this.collectorVersion,
  });

  final String eventId;
  final DateTime observedAt;
  final ActivityPlatform platform;
  final ActivityKind kind;

  /// Package name for Android apps; hostname for website observations.
  final String identifier;
  final String displayName;
  final String? title;
  final String? channel;
  final ActivitySource source;
  final ActivityGranularity granularity;

  /// Collector confidence only (not the AI classification score).
  final double? confidence;
  final bool? isProtected;
  final bool? isForeground;
  final bool? isIncognito;
  final String? collectorVersion;

  /// True when the observation should never be classified or acted upon.
  bool get isExcluded => isProtected == true || isIncognito == true;

  /// Stable key for per-session classification caching and dwell tracking.
  ///
  /// Uses JSON encoding to avoid delimiter collisions and strips leading `(N) `
  /// unread badges so notification churn cannot poison caches or reset dwell.
  String get classificationKey {
    final id = identifier.trim().toLowerCase();
    final pageTitle = (title ?? '')
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^\(\d+\)\s*'), '');
    final chan = (channel ?? '').trim().toLowerCase();
    return jsonEncode([granularity.name, id, pageTitle, chan]);
  }

  static const Set<String> _browserIdentifiers = {
    'chrome.exe',
    'msedge.exe',
    'brave.exe',
    'firefox.exe',
    'opera.exe',
    'vivaldi.exe',
    'arc.exe',
    'com.android.chrome',
    'org.mozilla.firefox',
    'com.microsoft.emmx',
    'com.brave.browser',
  };

  static const Set<String> _multiPurposeAppIdentifiers = {
    'discord.exe',
    'slack.exe',
    'teams.exe',
    'ms-teams.exe',
    'telegram.exe',
    'whatsapp.exe',
  };

  /// True when [identifier] is a general-purpose web browser whose bare
  /// app-level signal should never receive blanket multi-minute grace.
  bool get isBrowserIdentifier =>
      _browserIdentifiers.contains(identifier.trim().toLowerCase());

  /// True when granting an app-wide grace record would unmonitor unrelated tabs
  /// or sites (for example, bare `chrome.exe` with no window title).
  bool get isBlanketBrowserGraceBlocked =>
      kind == ActivityKind.application &&
      isBrowserIdentifier &&
      (title == null || title!.trim().isEmpty);

  /// Key used for grace records.
  ///
  /// Scopes browser tabs/sites and multi-purpose apps to their normalized
  /// channel or title when available so one accepted excuse never unlocks an
  /// entire browser or video platform.
  String get graceKey {
    final id = identifier.trim().toLowerCase();
    final chan = _normalizeGraceToken(channel);
    final pageTitle = _normalizeGraceToken(title);
    if (kind == ActivityKind.website) {
      if (chan.isNotEmpty) return 'web:$id|chan:$chan';
      if (pageTitle.isNotEmpty) return 'web:$id|t:$pageTitle';
      return 'web:$id';
    }
    if ((isBrowserIdentifier || _multiPurposeAppIdentifiers.contains(id)) &&
        pageTitle.isNotEmpty) {
      return 'app:$id|t:$pageTitle';
    }
    return 'app:$id';
  }

  static String _normalizeGraceToken(String? raw) {
    if (raw == null) return '';
    final stripped = raw
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^\(\d+\)\s*'), '');
    if (stripped.isEmpty) return '';
    return stripped.length > 80 ? stripped.substring(0, 80) : stripped;
  }

  /// User-facing label preferring display name or page title over raw IDs.
  String get readableLabel {
    final trimmedTitle = title?.trim();
    if (trimmedTitle != null && trimmedTitle.isNotEmpty) {
      return '$displayName — $trimmedTitle';
    }
    return displayName;
  }

  ActivityObservation copyWith({
    String? eventId,
    DateTime? observedAt,
    ActivityPlatform? platform,
    ActivityKind? kind,
    String? identifier,
    String? displayName,
    String? title,
    bool clearTitle = false,
    String? channel,
    bool clearChannel = false,
    ActivitySource? source,
    ActivityGranularity? granularity,
    double? confidence,
    bool? isProtected,
    bool? isForeground,
    bool? isIncognito,
    String? collectorVersion,
  }) {
    return ActivityObservation(
      eventId: eventId ?? this.eventId,
      observedAt: observedAt ?? this.observedAt,
      platform: platform ?? this.platform,
      kind: kind ?? this.kind,
      identifier: identifier ?? this.identifier,
      displayName: displayName ?? this.displayName,
      title: clearTitle ? null : (title ?? this.title),
      channel: clearChannel ? null : (channel ?? this.channel),
      source: source ?? this.source,
      granularity: granularity ?? this.granularity,
      confidence: confidence ?? this.confidence,
      isProtected: isProtected ?? this.isProtected,
      isForeground: isForeground ?? this.isForeground,
      isIncognito: isIncognito ?? this.isIncognito,
      collectorVersion: collectorVersion ?? this.collectorVersion,
    );
  }

  Map<String, Object?> toJson() => {
    'eventId': eventId,
    'observedAt': observedAt.toUtc().toIso8601String(),
    'platform': platform.name,
    'kind': kind.name,
    'identifier': identifier,
    'displayName': displayName,
    'title': title,
    'channel': channel,
    'source': switch (source) {
      ActivitySource.usageStats => 'usage_stats',
      ActivitySource.chromeExtension => 'chrome_extension',
      ActivitySource.win32Window => 'win32_window',
    },
    'granularity': granularity.name,
    'confidence': confidence,
    'isProtected': isProtected,
    'isForeground': isForeground,
    'isIncognito': isIncognito,
    'collectorVersion': collectorVersion,
  };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ActivityObservation &&
            other.eventId == eventId &&
            other.observedAt == observedAt &&
            other.platform == platform &&
            other.kind == kind &&
            other.identifier == identifier &&
            other.displayName == displayName &&
            other.title == title &&
            other.channel == channel &&
            other.source == source &&
            other.granularity == granularity &&
            other.confidence == confidence &&
            other.isProtected == isProtected &&
            other.isForeground == isForeground &&
            other.isIncognito == isIncognito &&
            other.collectorVersion == collectorVersion);
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    observedAt,
    platform,
    kind,
    identifier,
    displayName,
    title,
    channel,
    source,
    granularity,
    confidence,
    isProtected,
    isForeground,
    isIncognito,
    collectorVersion,
  );
}
