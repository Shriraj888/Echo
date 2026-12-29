import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/models/permission_status.dart';
import '../../../domain/models/protected_app_request.dart';
import '../../state/app_controller.dart';
import '../components/echo_dialog.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_status_badge.dart';
import '../theme/echo_windows_theme.dart';

/// Windows Settings & Privacy screen laid out as a responsive 2-column
/// bento grid (`E:\Echo\web`) with smoked-glass dialogs (`E:\Echo\extension`).
class WindowsSettingsScreen extends StatelessWidget {
  const WindowsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final monitor = deps.activityMonitor;
    final usageTitle = monitor.isSimulated
        ? 'Windows Chrome extension bridge (simulated)'
        : 'Windows Chrome extension bridge';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 8, 28, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Inspect monitoring readiness, Chrome extension pairing, protected apps, and local data retention.',
                style: EchoWindowsTypography.uiBody(
                  size: 13.5,
                  color: EchoWindowsColors.ink60,
                ),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth >= 860;
                  final leftCards = <Widget>[
                    _ReadinessBentoCard(
                      usageTitle: usageTitle,
                      app: app,
                      micSupported: deps.microphoneRecorder.isSupported,
                    ),
                    const SizedBox(height: 14),
                    _ProtectedAppsBentoCard(app: app),
                  ];
                  final rightCards = <Widget>[
                    if (app.windowsBridgeUrl != null) ...[
                      _WindowsBridgeBentoCard(app: app),
                      const SizedBox(height: 14),
                    ],
                    _BackendBentoCard(app: app),
                    const SizedBox(height: 14),
                    _AccountSyncBentoCard(app: app),
                    const SizedBox(height: 14),
                    _PrivacyBentoCard(app: app),
                    const SizedBox(height: 14),
                    const _AboutBentoCard(),
                  ];

