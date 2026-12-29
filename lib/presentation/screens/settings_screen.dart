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

  static const Color _cardGlass = Color(0xB804101B);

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
              : 'App usage access')
        : (monitor.isSimulated
              ? 'Windows Chrome extension bridge (simulated)'
              : 'Browser extension bridge');
    final coreReady =
        app.monitoringPermission.allowsMonitoring &&
        app.notificationPermission.allowsMonitoring;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 28 : 12,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        Text(
          'Settings',
          style: EchoText.serif(
            context,
            fontSize: isWide ? 34 : 28,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Preferences, permissions, and your Echo data.',
          style: textTheme.bodyLarge?.copyWith(color: EchoPalette.ink60),
        ),
        const SizedBox(height: 16),
        EchoListRowCard(
          icon: coreReady
              ? Icons.verified_user_outlined
              : Icons.shield_outlined,
          title: coreReady ? 'Ready to focus' : 'Permissions needed',
          subtitle: coreReady
              ? 'Focus monitoring and check-in alerts are active.'
              : 'Enable app usage access and notifications below.',
          tone: coreReady ? EchoTileTone.aqua : EchoTileTone.sky,
          highlighted: true,
          showChevron: false,
          trailing: StatusPill(
            label: coreReady ? 'Ready' : 'Setup',
            icon: coreReady
                ? Icons.check_circle_outline
                : Icons.info_outline_rounded,
            tone: coreReady ? StatusTone.aqua : StatusTone.sky,
            showDot: true,
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          color: _cardGlass,
          borderRadius: 22,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Focus preferences',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Default session length',
                style: textTheme.bodyMedium?.copyWith(
                  color: EchoPalette.ink90,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mins in deps.defaults.durationPresetsMinutes)
                    ChoiceChip(
                      label: Text('${mins}m'),
                      selected: app.settings.defaultDurationMinutes == mins,
                      onSelected: (_) => app.updateDefaultDuration(mins),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => app.selectDestination(EchoDestination.voice),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      const EchoIconTile(
                        icon: Icons.record_voice_over_outlined,
                        tone: EchoTileTone.sky,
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
                              'Voice & language',
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${app.settings.voiceProfile.displayName} · ${app.settings.languageMode.displayName}',
                              style: textTheme.bodySmall?.copyWith(
                                color: EchoPalette.ink60,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: EchoPalette.ink60,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          color: _cardGlass,
          borderRadius: 22,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Permissions',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _ReadinessRow(
                title: usageTitle,
                subtitle: isAndroid
                    ? 'Checks which app is open only while a focus session is active.'
                    : 'Tracks foreground apps and browser tabs while a focus session is active.',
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
                    'Shows your active focus timer and check-in alerts.',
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
                      : 'Display over other apps',
                  subtitle:
                      'Lets check-in prompts appear over distracting apps.',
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
            ],
          ),
        ),
        const SizedBox(height: 16),
        _ProtectedAppsCard(app: app),
        const SizedBox(height: 16),
        SectionCard(
          color: _cardGlass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy & data',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: app.settings.retainHistory,
                onChanged: app.updateRetainHistory,
                title: const Text('Keep session recaps'),
                subtitle: const Text(
                  'Save completed focus history locally on this device.',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _confirmAction(
                      context,
                      title: 'Clear session history?',
                      body:
                          'All saved focus recaps will be removed from this device.',
                      confirmLabel: 'Clear history',
                      onConfirm: app.clearHistory,
                    ),
                    icon: const Icon(Icons.history_toggle_off_rounded, size: 17),
                    label: const Text('Clear session history'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _confirmAction(
                      context,
                      title: 'Reset app data?',
                      body:
                          'This ends any active session and clears your preferences, excluded app requests, and focus history.',
                      confirmLabel: 'Reset data',
                      destructive: true,
                      onConfirm: app.clearAllLocalData,
                    ),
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
          color: _cardGlass,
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
                'Version 0.1.0\n'
                'Your voice samples stay in memory during upload, and check-ins fail open if you are offline.',
                style: textTheme.bodyMedium?.copyWith(
                  color: EchoPalette.ink60,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _DeveloperModeCard(app: app, isAndroid: isAndroid),
      ],
    );
  }

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: EchoPalette.coralSolid,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onConfirm();
    }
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
          'Echo uses Android Usage Access only while you run a focus session to see which app is in the foreground.\n\n'
          '• Does not read screen contents, browser URLs, messages, or passwords.\n'
          '• Shows a visible ongoing notification whenever active.\n'
          '• Can be turned off anytime in Android Settings.',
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
        title: const Text('Allow display over other apps'),
        content: const Text(
          'When Echo detects sustained drift, it shows a call-style check-in over the current app so you can explain why you switched.\n\n'
          '• Emergency stop is always available.\n'
          '• If you leave this off, Echo falls back to a notification.',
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

class _DeveloperModeCard extends StatefulWidget {
  const _DeveloperModeCard({required this.app, required this.isAndroid});

  final AppController app;
  final bool isAndroid;

  @override
  State<_DeveloperModeCard> createState() => _DeveloperModeCardState();
}

class _DeveloperModeCardState extends State<_DeveloperModeCard> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.app.settings.backendBaseUrl,
    );
  }

  @override
  void didUpdateWidget(covariant _DeveloperModeCard oldWidget) {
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
    final devEnabled = app.settings.developerMode;

    return SectionCard(
      color: SettingsScreen._cardGlass,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: devEnabled,
            onChanged: app.updateDeveloperMode,
            title: const Text('Developer mode'),
            subtitle: const Text(
              'Server URL, mock mode, and connection diagnostics.',
            ),
          ),
          if (devEnabled) ...[
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Echo backend',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isAndroid
                            ? 'Default: https://backend-echo-2z00.onrender.com (emulator: http://10.0.2.2:8787). Render free tier may take ~30–50s to wake.'
                            : 'Default: https://backend-echo-2z00.onrender.com (local: http://127.0.0.1:8787).',
                        style: textTheme.bodySmall?.copyWith(
                          color: EchoPalette.ink60,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: !app.settings.useLiveBackend
                      ? 'Mock'
                      : (app.backendHealth?.isReady == true
                            ? 'Connected'
                            : 'Offline'),
                  icon: Icons.circle,
                  tone: !app.settings.useLiveBackend
                      ? StatusTone.muted
                      : (app.backendHealth?.isReady == true
                            ? StatusTone.aqua
                            : StatusTone.coral),
                  showDot: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: app.settings.useLiveBackend,
              onChanged: (enabled) async {
                if (enabled &&
                    _urlController.text.trim() != app.settings.backendBaseUrl) {
                  final saved = await app.updateBackendBaseUrl(
                    _urlController.text,
                  );
                  if (!saved) return;
                }
                await app.updateUseLiveBackend(enabled);
              },
              title: const Text('Use live Echo backend'),
              subtitle: const Text(
                'When off, Echo uses local mock classifiers and excuse replies.',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Backend base URL',
                hintText: 'https://backend-echo-2z00.onrender.com',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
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
                    app.checkingBackend
                        ? 'Checking…'
                        : 'Save & test connection',
                  ),
                ),
                if (app.settings.backendBaseUrl !=
                    'https://backend-echo-2z00.onrender.com')
                  TextButton(
                    onPressed: app.checkingBackend
                        ? null
                        : () async {
                            const liveUrl =
                                'https://backend-echo-2z00.onrender.com';
                            _urlController.text = liveUrl;
                            final saved = await app.updateBackendBaseUrl(
                              liveUrl,
                            );
                            if (saved) {
                              await app.checkBackendConnection();
                            }
                          },
                    child: const Text('Use live Render URL'),
                  ),
              ],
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
            if (!widget.isAndroid && app.windowsBridgeUrl != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 10),
              _WindowsBridgePanel(app: app),
            ],
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            _AccountSyncPanel(app: app),
          ],
        ],
      ),
    );
  }
}

