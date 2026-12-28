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
    // Windows system & security essentials (ApplicationFrameHost.exe is
    // intentionally NOT excluded because it hosts Store entertainment apps).
    ProtectedAppRequest(
      packageName: 'systemsettings.exe',
      displayName: 'Windows Settings',
      reason: 'System settings and permission controls must stay accessible.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'taskmgr.exe',
      displayName: 'Task Manager',
      reason: 'Task Manager is a system override and safety control.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'lockapp.exe',
      displayName: 'Windows Lock Screen',
      reason: 'Lock screen must never be interrupted.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'credentialuibroker.exe',
      displayName: 'Windows Security',
      reason: 'Windows sign-in and security prompts are sensitive.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'shellexperiencehost.exe',
      displayName: 'Windows Shell',
      reason: 'Core OS shell UI must stay accessible.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'searchhost.exe',
      displayName: 'Windows Search',
      reason: 'System launcher UI must stay accessible.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'bitwarden.exe',
      displayName: 'Bitwarden',
      reason: 'Password managers are sensitive security tools.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: '1password.exe',
      displayName: '1Password',
      reason: 'Password managers are sensitive security tools.',
      status: ProtectedAppStatus.approved,
      requestedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isBuiltIn: true,
    ),
    ProtectedAppRequest(
      packageName: 'keepassxc.exe',
      displayName: 'KeePassXC',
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
    'com.google.android.youtube',
    // Windows browsers, games launchers, and entertainment/social clients.
    'chrome.exe',
    'chromium.exe',
    'msedge.exe',
    'brave.exe',
    'firefox.exe',
    'librewolf.exe',
    'zen.exe',
    'opera.exe',
    'vivaldi.exe',
    'arc.exe',
    'discord.exe',
    'spotify.exe',
    'steam.exe',
    'vlc.exe',
    'mpv.exe',
    'epicgameslauncher.exe',
    'riotclientservices.exe',
    'netflix.exe',
    'telegram.exe',
    'whatsapp.exe',
    'com.android.chrome',
    'org.mozilla.firefox',
    'com.microsoft.emmx',
    'com.brave.browser',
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
    'youtube',
    'discord',
    'spotify',
    'steam',
    'chrome',
    'chromium',
    'msedge',
    'brave',
    'firefox',
    'browser',
    'video',
    'player',
    'game',
    'shorts',
    'reels',
  ];

  static final RegExp _invisibleChars = RegExp(
    r'[\u200B-\u200F\u202A-\u202E\u2060-\u206F\uFEFF]',
  );

  static String _normalizeToken(String raw) =>
      raw.replaceAll(_invisibleChars, '').trim().toLowerCase();

  static bool _hasWordToken(String normalizedIdentifier, String token) {
    return RegExp(
      '(^|[^a-z0-9])${RegExp.escape(token)}([^a-z0-9]|\$)',
    ).hasMatch(normalizedIdentifier);
  }

  /// Returns `true` when [packageName] matches a built-in essential or an
  /// **approved** user request (pending/rejected requests stay monitored).
  bool isProtected(
    String packageName,
    List<ProtectedAppRequest> userRequests,
  ) {
    final normalized = _normalizeToken(packageName);
    if (normalized.isEmpty) return false;
    // shortcut: Windows built-ins match bare exe name until window_monitor passes canonical signed path.
    for (final entry in builtInEssentials) {
      if (_normalizeToken(entry.packageName) == normalized) return true;
    }
    if (_isBlockedEntertainment(normalized)) return false;
    for (final req in userRequests) {
      if (_normalizeToken(req.packageName) == normalized &&
          req.status == ProtectedAppStatus.approved) {
        return true;
      }
    }
    return false;
  }

  static bool _isBlockedEntertainment(String normalized) {
    if (_blockedEntertainmentPackages.contains(normalized)) return true;
    return _entertainmentTokens.any(
      (tok) => _hasWordToken(normalized, tok) || normalized.contains(tok),
    );
  }

  /// Evaluates a new user request locally.
  ///
  /// Uses only the canonical identifier (never user-supplied display names) for
  /// sensitive auto-approval so entertainment apps or browsers cannot be
  /// disguised with labels like `"Chrome Mail"`.
  ProtectedAppRequest evaluateRequest({
    required String packageName,
    required String displayName,
    required String reason,
    required DateTime requestedAt,
    required bool isSessionActive,
  }) {
    final pkg = packageName.replaceAll(_invisibleChars, '').trim();
    final lowerPkg = _normalizeToken(pkg);
    final name = displayName.replaceAll(_invisibleChars, '').trim().isEmpty
        ? pkg
        : displayName.replaceAll(_invisibleChars, '').trim();
    final lowerName = _normalizeToken(name);
    final trimmedReason = reason.replaceAll(_invisibleChars, '').trim();

    if (builtInEssentials.any(
      (e) => _normalizeToken(e.packageName) == lowerPkg,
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

    final blockedHaystack = '$lowerPkg $lowerName';
    if (_blockedEntertainmentPackages.contains(lowerPkg) ||
        _entertainmentTokens.any(
          (tok) => _hasWordToken(blockedHaystack, tok) || lowerPkg.contains(tok),
        )) {
      return ProtectedAppRequest(
        packageName: pkg,
        displayName: name,
        reason: trimmedReason,
        status: ProtectedAppStatus.rejected,
        requestedAt: requestedAt,
        decisionNote:
            'Browsers, social, gaming, and entertainment apps stay monitored. If you genuinely need one for a task, explain it during Echo’s check-in.',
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

    // Check only the package/executable identifier with word boundaries —
    // never trust user-editable displayName text or arbitrary Windows .exe names for auto-approval.
    if (!lowerPkg.endsWith('.exe') &&
        _sensitiveTokens.any((tok) => _hasWordToken(lowerPkg, tok))) {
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