                  if (!twoCol) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...leftCards,
                        const SizedBox(height: 14),
                        ...rightCards,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: leftCards,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rightCards,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadinessBentoCard extends StatelessWidget {
  const _ReadinessBentoCard({
    required this.usageTitle,
    required this.app,
    required this.micSupported,
  });

  final String usageTitle;
  final AppController app;
  final bool micSupported;

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monitoring & readiness',
            style: EchoWindowsTypography.uiTitle(size: 16),
          ),
          const SizedBox(height: 14),
          _ReadinessRow(
            title: usageTitle,
            subtitle:
                'Tracks foreground Windows apps (Win32) and Chrome tabs via the authenticated loopback bridge while active.',
            status: app.monitoringPermission,
            actionLabel: app.monitoringPermission.allowsMonitoring
                ? 'Refresh'
                : 'Grant',
            onAction: app.monitoringPermission.allowsMonitoring
                ? app.refreshPermissionStatus
                : app.requestMonitoringPermission,
          ),
          const Divider(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Microphone',
                      style: EchoWindowsTypography.uiTitle(size: 14),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      micSupported
                          ? 'Optional — toggle off to disable all microphone capture in Echo (typed fallback stays available). OS privacy settings also apply.'
                          : 'Unavailable on this device; typed explanations remain available.',
                      style: EchoWindowsTypography.uiBody(
                        size: 12.5,
                        color: EchoWindowsColors.ink60,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  EchoStatusBadge(
                    label: !micSupported
                        ? 'Unavailable'
                        : (!app.settings.microphoneEnabled
                              ? 'Off'
                              : app.micPermission.displayLabel),
                    tone:
                        micSupported &&
                            app.settings.microphoneEnabled &&
                            app.micPermission.allowsMonitoring
                        ? EchoBadgeTone.aqua
                        : EchoBadgeTone.muted,
                    compact: true,
                  ),
                  const SizedBox(height: 4),
                  Switch(
                    value:
                        micSupported &&
                        app.settings.microphoneEnabled &&
                        app.micPermission.allowsMonitoring,
                    onChanged: !micSupported
                        ? null
                        : app.updateMicrophoneEnabled,
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 22),
          _ReadinessRow(
            title: 'Notifications',
            subtitle:
                'Displays active-session indicators and fallback check-in alerts.',
            status: app.notificationPermission,
            actionLabel: app.notificationPermission == PermissionStatus.denied
                ? 'Allow'
                : (app.notificationPermission == PermissionStatus.notRequired
                      ? null
                      : 'Refresh'),
            onAction: app.notificationPermission == PermissionStatus.denied
                ? app.requestNotificationPermission
                : (app.notificationPermission == PermissionStatus.notRequired
                      ? null
                      : app.refreshPermissionStatus),
          ),
          const Divider(height: 22),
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
            onAction: app.checkingBackend ? null : app.checkBackendConnection,
          ),
        ],
      ),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: EchoWindowsTypography.uiTitle(size: 14),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: EchoWindowsTypography.uiBody(
                  size: 12.5,
                  color: EchoWindowsColors.ink60,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            EchoStatusBadge(
              label: status.displayLabel,
              tone: ok ? EchoBadgeTone.aqua : EchoBadgeTone.muted,
              compact: true,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 6),
              EchoPillButton(
                label: actionLabel!,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _WindowsBridgeBentoCard extends StatelessWidget {
  const _WindowsBridgeBentoCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final connected = app.isWindowsExtensionConnected;
    final url = app.windowsBridgeUrl ?? 'http://127.0.0.1:45678';
    final token = app.windowsBridgeToken ?? '';

    return EchoGlassCard(
      variant: EchoCardVariant.glassAccent,
      radius: 22,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Chrome extension bridge',
                  style: EchoWindowsTypography.uiTitle(size: 16),
                ),
              ),
              EchoStatusBadge(
                label: connected ? 'Connected' : 'Waiting',
                tone: connected ? EchoBadgeTone.aqua : EchoBadgeTone.muted,
                showLiveDot: connected,
                pulse: connected,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Open the Echo Chrome extension → Bridge → enable Companion Bridge mode, paste this token, and click Save & test. Bound to 127.0.0.1 only.',
            style: EchoWindowsTypography.uiBody(
              size: 12.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EchoWindowsColors.surfaceInset,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EchoWindowsColors.ink12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LOOPBACK URL',
                  style: EchoWindowsTypography.uiLabel(
                    size: 10,
                    color: EchoWindowsColors.stone,
                  ).copyWith(letterSpacing: 0.6),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  url,
                  style: EchoWindowsTypography.monoText(
                    size: 12.5,
                    color: EchoWindowsColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'PAIRING TOKEN',
                  style: EchoWindowsTypography.uiLabel(
                    size: 10,
                    color: EchoWindowsColors.stone,
                  ).copyWith(letterSpacing: 0.6),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  token,
                  style: EchoWindowsTypography.monoText(
                    size: 11.5,
                    color: EchoWindowsColors.accentText,
                  ),
                ),
              ],
            ),
          ),
          if (app.windowsBridgeError != null) ...[
            const SizedBox(height: 8),
            Text(
              app.windowsBridgeError!,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.coralText,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              EchoPillButton(
                label: 'Copy token',
                icon: Icons.copy_rounded,
                variant: EchoButtonVariant.primary,
                compact: true,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: token));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pairing token copied to clipboard.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              EchoPillButton(
                label: 'Refresh status',
                icon: Icons.refresh_rounded,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: app.refreshPermissionStatus,
              ),
              EchoPillButton(
                label: 'Rotate token',
                icon: Icons.key_rounded,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: () async {
                  final ok = await showEchoConfirmDialog(
                    context,
                    title: 'Rotate pairing token?',
                    message:
                        'The Chrome extension will need the new pairing token to reconnect to Echo on Windows.',
                    confirmLabel: 'Rotate',
                  );
                  if (ok == true) {
                    await app.rotateWindowsBridgeToken();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BackendBentoCard extends StatefulWidget {
  const _BackendBentoCard({required this.app});

  final AppController app;

  @override
  State<_BackendBentoCard> createState() => _BackendBentoCardState();
}

class _BackendBentoCardState extends State<_BackendBentoCard> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.app.settings.backendBaseUrl,
    );
  }

  @override
  void didUpdateWidget(covariant _BackendBentoCard oldWidget) {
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
    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Echo backend (Express + Sarvam)',
            style: EchoWindowsTypography.uiTitle(size: 16),
          ),
          const SizedBox(height: 6),
          Text(
            'Default is https://backend-echo-2z00.onrender.com (use http://127.0.0.1:8787 locally). Sarvam API keys stay strictly on the server.',
            style: EchoWindowsTypography.uiBody(
              size: 12.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: app.settings.useLiveBackend,
            onChanged: app.updateUseLiveBackend,
            title: Text(
              'Use live Echo backend',
              style: EchoWindowsTypography.uiTitle(size: 14),
            ),
            subtitle: Text(
              'When off, Echo uses local mock classifiers and replies. Errors always fail open.',
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.ink60,
              ),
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
          const SizedBox(height: 12),
          EchoPillButton(
            label: app.checkingBackend
                ? 'Checking…'
                : 'Save & test connection',
            icon: Icons.network_check_rounded,
            variant: EchoButtonVariant.primary,
            loading: app.checkingBackend,
            compact: true,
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
          ),
          if (app.backendError != null) ...[
            const SizedBox(height: 8),
            Text(
              app.backendError!,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.coralText,
              ),
            ),
          ],
          if (app.backendHealth != null) ...[
            const SizedBox(height: 8),
            Text(
              app.backendHealth!.isReady
                  ? 'Backend reachable and Sarvam key is configured.'
                  : 'Backend reachable, but SARVAM_API_KEY is not configured yet.',
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: app.backendHealth!.isReady
                    ? EchoWindowsColors.aquaText
                    : EchoWindowsColors.coralText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountSyncBentoCard extends StatefulWidget {
  const _AccountSyncBentoCard({required this.app});

  final AppController app;

  @override
  State<_AccountSyncBentoCard> createState() => _AccountSyncBentoCardState();
}

class _AccountSyncBentoCardState extends State<_AccountSyncBentoCard> {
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
    final sessionActive = app.sessionController.state.isActive;
    final signedIn = app.isSignedIn;
    final displayName = app.authUser?.displayName?.trim();
    final syncMsg = app.syncMessage;
    final syncStatus = app.syncStatus;
    final (badgeLabel, badgeTone) = switch (syncStatus) {
      EchoSyncStatus.synced => ('Synced', EchoBadgeTone.aqua),
      EchoSyncStatus.syncing => ('Syncing…', EchoBadgeTone.cerulean),
      EchoSyncStatus.offline => ('Offline', EchoBadgeTone.coral),
      EchoSyncStatus.authPaused => ('Auth paused', EchoBadgeTone.coral),
      EchoSyncStatus.local => ('Local only', EchoBadgeTone.muted),
    };
    final syncWarning =
        syncStatus == EchoSyncStatus.authPaused ||
        syncStatus == EchoSyncStatus.offline;

    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Account & cross-device sync',
                  style: EchoWindowsTypography.uiTitle(size: 16),
                ),
              ),
              const SizedBox(width: 8),
              EchoStatusBadge(
                label: badgeLabel,
                tone: badgeTone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Optional Supabase account via your backend base URL (used even when live AI mode is off). Devices keep working offline when signed out; active sessions cannot switch between synced and offline.',
            style: EchoWindowsTypography.uiBody(
              size: 12.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
          const SizedBox(height: 12),
          if (signedIn) ...[
            Text(
              displayName != null && displayName.isNotEmpty
                  ? '$displayName · ${app.authUser!.email}'
                  : app.authUser!.email,
              style: EchoWindowsTypography.uiTitle(size: 13.5),
            ),
            const SizedBox(height: 4),
            Text(
              'Device ID: ${app.deviceId} · Rev ${app.syncRevision}',
              style: EchoWindowsTypography.uiLabel(
                size: 11.5,
                color: EchoWindowsColors.ink60,
              ),
            ),
            if (syncMsg != null) ...[
              const SizedBox(height: 4),
              Text(
                syncMsg,
                style: EchoWindowsTypography.uiLabel(
                  size: 11.5,
                  color: syncWarning
                      ? EchoWindowsColors.coralText
                      : EchoWindowsColors.ink60,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (app.isSyncAuthPaused && !sessionActive)
                  EchoPillButton(
                    label: _reauthOpen ? 'Cancel' : 'Sign in again',
                    icon: Icons.login_rounded,
                    variant: EchoButtonVariant.primary,
                    compact: true,
                    onPressed: app.authBusy
                        ? null
                        : () {
                            app.clearAuthMessages();
                            setState(() => _reauthOpen = !_reauthOpen);
                          },
                  ),
                EchoPillButton(
                  label: app.syncInFlight ? 'Syncing…' : 'Sync now',
                  icon: Icons.sync_rounded,
                  variant: EchoButtonVariant.ghost,
                  loading: app.syncInFlight,
                  compact: true,
                  onPressed: app.syncInFlight
                      ? null
                      : () => app.pullSyncState(forceFull: true),
                ),
                EchoPillButton(
                  label: 'Sign out',
                  icon: Icons.logout_rounded,
                  variant: EchoButtonVariant.coralSoft,
                  compact: true,
                  onPressed: sessionActive || app.authBusy
                      ? null
                      : app.signOutAccount,
                ),
              ],
            ),
            if (app.isSyncAuthPaused && sessionActive) ...[
              const SizedBox(height: 8),
              Text(
                'End the active session to sign in again and resume sync.',
                style: EchoWindowsTypography.uiLabel(
                  size: 11.5,
                  color: EchoWindowsColors.coralText,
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
              EchoPillButton(
                label: app.authBusy ? 'Please wait…' : 'Confirm sign in',
                icon: Icons.login_rounded,
                variant: EchoButtonVariant.primary,
                loading: app.authBusy,
                compact: true,
                onPressed: app.authBusy
                    ? null
                    : () => unawaited(_submitReauth()),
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
                EchoPillButton(
                  label: app.authBusy
                      ? 'Please wait…'
                      : (_createMode ? 'Create account' : 'Sign in'),
                  icon: _createMode
                      ? Icons.person_add_outlined
                      : Icons.login_rounded,
                  variant: EchoButtonVariant.primary,
                  loading: app.authBusy,
                  compact: true,
                  onPressed: sessionActive || app.authBusy
                      ? null
                      : () => unawaited(_submitAuth()),
                ),
                EchoPillButton(
                  label: _createMode ? 'Have an account?' : 'Create account',
                  variant: EchoButtonVariant.ghost,
                  compact: true,
                  onPressed: sessionActive || app.authBusy
                      ? null
                      : () {
                          app.clearAuthMessages();
                          setState(() => _createMode = !_createMode);
                        },
                ),
              ],
            ),
          ],
          if (sessionActive) ...[
            const SizedBox(height: 8),
            Text(
              'End the active focus session before switching sync mode or account.',
              style: EchoWindowsTypography.uiLabel(
                size: 11.5,
                color: EchoWindowsColors.ink60,
              ),
            ),
          ],
          if (app.authError != null) ...[
            const SizedBox(height: 8),
            Text(
              app.authError!,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.coralText,
              ),
            ),
          ] else if (!signedIn && app.syncMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              app.syncMessage!,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.aquaText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProtectedAppsBentoCard extends StatelessWidget {
  const _ProtectedAppsBentoCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final requests = app.settings.protectedAppRequests;
    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Protected apps',
                  style: EchoWindowsTypography.uiTitle(size: 16),
                ),
              ),
              EchoPillButton(
                label: 'Request',
                icon: Icons.add_moderator_outlined,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: () => _openRequestDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'System essentials stay excluded automatically. Additional apps require a reason and review — entertainment apps cannot be silently whitelisted.',
            style: EchoWindowsTypography.uiBody(
              size: 12.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final essential in app.builtInProtectedApps)
                EchoStatusBadge(
                  label: essential.displayName,
                  icon: Icons.shield_outlined,
                  tone: EchoBadgeTone.muted,
                  compact: true,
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
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.displayName,
                            style: EchoWindowsTypography.uiTitle(size: 13.5),
                          ),
                          if (req.decisionNote != null)
                            Text(
                              req.decisionNote!,
                              style: EchoWindowsTypography.uiLabel(
                                size: 11.5,
                                color: EchoWindowsColors.ink60,
                              ),
                            ),
                        ],
                      ),
                    ),
                    EchoStatusBadge(
                      label: req.status.displayLabel,
                      tone: switch (req.status) {
                        ProtectedAppStatus.approved => EchoBadgeTone.aqua,
                        ProtectedAppStatus.pending => EchoBadgeTone.muted,
                        ProtectedAppStatus.rejected => EchoBadgeTone.coral,
                      },
                      compact: true,
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Remove request',
                      onPressed: () =>
                          app.removeProtectedAppRequest(req.packageName),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: EchoWindowsColors.ink60,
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
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close dialog',
      barrierColor: const Color(0x8F020810),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: _ProtectedAppDialogBody(
              app: app,
              installedApps: installedApps,
            ),
          ),
        );
      },
    );
  }
}

class _ProtectedAppDialogBody extends StatefulWidget {
  const _ProtectedAppDialogBody({
    required this.app,
    required this.installedApps,
  });

  final AppController app;
  final List<InstalledAppInfo> installedApps;

  @override
  State<_ProtectedAppDialogBody> createState() =>
      _ProtectedAppDialogBodyState();
}

class _ProtectedAppDialogBodyState extends State<_ProtectedAppDialogBody> {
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
    return EchoDialogFrame(
      title: 'Request app exclusion',
      actions: [
        EchoPillButton(
          label: 'Cancel',
          variant: EchoButtonVariant.ghost,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        EchoPillButton(
          label: 'Submit request',
          variant: EchoButtonVariant.primary,
          compact: true,
          onPressed: () async {
            final pkg = (_selectedApp?.packageName ?? _packageController.text)
                .trim();
            final name = (_selectedApp?.displayName ?? _nameController.text)
                .trim();
            if (pkg.isEmpty) {
              setState(() => _error = 'Choose or enter an app identifier.');
              return;
            }
            await widget.app.submitProtectedAppRequest(
              packageName: pkg,
              displayName: name.isEmpty ? pkg : name,
              reason: _reasonController.text,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ],
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasPicker)
              DropdownMenu<InstalledAppInfo>(
                expandedInsets: EdgeInsets.zero,
                label: const Text('Select running app'),
              dropdownMenuEntries: [
                for (final item in widget.installedApps)
                  DropdownMenuEntry(value: item, label: item.displayName),
              ],
              onSelected: (value) {
                setState(() {
                  _selectedApp = value;
                  _packageController.text = value?.packageName ?? '';
                  _nameController.text = value?.displayName ?? '';
                });
              },
            )
          else ...[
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
                labelText: 'Executable or identifier',
                hintText: 'e.g. banking.exe',
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Why should this app be excluded?',
              hintText: 'e.g. Needed for two-factor approvals during work.',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.coralText,
              ),
            ),
          ],
        ],
        ),
      ),
    );
  }
}

