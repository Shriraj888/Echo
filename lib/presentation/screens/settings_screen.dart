import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/activity_observation.dart';
import '../../domain/models/permission_status.dart';
import '../../domain/models/protected_app_request.dart';
import '../state/app_controller.dart';
import '../widgets/echo_ui_parts.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final monitor = deps.activityMonitor;
    final textTheme = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    final isAndroid = monitor.platform == ActivityPlatform.android;
    final usageTitle = isAndroid
        ? (monitor.isSimulated
              ? 'Android Usage Access (simulated)'
              : 'Android Usage Access')
        : (monitor.isSimulated
              ? 'Windows Chrome extension bridge (simulated)'
              : 'Windows Chrome extension bridge');

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 28 : 12,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        Text(
          'Settings & privacy',
          style: EchoText.serif(
            context,
            fontSize: isWide ? 34 : 28,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Inspect monitoring readiness, protected-app requests, and data retention.',
          style: textTheme.bodyLarge?.copyWith(color: EchoPalette.ink60),
        ),
        const SizedBox(height: 16),
        // Highlighted top status card mirroring the reference Settings screen
        EchoListRowCard(
          icon: !app.settings.useLiveBackend
              ? Icons.tune_rounded
              : (app.backendHealth?.isReady == true
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined),
          title: !app.settings.useLiveBackend
              ? 'Local mock mode active'
              : (app.backendHealth?.isReady == true
                    ? 'Backend connected'
                    : 'Backend attention needed'),
          subtitle: app.settings.backendBaseUrl,
          meta: !app.settings.useLiveBackend
              ? 'Switch on live backend below'
              : (app.backendHealth?.isReady == true
                    ? 'Sarvam ready'
                    : (app.backendError ?? 'Tap to test')),
          tone: !app.settings.useLiveBackend
              ? EchoTileTone.sky
              : (app.backendHealth?.isReady == true
                    ? EchoTileTone.aqua
                    : EchoTileTone.coral),
          highlighted: true,
          showChevron: false,
          trailing: TextButton(
            onPressed: app.checkingBackend ? null : app.checkBackendConnection,
            child: Text(app.checkingBackend ? 'Checking…' : 'Test'),
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          tone: SectionCardTone.deep,
          borderRadius: 22,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Monitoring & permissions readiness',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              _ReadinessRow(
                title: usageTitle,
                subtitle: isAndroid
                    ? 'Observes foreground app transitions only while a focus session is active.'
                    : 'Tracks foreground Windows apps (Win32) and Chrome tabs via the authenticated loopback bridge while a session is active.',
                status: app.monitoringPermission,
                actionLabel: app.monitoringPermission.allowsMonitoring
                    ? 'Refresh'
                    : (isAndroid && !monitor.isSimulated ? 'Enable' : 'Grant'),
                onAction: app.monitoringPermission.allowsMonitoring
                    ? app.refreshPermissionStatus
                    : () => _handleUsageAccessAction(
                        context,
                        app,
                        showDisclosure: isAndroid && !monitor.isSimulated,
                      ),
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value:
                    deps.microphoneRecorder.isSupported &&
                    app.settings.microphoneEnabled &&
                    app.micPermission.allowsMonitoring,
                onChanged: !deps.microphoneRecorder.isSupported
                    ? null
                    : app.updateMicrophoneEnabled,
                title: const Text('Microphone'),
                subtitle: Text(
                  deps.microphoneRecorder.isSupported
                      ? 'Optional — toggle off to disable all microphone capture in Echo (typed fallback stays available). OS privacy settings also apply.'
                      : 'Optional — microphone capture is unavailable on this device; typed explanations remain available.',
                ),
              ),
              const Divider(),
              _ReadinessRow(
                title: 'Notifications',
                subtitle:
                    'Shows the active-session bar (with End session) and fallback check-in alerts.',
                status: app.notificationPermission,
                actionLabel:
                    app.notificationPermission == PermissionStatus.notRequired
                    ? null
                    : (app.notificationPermission.allowsMonitoring
                          ? 'Refresh'
                          : 'Allow'),
                onAction:
                    app.notificationPermission == PermissionStatus.notRequired
                    ? null
                    : (app.notificationPermission.allowsMonitoring
                          ? app.refreshPermissionStatus
                          : app.requestNotificationPermission),
              ),
              if (isAndroid) ...[
                const Divider(),
                _ReadinessRow(
                  title: monitor.isSimulated
                      ? 'Call-style overlay (simulated)'
                      : 'Display over other apps (overlay)',
                  subtitle:
                      'Shows Echo’s phone-call-style check-in modal over drifting apps (with the 3-tap × gate after rejection). Falls back to a notification if off.',
                  status: app.overlayPermission,
                  actionLabel: app.overlayPermission.allowsMonitoring
                      ? 'Refresh'
                      : 'Enable',
                  onAction: app.overlayPermission.allowsMonitoring
                      ? app.refreshPermissionStatus
                      : () => _handleOverlayAction(
                          context,
                          app,
                          showDisclosure: !monitor.isSimulated,
                        ),
                ),
              ],
              const Divider(),
              _ReadinessRow(
                title: 'Backend connection',
                subtitle: !app.settings.useLiveBackend
                    ? 'Using local mock services (${app.settings.backendBaseUrl}).'
                    : (app.backendHealth?.isReady == true
                          ? 'Connected to ${app.settings.backendBaseUrl} (Sarvam configured).'
                          : (app.backendError ??
                                'Configured endpoint: ${app.settings.backendBaseUrl}.')),
                status: !app.settings.useLiveBackend
                    ? PermissionStatus.notRequired
                    : (app.backendHealth?.isReady == true
                          ? PermissionStatus.granted
                          : PermissionStatus.denied),
                actionLabel: app.checkingBackend ? 'Checking…' : 'Test',
                onAction: app.checkingBackend
                    ? null
                    : app.checkBackendConnection,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _BackendSettingsCard(app: app, isAndroid: isAndroid),
        const SizedBox(height: 16),
        _AccountSyncCard(app: app),
        if (!isAndroid && app.windowsBridgeUrl != null) ...[
          const SizedBox(height: 16),
          _WindowsBridgeCard(app: app),
        ],
        const SizedBox(height: 16),
        _ProtectedAppsCard(app: app),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy & local data',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: app.settings.retainHistory,
                onChanged: app.updateRetainHistory,
                title: const Text('Keep session recaps locally'),
                subtitle: const Text(
                  'Preferences and recaps are saved locally on this device. No raw audio or API keys are stored.',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: app.clearHistory,
                    icon: const Icon(Icons.history_toggle_off_rounded, size: 17),
                    label: const Text('Clear session history'),
                  ),
                  OutlinedButton.icon(
                    onPressed: app.clearAllLocalData,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: EchoPalette.coralText,
                      backgroundColor: EchoPalette.coralSoft,
                    ),
                    icon: const Icon(Icons.delete_forever_outlined, size: 17),
                    label: const Text('Reset local data'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'About Echo',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Version 0.1.0+1 · Phase 5 Windows bridge, voice, overlay & backend.\n'
                'Sarvam API keys remain strictly server-side on the Express backend.',
                style: textTheme.bodyMedium?.copyWith(
                  color: EchoPalette.ink60,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleUsageAccessAction(
    BuildContext context,
    AppController app, {
    required bool showDisclosure,
  }) async {
    if (!showDisclosure) {
      await app.requestMonitoringPermission();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Allow Usage Access'),
        content: const Text(
          'Echo uses Android Usage Access only while you run a focus session to see which app is in the foreground and check whether it matches your stated task.\n\n'
          '• Does not read screen contents, browser URLs, messages, or passwords.\n'
          '• Shows a visible ongoing notification with End session whenever active.\n'
          '• Can be revoked anytime in Android Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await app.requestMonitoringPermission();
    }
  }

  Future<void> _handleOverlayAction(
    BuildContext context,
    AppController app, {
    required bool showDisclosure,
  }) async {
    if (!showDisclosure) {
      await app.requestOverlayPermission();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Allow call-style overlay'),
        content: const Text(
          'When Echo detects sustained drift, it can display a phone-call-style check-in modal over the current app so you can explain why you switched.\n\n'
          '• If an excuse is rejected, closing the modal requires 3 consecutive taps on the small × button.\n'
          '• Emergency stop is always available.\n'
          '• If you leave this off, Echo falls back to a standard notification.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await app.requestOverlayPermission();
    }
  }
}

class _BackendSettingsCard extends StatefulWidget {
  const _BackendSettingsCard({required this.app, required this.isAndroid});

  final AppController app;
  final bool isAndroid;

  @override
  State<_BackendSettingsCard> createState() => _BackendSettingsCardState();
}

class _BackendSettingsCardState extends State<_BackendSettingsCard> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.app.settings.backendBaseUrl,
    );
  }

  @override
  void didUpdateWidget(covariant _BackendSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final persisted = widget.app.settings.backendBaseUrl;
    if (_urlController.text != persisted && !FocusScope.of(context).hasFocus) {
      _urlController.text = persisted;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Echo backend (Express + Sarvam)',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            widget.isAndroid
                ? 'Default is https://backend-echo-2z00.onrender.com (HTTPS required in release builds). For local dev on the emulator use http://10.0.2.2:8787. Note: Render free tier can take ~30–50s to wake on first request.'
                : 'Default is https://backend-echo-2z00.onrender.com (use http://127.0.0.1:8787 for a local server). Sarvam API keys stay strictly on the server. Note: Render free tier can take ~30–50s to wake on first request.',
            style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: app.settings.useLiveBackend,
            onChanged: app.updateUseLiveBackend,
            title: const Text('Use live Echo backend'),
            subtitle: const Text(
              'When off, Echo uses local mock classifiers and excuse replies. Errors always fail open.',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Backend base URL',
              hintText: 'https://backend-echo-2z00.onrender.com',
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: app.checkingBackend
                ? null
                : () async {
                    final saved = await app.updateBackendBaseUrl(
                      _urlController.text,
                    );
                    if (saved) {
                      await app.checkBackendConnection();
                    }
                  },
            icon: const Icon(Icons.network_check_rounded, size: 18),
            label: Text(
              app.checkingBackend ? 'Checking…' : 'Save & test connection',
            ),
          ),
          if (app.backendError != null) ...[
            const SizedBox(height: 10),
            Text(
              app.backendError!,
              style: textTheme.bodySmall?.copyWith(
                color: EchoPalette.coralText,
              ),
            ),
          ],
          if (app.backendHealth != null) ...[
            const SizedBox(height: 10),
            Text(
              app.backendHealth!.isReady
                  ? 'Backend reachable and Sarvam key is configured.'
                  : 'Backend reachable, but SARVAM_API_KEY is not configured yet.',
              style: textTheme.bodySmall?.copyWith(
                color: app.backendHealth!.isReady
                    ? EchoPalette.aquaText
                    : EchoPalette.accentText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountSyncCard extends StatefulWidget {
  const _AccountSyncCard({required this.app});

  final AppController app;

  @override
  State<_AccountSyncCard> createState() => _AccountSyncCardState();
}

class _AccountSyncCardState extends State<_AccountSyncCard> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  bool _createMode = false;
  bool _obscurePassword = true;
  bool _reauthOpen = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final app = widget.app;
    if (app.sessionController.state.isActive || app.authBusy) return;
    final ok = _createMode
        ? await app.signUpAccount(
            email: _emailController.text,
            password: _passwordController.text,
            displayName: _nameController.text.trim(),
          )
        : await app.signInAccount(
            email: _emailController.text,
            password: _passwordController.text,
          );
    if (mounted &&
        (ok || (app.authError == null && app.syncMessage != null))) {
      _passwordController.clear();
      if (ok) setState(() => _reauthOpen = false);
    }
  }

  Future<void> _submitReauth() async {
    final app = widget.app;
    final email = app.authUser?.email ?? '';
    if (email.isEmpty || app.sessionController.state.isActive || app.authBusy) {
      return;
    }
    final ok = await app.signInAccount(
      email: email,
      password: _passwordController.text,
    );
    if (ok && mounted) {
      _passwordController.clear();
      setState(() => _reauthOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final textTheme = Theme.of(context).textTheme;
    final sessionActive = app.sessionController.state.isActive;
    final signedIn = app.isSignedIn;
    final displayName = app.authUser?.displayName?.trim();
    final syncMsg = app.syncMessage;
    final syncStatus = app.syncStatus;
    final (badgeLabel, badgeIcon, badgeTone) = switch (syncStatus) {
      EchoSyncStatus.synced => (
        'Synced',
        Icons.cloud_done_outlined,
        StatusTone.aqua,
      ),
      EchoSyncStatus.syncing => (
        'Syncing…',
        Icons.sync_rounded,
        StatusTone.sky,
      ),
      EchoSyncStatus.offline => (
        'Offline',
        Icons.cloud_off_outlined,
        StatusTone.coral,
      ),
      EchoSyncStatus.authPaused => (
        'Auth paused',
        Icons.lock_clock_outlined,
        StatusTone.coral,
      ),
      EchoSyncStatus.local => (
        'Local only',
        Icons.cloud_off_outlined,
        StatusTone.muted,
      ),
    };
    final syncWarning =
        syncStatus == EchoSyncStatus.authPaused ||
        syncStatus == EchoSyncStatus.offline;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Account & cross-device sync',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: badgeLabel,
                icon: badgeIcon,
                tone: badgeTone,
                showDot: syncStatus == EchoSyncStatus.synced,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Optional Supabase account via your backend base URL (used even when live AI mode is off). Works offline when signed out; active sessions cannot switch between synced and offline.',
            style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
          ),
          const SizedBox(height: 12),
          if (signedIn) ...[
            Text(
              displayName != null && displayName.isNotEmpty
                  ? '$displayName · ${app.authUser!.email}'
                  : app.authUser!.email,
              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Device ID: ${app.deviceId} · Rev ${app.syncRevision}',
              style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
            ),
            if (syncMsg != null) ...[
              const SizedBox(height: 4),
              Text(
                syncMsg,
                style: textTheme.bodySmall?.copyWith(
                  color: syncWarning
                      ? EchoPalette.coralText
                      : EchoPalette.ink60,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (app.isSyncAuthPaused && !sessionActive)
                  FilledButton.icon(
                    onPressed: app.authBusy
                        ? null
                        : () {
                            app.clearAuthMessages();
                            setState(() => _reauthOpen = !_reauthOpen);
                          },
                    icon: const Icon(Icons.login_rounded, size: 17),
                    label: Text(_reauthOpen ? 'Cancel' : 'Sign in again'),
                  ),
                OutlinedButton.icon(
                  onPressed: app.syncInFlight
                      ? null
                      : () => app.pullSyncState(forceFull: true),
                  icon: app.syncInFlight
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 17),
                  label: Text(app.syncInFlight ? 'Syncing…' : 'Sync now'),
                ),
                OutlinedButton.icon(
                  onPressed: sessionActive || app.authBusy
                      ? null
                      : app.signOutAccount,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EchoPalette.coralText,
                    backgroundColor: EchoPalette.coralSoft,
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: const Text('Sign out'),
                ),
              ],
            ),
            if (app.isSyncAuthPaused && sessionActive) ...[
              const SizedBox(height: 8),
              Text(
                'End the active session to sign in again and resume sync.',
                style: textTheme.bodySmall?.copyWith(
                  color: EchoPalette.coralText,
                ),
              ),
            ] else if (app.isSyncAuthPaused && _reauthOpen) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                enabled: !app.authBusy,
                obscureText: _obscurePassword,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => unawaited(_submitReauth()),
                decoration: InputDecoration(
                  labelText: 'Password for ${app.authUser!.email}',
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: app.authBusy
                    ? null
                    : () => unawaited(_submitReauth()),
                icon: const Icon(Icons.login_rounded, size: 17),
                label: Text(
                  app.authBusy ? 'Please wait…' : 'Confirm sign in',
                ),
              ),
            ],
          ] else ...[
            AutofillGroup(
              child: Column(
                children: [
                  if (_createMode) ...[
                    TextField(
                      controller: _nameController,
                      enabled: !sessionActive && !app.authBusy,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Display name (optional)',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _emailController,
                    enabled: !sessionActive && !app.authBusy,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passwordController,
                    enabled: !sessionActive && !app.authBusy,
                    obscureText: _obscurePassword,
                    autofillHints: [
                      _createMode
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => unawaited(_submitAuth()),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Show password'
                            : 'Hide password',
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: sessionActive || app.authBusy
                      ? null
                      : () => unawaited(_submitAuth()),
                  icon: Icon(
                    _createMode
                        ? Icons.person_add_outlined
                        : Icons.login_rounded,
                    size: 17,
                  ),
                  label: Text(
                    app.authBusy
                        ? 'Please wait…'
                        : (_createMode ? 'Create account' : 'Sign in'),
                  ),
                ),
                TextButton(
                  onPressed: sessionActive || app.authBusy
                      ? null
                      : () {
                          app.clearAuthMessages();
                          setState(() => _createMode = !_createMode);
                        },
                  child: Text(
                    _createMode ? 'Have an account?' : 'Create account',
                  ),
                ),
              ],
            ),
          ],
          if (sessionActive) ...[
            const SizedBox(height: 8),
            Text(
              'End the active focus session before switching sync mode or account.',
              style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
            ),
          ],
          if (app.authError != null) ...[
            const SizedBox(height: 8),
            Text(
              app.authError!,
              style: textTheme.bodySmall?.copyWith(
                color: EchoPalette.coralText,
              ),
            ),
          ] else if (!signedIn && app.syncMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              app.syncMessage!,
              style: textTheme.bodySmall?.copyWith(color: EchoPalette.aquaText),
            ),
          ],
        ],
      ),
    );
  }
}

class _WindowsBridgeCard extends StatelessWidget {
  const _WindowsBridgeCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final connected = app.isWindowsExtensionConnected;
    final url = app.windowsBridgeUrl ?? 'http://127.0.0.1:45678';
    final token = app.windowsBridgeToken ?? '';

    return SectionCard(
      tone: connected ? SectionCardTone.aqua : SectionCardTone.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Chrome extension bridge (loopback only)',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              StatusPill(
                label: connected ? 'Connected' : 'Waiting',
                icon: connected ? Icons.link_rounded : Icons.link_off_rounded,
                tone: connected ? StatusTone.aqua : StatusTone.muted,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Open the Echo Chrome extension → Bridge → enable Companion Bridge mode, paste this pairing token, and click Save & test. Bound to 127.0.0.1 only.',
            style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0x59020A12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  'URL: $url',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: EchoPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  'Token: $token',
                  style: textTheme.bodySmall?.copyWith(
                    fontFamily: EchoPalette.monoFallback,
                    color: EchoPalette.accentText,
                  ),
                ),
              ],
            ),
          ),
          if (app.windowsBridgeError != null) ...[
            const SizedBox(height: 8),
            Text(
              app.windowsBridgeError!,
              style: textTheme.bodySmall?.copyWith(
                color: EchoPalette.coralText,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: token));
                },
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy token'),
              ),
              OutlinedButton.icon(
                onPressed: () => app.refreshPermissionStatus(),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Refresh status'),
              ),
              OutlinedButton.icon(
                onPressed: () => app.rotateWindowsBridgeToken(),
                icon: const Icon(Icons.key_rounded, size: 17),
                label: const Text('Rotate token'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProtectedAppsCard extends StatelessWidget {
  const _ProtectedAppsCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final requests = app.settings.protectedAppRequests;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Protected apps (request-driven)',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openRequestDialog(context),
                icon: const Icon(Icons.add_moderator_outlined, size: 17),
                label: const Text('Request'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'System essentials stay excluded automatically. Additional apps require a short reason and review — social or entertainment apps cannot be silently whitelisted, and requests cannot be approved mid-session.',
            style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final essential in app.builtInProtectedApps)
                Chip(
                  avatar: const Icon(
                    Icons.shield_outlined,
                    size: 15,
                    color: EchoPalette.aquaText,
                  ),
                  label: Text(essential.displayName),
                ),
            ],
          ),
          if (requests.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(),
            for (final req in requests) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.displayName,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (req.decisionNote != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              req.decisionNote!,
                              style: textTheme.bodySmall?.copyWith(
                                color: EchoPalette.ink60,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(
                      label: req.status.displayLabel,
                      icon: switch (req.status) {
                        ProtectedAppStatus.approved =>
                          Icons.check_circle_outline,
                        ProtectedAppStatus.pending =>
                          Icons.hourglass_top_rounded,
                        ProtectedAppStatus.rejected => Icons.block_outlined,
                      },
                      tone: switch (req.status) {
                        ProtectedAppStatus.approved => StatusTone.aqua,
                        ProtectedAppStatus.pending => StatusTone.muted,
                        ProtectedAppStatus.rejected => StatusTone.coral,
                      },
                      showDot: true,
                    ),
                    IconButton(
                      tooltip: 'Remove request',
                      onPressed: () =>
                          app.removeProtectedAppRequest(req.packageName),
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _openRequestDialog(BuildContext context) async {
    final installedApps = await app.loadInstalledApps();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _ProtectedAppRequestDialog(
        app: app,
        installedApps: installedApps,
      ),
    );
  }
}

class _ProtectedAppRequestDialog extends StatefulWidget {
  const _ProtectedAppRequestDialog({
    required this.app,
    required this.installedApps,
  });

  final AppController app;
  final List<InstalledAppInfo> installedApps;

  @override
  State<_ProtectedAppRequestDialog> createState() =>
      _ProtectedAppRequestDialogState();
}

class _ProtectedAppRequestDialogState
    extends State<_ProtectedAppRequestDialog> {
  final TextEditingController _packageController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  InstalledAppInfo? _selectedApp;
  String? _error;

  @override
  void dispose() {
    _packageController.dispose();
    _nameController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasPicker = widget.installedApps.isNotEmpty;
    return AlertDialog(
      title: const Text('Request app exclusion'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasPicker) ...[
                LayoutBuilder(
                  builder: (context, constraints) =>
                      DropdownMenu<InstalledAppInfo>(
                        width: constraints.maxWidth,
                        label: const Text('Select installed app'),
                        dropdownMenuEntries: [
                          for (final item in widget.installedApps)
                            DropdownMenuEntry(
                              value: item,
                              label: item.displayName,
                            ),
                        ],
                        onSelected: (value) {
                          setState(() {
                            _selectedApp = value;
                            _packageController.text = value?.packageName ?? '';
                            _nameController.text = value?.displayName ?? '';
                          });
                        },
                      ),
                ),
                const SizedBox(height: 12),
              ] else ...[
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'App name',
                    hintText: 'e.g. Banking App',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _packageController,
                  decoration: const InputDecoration(
                    labelText: 'Package identifier',
                    hintText: 'e.g. com.example.bank',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Why should this app be excluded?',
                  hintText:
                      'e.g. Needed for two-factor banking approvals during work.',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: EchoPalette.coralText,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final pkg = (_selectedApp?.packageName ?? _packageController.text)
                .trim();
            final name = (_selectedApp?.displayName ?? _nameController.text)
                .trim();
            if (pkg.isEmpty) {
              setState(() => _error = 'Choose or enter an app package.');
              return;
            }
            await widget.app.submitProtectedAppRequest(
              packageName: pkg,
              displayName: name.isEmpty ? pkg : name,
              reason: _reasonController.text,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Submit request'),
        ),
      ],
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({
    required this.title,
    required this.subtitle,
    required this.status,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final PermissionStatus status;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ok = status.allowsMonitoring;
    final lower = title.toLowerCase();
    final icon = lower.contains('mic')
        ? Icons.mic_none_rounded
        : lower.contains('notif')
        ? Icons.notifications_none_rounded
        : lower.contains('overlay')
        ? Icons.layers_outlined
        : lower.contains('backend')
        ? Icons.cloud_outlined
        : Icons.visibility_outlined;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EchoIconTile(
            icon: icon,
            tone: ok ? EchoTileTone.aqua : EchoTileTone.muted,
            size: 40,
            borderRadius: 12,
            iconSize: 19,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: EchoPalette.ink60,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusPill(
                label: status.displayLabel,
                icon: ok
                    ? Icons.check_circle_outline
                    : Icons.info_outline_rounded,
                tone: ok ? StatusTone.aqua : StatusTone.muted,
                showDot: true,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
