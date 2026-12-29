import '../../domain/models/session.dart';

/// Authenticated Supabase account identity returned by `backend-echo`.
final class EchoAuthUser {
  const EchoAuthUser({
    required this.id,
    required this.email,
    this.displayName,
  });

  final String id;
  final String email;
  final String? displayName;

  factory EchoAuthUser.fromJson(Map<String, Object?> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    final email = (json['email'] as String?)?.trim() ?? '';
    final displayName = (json['displayName'] as String?)?.trim();
    return EchoAuthUser(
      id: id,
      email: email,
      displayName: (displayName == null || displayName.isEmpty)
          ? null
          : displayName,
    );
  }
}

final class EchoAuthResult {
  const EchoAuthResult({
    this.token,
    this.refreshToken,
    this.user,
    this.needsEmailConfirmation = false,
    this.message,
  });

  final String? token;
  final String? refreshToken;
  final EchoAuthUser? user;
  final bool needsEmailConfirmation;
  final String? message;

  factory EchoAuthResult.fromJson(Map<String, Object?> json) {
    final userRaw = json['user'];
    return EchoAuthResult(
      token: (json['token'] as String?)?.trim(),
      refreshToken: (json['refreshToken'] as String?)?.trim(),
      user: userRaw is Map
          ? EchoAuthUser.fromJson(Map<String, Object?>.from(userRaw))
          : null,
      needsEmailConfirmation: json['needsEmailConfirmation'] == true,
      message: (json['message'] as String?)?.trim(),
    );
  }
}

final class SyncStateSnapshot {
  const SyncStateSnapshot({
    required this.revision,
    this.settingsRevision = 0,
    this.unchanged = false,
    this.settings,
    this.activeSession,
    this.activeDeviceId,
    this.activeCallDeviceId,
    this.serverNow,
  });

  final int revision;
  final int settingsRevision;
  final bool unchanged;
  final Map<String, Object?>? settings;
  final Map<String, Object?>? activeSession;
  final String? activeDeviceId;
  final String? activeCallDeviceId;
  final DateTime? serverNow;

  factory SyncStateSnapshot.fromJson(Map<String, Object?> json) {
    final revisionRaw = json['revision'];
    if (revisionRaw is! num || !revisionRaw.isFinite) {
      throw const FormatException('Missing numeric revision in sync snapshot.');
    }
    final settingsRevRaw = json['settingsRevision'];
    final settingsRaw = json['settings'];
    final sessionRaw = json['activeSession'];
    final activeDevice = (json['activeDeviceId'] as String?)?.trim();
    final activeCallDevice = (json['activeCallDeviceId'] as String?)?.trim();
    return SyncStateSnapshot(
      revision: revisionRaw.toInt(),
      settingsRevision:
          (settingsRevRaw is num && settingsRevRaw.isFinite)
          ? settingsRevRaw.toInt()
          : 0,
      unchanged: json['unchanged'] == true,
      settings: settingsRaw is Map
          ? Map<String, Object?>.from(settingsRaw)
          : null,
      activeSession: sessionRaw is Map
          ? Map<String, Object?>.from(sessionRaw)
          : null,
      activeDeviceId:
          (activeDevice == null || activeDevice.isEmpty) ? null : activeDevice,
      activeCallDeviceId:
          (activeCallDevice == null || activeCallDevice.isEmpty)
          ? null
          : activeCallDevice,
      serverNow: DateTime.tryParse((json['serverNow'] as String?) ?? ''),
    );
  }
}

final class PutSessionResult {
  const PutSessionResult({
    required this.ok,
    required this.state,
    this.conflict = false,
  });

  final bool ok;
  final bool conflict;
  final SyncStateSnapshot state;
}

Session? parseSyncedSession(Map<String, Object?>? json) {
  if (json == null) return null;
  return Session.tryFromRecoveryJson(json);
}
