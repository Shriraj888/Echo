import 'package:echo/domain/models/protected_app_request.dart';
import 'package:echo/domain/models/user_settings.dart';
import 'package:echo/domain/services/protected_app_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = ProtectedAppPolicy();
  final now = DateTime.utc(2026, 12, 26, 12, 0, 0);

  test('built-in essentials are excluded without user request', () {
    expect(policy.isProtected('com.android.settings', const []), isTrue);
    expect(policy.isProtected('com.google.android.dialer', const []), isTrue);
    expect(policy.isProtected('com.bitwarden.mobile', const []), isTrue);
    expect(policy.isProtected('com.instagram.android', const []), isFalse);
  });

  test('rejects social and entertainment app exclusion requests', () {
    final instagram = policy.evaluateRequest(
      packageName: 'com.instagram.android',
      displayName: 'Instagram',
      reason: 'Need it to reply to someone sometimes',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(instagram.status, ProtectedAppStatus.rejected);
    expect(instagram.isExcluded, isFalse);
    expect(policy.isProtected('com.instagram.android', [instagram]), isFalse);

    final netflix = policy.evaluateRequest(
      packageName: 'com.netflix.mediaclient',
      displayName: 'Netflix',
      reason: 'Background noise while working',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(netflix.status, ProtectedAppStatus.rejected);
  });

  test('blocks approvals during an active focus session', () {
    final bankMidSession = policy.evaluateRequest(
      packageName: 'com.example.bank',
      displayName: 'MyBank',
      reason: 'Approving an urgent work transfer',
      requestedAt: now,
      isSessionActive: true,
    );
    expect(bankMidSession.status, ProtectedAppStatus.pending);
    expect(bankMidSession.isExcluded, isFalse);
    expect(policy.isProtected('com.example.bank', [bankMidSession]), isFalse);
  });

  test('approves sensitive/utility apps outside sessions with a clear reason', () {
    final bank = policy.evaluateRequest(
      packageName: 'com.example.bank',
      displayName: 'MyBank',
      reason: 'Used for 2FA and urgent payment approvals.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(bank.status, ProtectedAppStatus.approved);
    expect(bank.isExcluded, isTrue);
    expect(policy.isProtected('com.example.bank', [bank]), isTrue);

    final shortReason = policy.evaluateRequest(
      packageName: 'com.example.bank',
      displayName: 'MyBank',
      reason: 'needed',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(shortReason.status, ProtectedAppStatus.rejected);
  });

  test('leaves unknown apps pending and monitored until reviewed', () {
    final unknown = policy.evaluateRequest(
      packageName: 'com.example.mysteryapp',
      displayName: 'Mystery Tool',
      reason: 'Using it for notes during research.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(unknown.status, ProtectedAppStatus.pending);
    expect(unknown.isExcluded, isFalse);
    expect(policy.isProtected('com.example.mysteryapp', [unknown]), isFalse);
  });

  test('UserSettings JSON round-trips protectedAppRequests', () {
    final req = policy.evaluateRequest(
      packageName: 'com.example.bank',
      displayName: 'MyBank',
      reason: 'Approving payroll transfers.',
      requestedAt: now,
      isSessionActive: false,
    );
    final original = UserSettings(protectedAppRequests: [req]);
    final restored = UserSettings.fromJson(original.toJson());
    expect(restored.protectedAppRequests, hasLength(1));
    expect(restored.protectedAppRequests.single.packageName, 'com.example.bank');
    expect(restored.protectedAppRequests.single.status, ProtectedAppStatus.approved);
  });

  test('blocks displayName spoofing, invisible chars, browsers, and forged isBuiltIn', () {
    // Windows built-ins exclude Bitwarden/TaskMgr, never ApplicationFrameHost.
    expect(policy.isProtected('bitwarden.exe', const []), isTrue);
    expect(policy.isProtected('taskmgr.exe', const []), isTrue);
    expect(policy.isProtected('applicationframehost.exe', const []), isFalse);

    // Disguising chrome.exe or an unknown app with "Mail"/"Bank" displayName fails.
    final fakeChrome = policy.evaluateRequest(
      packageName: 'chrome.exe',
      displayName: 'Chrome Mail',
      reason: 'Need work mail during focus sessions.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(fakeChrome.status, ProtectedAppStatus.rejected);
    expect(policy.isProtected('chrome.exe', [fakeChrome]), isFalse);

    final disguised = policy.evaluateRequest(
      packageName: 'com.example.tool',
      displayName: 'My Bank Pay Mail',
      reason: 'Definitely a legitimate reason here.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(disguised.status, ProtectedAppStatus.pending);
    expect(disguised.isExcluded, isFalse);

    // Zero-width characters cannot bypass the entertainment blocklist.
    final sneakyInsta = policy.evaluateRequest(
      packageName: 'com.insta\u200Bgram.android',
      displayName: 'Insta',
      reason: 'Checking messages for work.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(sneakyInsta.status, ProtectedAppStatus.rejected);

    // Persisted `isBuiltIn: true` is stripped on load.
    final forged = ProtectedAppRequest.tryFromJson({
      'packageName': 'steam.exe',
      'displayName': 'Steam',
      'reason': 'forged',
      'status': 'rejected',
      'requestedAt': now.toIso8601String(),
      'isBuiltIn': true,
    });
    expect(forged, isNotNull);
    expect(forged!.isBuiltIn, isFalse);
    expect(policy.isProtected('steam.exe', [forged]), isFalse);

    // .exe identifiers cannot auto-approve via sensitive tokens, and persisted
    // entertainment approvals cannot bypass the blocklist.
    final exeMail = policy.evaluateRequest(
      packageName: 'chrome-mail.exe',
      displayName: 'Chrome Mail',
      reason: 'Used for work email approvals all day.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(exeMail.status, ProtectedAppStatus.rejected);
    final customExeBank = policy.evaluateRequest(
      packageName: 'custombank.exe',
      displayName: 'CustomBank',
      reason: 'Used for two-factor approvals during work.',
      requestedAt: now,
      isSessionActive: false,
    );
    expect(customExeBank.status, ProtectedAppStatus.pending);
    expect(policy.isProtected('custombank.exe', [customExeBank]), isFalse);

    final persistedChromium = ProtectedAppRequest(
      packageName: 'chromium.exe',
      displayName: 'Chromium',
      reason: 'persisted approval',
      status: ProtectedAppStatus.approved,
      requestedAt: now,
    );
    expect(policy.isProtected('chromium.exe', [persistedChromium]), isFalse);
    expect(policy.isProtected('vlc.exe', [
      ProtectedAppRequest(
        packageName: 'vlc.exe',
        displayName: 'VLC',
        reason: 'persisted approval',
        status: ProtectedAppStatus.approved,
        requestedAt: now,
      ),
    ]), isFalse);
  });
}