class _AccountSyncPanel extends StatefulWidget {
  const _AccountSyncPanel({required this.app});

  final AppController app;

  @override
  State<_AccountSyncPanel> createState() => _AccountSyncPanelState();
}

class _AccountSyncPanelState extends State<_AccountSyncPanel> {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Account & cross-device sync',
                style: textTheme.titleSmall?.copyWith(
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
    );
  }
}

class _WindowsBridgePanel extends StatelessWidget {
  const _WindowsBridgePanel({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final connected = app.isWindowsExtensionConnected;
    final url = app.windowsBridgeUrl ?? 'http://127.0.0.1:45678';
    final token = app.windowsBridgeToken ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Chrome extension bridge (loopback only)',
                style: textTheme.titleSmall?.copyWith(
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
          'Open the Echo Chrome extension → Bridge → enable Companion Bridge mode, paste this pairing token, and click Save & test.',
          style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
        ),
        const SizedBox(height: 10),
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
        const SizedBox(height: 12),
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
    );
  }
}

class _ProtectedAppsCard extends StatefulWidget {
  const _ProtectedAppsCard({required this.app});

  final AppController app;

  @override
  State<_ProtectedAppsCard> createState() => _ProtectedAppsCardState();
}

class _ProtectedAppsCardState extends State<_ProtectedAppsCard> {
  bool _loadingApps = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final textTheme = Theme.of(context).textTheme;
    final requests = app.settings.protectedAppRequests;

