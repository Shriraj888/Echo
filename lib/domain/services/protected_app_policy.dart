import '../models/protected_app_request.dart';

/// Request-driven policy for protected apps.
///
/// Built-in system/security essentials are always excluded. User additions go
/// through a review step so social or entertainment apps cannot be silently
/// added to bypass accountability during a focus session.
final class ProtectedAppPolicy {
  const ProtectedAppPolicy();

  /// Read-only essential apps aligned with `docs/07_PRIVACY_SECURITY.md`.
  static final List<ProtectedAppRequest> builtInEssentials = [
    ProtectedAppRequest(
      packageName: 'com.android.settings',
      displayName: 'Settings',
      reason: 'System settings and permission controls must stay accessible.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'com.google.android.dialer',
      displayName: 'Phone',
      reason: 'Incoming and emergency calls must never be interrupted.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'com.android.dialer',
      displayName: 'Phone',
      reason: 'Incoming and emergency calls must never be interrupted.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'com.google.android.apps.authenticator2',
      displayName: 'Authenticator',
      reason: 'Two-factor authentication codes are sensitive.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'com.bitwarden.mobile',
      displayName: 'Bitwarden',
      reason: 'Password managers are sensitive security tools.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'com.agilebits.onepassword',
      displayName: '1Password',
      reason: 'Password managers are sensitive security tools.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
  ];

  static const Set<String> _blockedEntertainmentPackages = {
    'com.instagram.android',
    'com.zhiliaoapp.musically',
    'com.ss.android.ugc.trill',
    'com.netflix.mediaclient',
    'com.snapchat.android',
    'com.reddit.frontpage',
    'com.facebook.katana',
    'com.twitter.android',
    'com.x.android',
    'in.startv.hotstar',
    'com.amazon.avod.thirdpartyclient',
    'com.twitch.android.app',
  };

  static const List<String> _sensitiveTokens = [
    'bank',
    'upi',
    'pay',
    'wallet',
    'auth',
    'password',
    'vault',
    'medical',
    'health',
    'hospital',
    'calendar',
    'maps',
    'mail',
    'gmail',
    'outlook',
    'protonmail',
    'k9',
  ];

  static const List<String> _entertainmentTokens = [
    'instagram',
    'tiktok',
    'netflix',
    'snapchat',
    'reddit',
    'facebook',
    'twitter',
    'twitch',
    'hotstar',
    'primevideo',
    'game',
    'shorts',
    'reels',
  ];

  /// Returns `true` when [packageName] matches a built-in essential or an
  /// **approved** user request (pending/rejected requests stay monitored).
  bool isProtected(
    String packageName,
    List<ProtectedAppRequest> userRequests,
  ) {
    final normalized = packageName.trim().toLowerCase();
    for (final entry in builtInEssentials) {
      if (entry.packageName.toLowerCase() == normalized) return true;
    }
    for (final req in userRequests) {
      if (req.packageName.trim().toLowerCase() == normalized && req.isExcluded) {
        return true;
      }
    }
    return false;
  }

  /// Evaluates a new user request locally.
  ///
  /// In Phase 3, ambiguous `pending` requests can also be reviewed through the
  /// backend policy endpoint.
  ProtectedAppRequest evaluateRequest({
    required String packageName,
    required String displayName,
    required String reason,
    required DateTime requestedAt,
    required bool isSessionActive,
  }) {
    final pkg = packageName.trim();
    final lowerPkg = pkg.toLowerCase();
    final name = displayName.trim().isEmpty ? pkg : displayName.trim();
    final trimmedReason = reason.trim();

    if (builtInEssentials.any(
      (e) => e.packageName.toLowerCase() == lowerPkg,
    )) {
      return ProtectedAppRequest(
        packageName: pkg,
        displayName: name,
        reason: trimmedReason,
        status: ProtectedAppStatus.approved,
        requestedAt: requestedAt,
        decisionNote: 'Already included in built-in essential exclusions.',
      );
    }

    final haystack = '$lowerPkg ${name.toLowerCase()}';
    if (_blockedEntertainmentPackages.contains(lowerPkg) ||
        _entertainmentTokens.any(haystack.contains)) {
      return ProtectedAppRequest(
        packageName: pkg,
        displayName: name,
        reason: trimmedReason,
        status: ProtectedAppStatus.rejected,
        requestedAt: requestedAt,
        decisionNote:
            'Social and entertainment apps stay monitored. If you genuinely need it for a task, explain it during Echo’s check-in.',
      );
    }

    if (isSessionActive) {
      return ProtectedAppRequest(
        packageName: pkg,
        displayName: name,
        reason: trimmedReason,
        status: ProtectedAppStatus.pending,
        requestedAt: requestedAt,
        decisionNote:
            'Exclusions cannot be approved during an active session. Resubmit after this session ends.',
      );
    }

    if (trimmedReason.length < 10) {
      return ProtectedAppRequest(
        packageName: pkg,
        displayName: name,
        reason: trimmedReason,
        status: ProtectedAppStatus.rejected,
        requestedAt: requestedAt,
        decisionNote:
            'Add a brief reason (at least 10 characters) explaining why this app should be excluded.',
      );
    }

    if (_sensitiveTokens.any(haystack.contains)) {
      return ProtectedAppRequest(
        packageName: pkg,
        displayName: name,
        reason: trimmedReason,
        status: ProtectedAppStatus.approved,
        requestedAt: requestedAt,
        decisionNote:
            'Approved under sensitive/utility category. You can remove this exclusion anytime.',
      );
    }

    return ProtectedAppRequest(
      packageName: pkg,
      displayName: name,
      reason: trimmedReason,
      status: ProtectedAppStatus.pending,
      requestedAt: requestedAt,
      decisionNote:
          'Queued for review — still monitored for now. If needed for a task, explain it when Echo checks in.',
    );
  }
}
