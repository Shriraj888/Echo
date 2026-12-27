/// Review status for a user-requested protected-app exclusion.
enum ProtectedAppStatus {
  pending('pending', 'Pending review'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Not approved');

  const ProtectedAppStatus(this.wireValue, this.displayLabel);
  final String wireValue;
  final String displayLabel;

  static ProtectedAppStatus fromWire(String? value) {
    for (final status in values) {
      if (status.wireValue == value) return status;
    }
    return ProtectedAppStatus.pending;
  }
}

/// Lightweight installed-app descriptor returned by platform pickers.
final class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.displayName,
  });

  final String packageName;
  final String displayName;
}

/// Request-driven protected-app entry.
///
/// Only [isBuiltIn] entries or requests with [ProtectedAppStatus.approved] are
/// actually excluded from monitoring; users cannot silently whitelist arbitrary
/// entertainment apps mid-session.
final class ProtectedAppRequest {
  const ProtectedAppRequest({
    required this.packageName,
    required this.displayName,
    required this.reason,
    required this.status,
    required this.requestedAt,
    this.decisionNote,
    this.isBuiltIn = false,
  });

  final String packageName;
  final String displayName;
  final String reason;
  final ProtectedAppStatus status;
  final DateTime requestedAt;
  final String? decisionNote;
  final bool isBuiltIn;

  bool get isExcluded => isBuiltIn || status == ProtectedAppStatus.approved;

  ProtectedAppRequest copyWith({
    ProtectedAppStatus? status,
    String? decisionNote,
    String? reason,
  }) {
    return ProtectedAppRequest(
      packageName: packageName,
      displayName: displayName,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      requestedAt: requestedAt,
      decisionNote: decisionNote ?? this.decisionNote,
      isBuiltIn: isBuiltIn,
    );
  }

  Map<String, Object?> toJson() => {
    'packageName': packageName,
    'displayName': displayName,
    'reason': reason,
    'status': status.wireValue,
    'requestedAt': requestedAt.toUtc().toIso8601String(),
    'decisionNote': decisionNote,
    'isBuiltIn': isBuiltIn,
  };

  static ProtectedAppRequest? tryFromJson(Map<String, Object?> json) {
    final pkg = (json['packageName'] as String?)?.trim();
    final name = (json['displayName'] as String?)?.trim();
    final requestedAt = DateTime.tryParse(
      (json['requestedAt'] as String?) ?? '',
    );
    if (pkg == null || pkg.isEmpty || name == null || name.isEmpty) {
      return null;
    }
    return ProtectedAppRequest(
      packageName: pkg,
      displayName: name,
      reason: (json['reason'] as String?) ?? '',
      status: ProtectedAppStatus.fromWire(json['status'] as String?),
      requestedAt:
          requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      decisionNote: json['decisionNote'] as String?,
      // Never trust persisted `isBuiltIn: true` from plaintext local storage;
      // real built-in essentials are hardcoded in ProtectedAppPolicy.
      isBuiltIn: false,
    );
  }
}