    return SectionCard(
      color: SettingsScreen._cardGlass,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Excluded apps',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _loadingApps ? null : () => _openRequestDialog(context),
                icon: _loadingApps
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_rounded, size: 18),
                label: Text(_loadingApps ? 'Loading…' : 'Add'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Always excluded for safety and calls. Request exclusions for work or utility apps.',
            style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final essential in app.builtInProtectedApps)
                EchoMetaChip(
                  icon: Icons.shield_outlined,
                  label: essential.displayName,
                  tone: EchoTileTone.aqua,
                ),
            ],
          ),
          if (requests.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(),
            for (var i = 0; i < requests.length; i++) ...[
              _ExcludedAppRequestRow(
                request: requests[i],
                onRemove: () =>
                    app.removeProtectedAppRequest(requests[i].packageName),
              ),
              if (i < requests.length - 1) const Divider(),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _openRequestDialog(BuildContext context) async {
    setState(() => _loadingApps = true);
    try {
      final installedApps = await widget.app.loadInstalledApps();
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => _ProtectedAppRequestDialog(
          app: widget.app,
          installedApps: installedApps,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingApps = false);
      }
    }
  }
}

class _ExcludedAppRequestRow extends StatelessWidget {
  const _ExcludedAppRequestRow({
    required this.request,
    required this.onRemove,
  });

  final ProtectedAppRequest request;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusIcon = switch (request.status) {
      ProtectedAppStatus.approved => Icons.check_circle_outline,
      ProtectedAppStatus.pending => Icons.hourglass_top_rounded,
      ProtectedAppStatus.rejected => Icons.block_outlined,
    };
    final statusTone = switch (request.status) {
      ProtectedAppStatus.approved => StatusTone.aqua,
      ProtectedAppStatus.pending => StatusTone.muted,
      ProtectedAppStatus.rejected => StatusTone.coral,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request.displayName,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: request.status.displayLabel,
                icon: statusIcon,
                tone: statusTone,
                showDot: true,
              ),
              IconButton(
                tooltip: 'Remove exclusion',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: EchoPalette.ink60,
                ),
              ),
            ],
          ),
          if (request.decisionNote != null) ...[
            const SizedBox(height: 2),
            Text(
              request.decisionNote!,
              style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
            ),
          ],
        ],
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
    final builtInPkgs = widget.app.builtInProtectedApps
        .map((e) => e.packageName.toLowerCase())
        .toSet();
    final selectableApps = [
      for (final item in widget.installedApps)
        if (!builtInPkgs.contains(item.packageName.toLowerCase())) item,
    ];
    final hasPicker = selectableApps.isNotEmpty;

    return AlertDialog(
      title: const Text('Exclude an app'),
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
                        menuHeight: 260,
                        enableFilter: true,
                        requestFocusOnTap: true,
                        label: const Text('Search installed apps'),
                        dropdownMenuEntries: [
                          for (final item in selectableApps)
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
                            _error = null;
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
                  helperText: 'At least 10 characters.',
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
            final reason = _reasonController.text.trim();
            if (pkg.isEmpty) {
              setState(() => _error = 'Choose or enter an app.');
              return;
            }
            if (reason.length < 10) {
              setState(
                () => _error = 'Please add a brief reason (10+ characters).',
              );
              return;
            }
            await widget.app.submitProtectedAppRequest(
              packageName: pkg,
              displayName: name.isEmpty ? pkg : name,
              reason: reason,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Submit'),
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
        : Icons.visibility_outlined;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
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
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(
                      label: status.displayLabel,
                      icon: ok
                          ? Icons.check_circle_outline
                          : Icons.info_outline_rounded,
                      tone: ok ? StatusTone.aqua : StatusTone.muted,
                      showDot: true,
                    ),
                    if (actionLabel != null && onAction != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        onPressed: onAction,
                        child: Text(actionLabel!),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