class _PrivacyBentoCard extends StatelessWidget {
  const _PrivacyBentoCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Privacy & local data',
            style: EchoWindowsTypography.uiTitle(size: 16),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: app.settings.retainHistory,
            onChanged: app.updateRetainHistory,
            title: Text(
              'Keep session recaps locally',
              style: EchoWindowsTypography.uiTitle(size: 14),
            ),
            subtitle: Text(
              'Preferences and recaps stay on this PC. No raw audio or API keys are stored.',
              style: EchoWindowsTypography.uiLabel(
                size: 12,
                color: EchoWindowsColors.ink60,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              EchoPillButton(
                label: 'Clear session history',
                icon: Icons.history_toggle_off_rounded,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: () async {
                  final ok = await showEchoConfirmDialog(
                    context,
                    title: 'Clear session history?',
                    message:
                        'All saved session recaps on this device will be deleted.',
                    confirmLabel: 'Clear',
                    destructive: true,
                  );
                  if (ok == true) await app.clearHistory();
                },
              ),
              EchoPillButton(
                label: 'Reset local data',
                icon: Icons.delete_forever_outlined,
                variant: EchoButtonVariant.coralSoft,
                compact: true,
                onPressed: () async {
                  final ok = await showEchoConfirmDialog(
                    context,
                    title: 'Reset all local data?',
                    message:
                        'This stops any active session, removes all history, and resets preferences to defaults.',
                    confirmLabel: 'Reset data',
                    destructive: true,
                  );
                  if (ok == true) await app.clearAllLocalData();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutBentoCard extends StatelessWidget {
  const _AboutBentoCard();

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.bentoInset,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About Echo',
            style: EchoWindowsTypography.uiTitle(size: 14.5),
          ),
          const SizedBox(height: 6),
          Text(
            'Version 0.1.0+1 — Windows desktop companion UI.\nSarvam API keys remain strictly server-side on the Express backend.',
            style: EchoWindowsTypography.uiBody(
              size: 12.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
        ],
      ),
    );
  }
}
