import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../state/app_controller.dart';
import '../widgets/echo_background.dart';
import '../widgets/echo_logo.dart';
import '../widgets/echo_ui_parts.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';

/// Shared sync-status presentation metadata for badges in Settings and Auth.
(String label, IconData icon, StatusTone tone) echoSyncStatusMeta(
  EchoSyncStatus status,
) {
  return switch (status) {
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
}

/// Pushes the atmospheric Echo Account & Cloud Sync screen.
Future<void> openEchoAuthScreen(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
  );
}

/// Dedicated Sign In / Create Account / Sync management screen styled to match
/// Echo's atmospheric horizon backdrop and smoked-glass Android surfaces.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const Color _cardGlass = Color(0xB804101B);

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _createMode = false;
  bool _obscurePassword = true;
  String? _validationError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateForm({required bool requireMinLength}) {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final atIndex = email.indexOf('@');
    final dotAfterAt = atIndex > 0 ? email.indexOf('.', atIndex + 2) : -1;
    if (email.isEmpty ||
        atIndex <= 0 ||
        dotAfterAt < 0 ||
        dotAfterAt >= email.length - 1) {
      return 'Enter a valid email address.';
    }
    if (password.isEmpty) {
      return 'Enter your password.';
    }
    if (requireMinLength && password.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  Future<void> _submitSignedOutAuth(AppController app) async {
    if (app.sessionController.state.isActive || app.authBusy) return;
    final validation = _validateForm(requireMinLength: _createMode);
    if (validation != null) {
      setState(() => _validationError = validation);
      return;
    }
    setState(() => _validationError = null);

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
    }
  }

  Future<void> _submitReauth(AppController app) async {
    final email = app.authUser?.email ?? '';
    if (email.isEmpty || app.sessionController.state.isActive || app.authBusy) {
      return;
    }
    if (_passwordController.text.isEmpty) {
      setState(() => _validationError = 'Enter your password to resume sync.');
      return;
    }
    setState(() => _validationError = null);

    final ok = await app.signInAccount(
      email: email,
      password: _passwordController.text,
    );
    if (ok && mounted) {
      _passwordController.clear();
    }
  }

  void _switchMode(AppController app, bool createMode) {
    if (_createMode == createMode || app.authBusy) return;
    app.clearAuthMessages();
    setState(() {
      _createMode = createMode;
      _validationError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final sessionController = deps.sessionController;

    return ListenableBuilder(
      listenable: Listenable.merge([app, sessionController]),
      builder: (context, _) {
        final signedIn = app.isSignedIn;
        final sessionActive = sessionController.state.isActive;
        final syncStatus = app.syncStatus;
        final (badgeLabel, badgeIcon, badgeTone) = echoSyncStatusMeta(
          syncStatus,
        );
        final hasError = _validationError != null || app.authError != null;
        final isWarning =
            hasError ||
            syncStatus == EchoSyncStatus.authPaused ||
            syncStatus == EchoSyncStatus.offline;

        final mood = isWarning
            ? EchoMood.coral
            : (signedIn && syncStatus == EchoSyncStatus.synced
                  ? EchoMood.sea
                  : EchoMood.sky);
        final orbTone = isWarning
            ? SignalOrbTone.coral
            : (signedIn ? SignalOrbTone.aqua : SignalOrbTone.sky);
        final orbPhase = (app.authBusy || app.syncInFlight)
            ? SignalOrbPhase.thinking
            : SignalOrbPhase.listening;

        final displayName = app.authUser?.displayName?.trim();
        final heroTitle = signedIn
            ? (displayName != null && displayName.isNotEmpty
                  ? displayName
                  : 'Account active')
            : (_createMode ? 'Create account.' : 'Welcome back.');
        final heroSubtitle = signedIn
            ? app.authUser!.email
            : 'Sign in to use Echo and sync your voice, preferences, and history.';

        final isWide = MediaQuery.sizeOf(context).width >= 600;
        final isRootGate = !Navigator.canPop(context);

        return EchoHorizonBackground(
          mood: mood,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              automaticallyImplyLeading: !isRootGate,
              titleSpacing: isRootGate ? 16 : 4,
              title: isRootGate
                  ? const Row(
                      children: [
                        EchoLogoMark(size: 28),
                        SizedBox(width: 10),
                        Text(
                          'Echo',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: EchoPalette.ink,
                          ),
                        ),
                      ],
                    )
                  : const Text(
                      'Account',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: EchoPalette.ink,
                      ),
                    ),
              actions: [
                if (isRootGate)
                  IconButton(
                    tooltip: 'Server connection',
                    onPressed: () => _openServerDialog(context, app),
                    icon: const Icon(
                      Icons.dns_outlined,
                      size: 20,
                      color: EchoPalette.ink60,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: StatusPill(
                    label: badgeLabel,
                    icon: badgeIcon,
                    tone: badgeTone,
                    showDot: syncStatus == EchoSyncStatus.synced,
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    isWide ? 28 : 18,
                    8,
                    isWide ? 28 : 18,
                    32,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: EchoSignalOrb(
                            size: 86,
                            phase: orbPhase,
                            tone: orbTone,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          heroTitle,
                          textAlign: TextAlign.center,
                          style: EchoText.serif(
                            context,
                            fontSize: 32,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          heroSubtitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: EchoPalette.ink60,
                                height: 1.45,
                              ),
                        ),
                        const SizedBox(height: 22),
                        if (signedIn)
                          _SignedInCard(
                            app: app,
                            cardGlass: _cardGlass,
                            sessionActive: sessionActive,
                            syncStatus: syncStatus,
                            passwordController: _passwordController,
                            obscurePassword: _obscurePassword,
                            validationError: _validationError,
                            onToggleObscure: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            onClearValidation: () {
                              if (_validationError != null) {
                                setState(() => _validationError = null);
                              }
                            },
                            onSubmitReauth: () => unawaited(_submitReauth(app)),
                          )
                        else
                          _SignedOutCard(
                            app: app,
                            cardGlass: _cardGlass,
                            createMode: _createMode,
                            sessionActive: sessionActive,
                            obscurePassword: _obscurePassword,
                            nameController: _nameController,
                            emailController: _emailController,
                            passwordController: _passwordController,
                            validationError: _validationError,
                            onModeChanged: (create) => _switchMode(app, create),
                            onToggleObscure: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            onClearValidation: () {
                              if (_validationError != null) {
                                setState(() => _validationError = null);
                              }
                            },
                            onSubmit: () =>
                                unawaited(_submitSignedOutAuth(app)),
                          ),
                        const SizedBox(height: 16),
                        const Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            EchoMetaChip(
                              icon: Icons.cloud_done_outlined,
                              label: 'Cross-device sync',
                              tone: EchoTileTone.sky,
                            ),
                            EchoMetaChip(
                              icon: Icons.verified_user_outlined,
                              label: 'Voice & history backup',
                              tone: EchoTileTone.muted,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SignedOutCard extends StatelessWidget {
  const _SignedOutCard({
    required this.app,
    required this.cardGlass,
    required this.createMode,
    required this.sessionActive,
    required this.obscurePassword,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.validationError,
    required this.onModeChanged,
    required this.onToggleObscure,
    required this.onClearValidation,
    required this.onSubmit,
  });

  final AppController app;
  final Color cardGlass;
  final bool createMode;
  final bool sessionActive;
  final bool obscurePassword;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final String? validationError;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onClearValidation;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final errorText = validationError ?? app.authError;
    final infoText = errorText == null ? app.syncMessage : null;

    return SectionCard(
      color: cardGlass,
      borderRadius: 24,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: _AuthModeSwitch(
              createMode: createMode,
              enabled: !app.authBusy && !sessionActive,
              onChanged: onModeChanged,
            ),
          ),
          const SizedBox(height: 18),
          AutofillGroup(
            child: Column(
              children: [
                if (createMode) ...[
                  TextField(
                    controller: nameController,
                    enabled: !sessionActive && !app.authBusy,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Display name (optional)',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: emailController,
                  enabled: !sessionActive && !app.authBusy,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onClearValidation(),
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'you@example.com',
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 19),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  enabled: !sessionActive && !app.authBusy,
                  obscureText: obscurePassword,
                  autofillHints: [
                    createMode
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => onClearValidation(),
                  onSubmitted: (_) => onSubmit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    helperText: createMode ? 'At least 6 characters.' : null,
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      size: 19,
                    ),
                    suffixIcon: IconButton(
                      tooltip: obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                      ),
                      onPressed: onToggleObscure,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (sessionActive) ...[
            const SizedBox(height: 14),
            const _NoticeBanner(
              icon: Icons.timelapse_rounded,
              message:
                  'End the active focus session before signing in or switching accounts.',
              tone: EchoTileTone.sky,
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: 14),
            _NoticeBanner(
              icon: Icons.error_outline_rounded,
              message: errorText,
              tone: EchoTileTone.coral,
            ),
          ] else if (infoText != null && infoText.isNotEmpty) ...[
            const SizedBox(height: 14),
            _NoticeBanner(
              icon: Icons.mark_email_read_outlined,
              message: infoText,
              tone: EchoTileTone.aqua,
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: sessionActive || app.authBusy ? null : onSubmit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            child: app.authBusy
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: EchoPalette.btnInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        createMode ? 'Creating account…' : 'Signing in…',
                      ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        createMode
                            ? Icons.person_add_alt_1_outlined
                            : Icons.login_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(createMode ? 'Create account' : 'Sign in'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _SignedInCard extends StatelessWidget {
  const _SignedInCard({
    required this.app,
    required this.cardGlass,
    required this.sessionActive,
    required this.syncStatus,
    required this.passwordController,
    required this.obscurePassword,
    required this.validationError,
    required this.onToggleObscure,
    required this.onClearValidation,
    required this.onSubmitReauth,
  });

  final AppController app;
  final Color cardGlass;
  final bool sessionActive;
  final EchoSyncStatus syncStatus;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final String? validationError;
  final VoidCallback onToggleObscure;
  final VoidCallback onClearValidation;
  final VoidCallback onSubmitReauth;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final syncWarning =
        syncStatus == EchoSyncStatus.authPaused ||
        syncStatus == EchoSyncStatus.offline;
    final errorText = validationError ?? app.authError;

    return SectionCard(
      color: cardGlass,
      borderRadius: 24,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EchoIconTile(
                icon: syncWarning
                    ? Icons.cloud_off_outlined
                    : Icons.verified_user_outlined,
                tone: syncWarning ? EchoTileTone.coral : EchoTileTone.aqua,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cloud sync',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rev ${app.syncRevision} · Device ${app.deviceId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (app.syncMessage != null && app.syncMessage!.isNotEmpty) ...[
            const SizedBox(height: 14),
            _NoticeBanner(
              icon: syncWarning
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle_outline,
              message: app.syncMessage!,
              tone: syncWarning ? EchoTileTone.coral : EchoTileTone.aqua,
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: 12),
            _NoticeBanner(
              icon: Icons.error_outline_rounded,
              message: errorText,
              tone: EchoTileTone.coral,
            ),
          ],
          if (app.isSyncAuthPaused) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Session expired — confirm your password to resume sync.',
              style: textTheme.bodySmall?.copyWith(
                color: EchoPalette.coralText,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (!sessionActive) ...[
              const SizedBox(height: 10),
              TextField(
                controller: passwordController,
                enabled: !app.authBusy,
                obscureText: obscurePassword,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onChanged: (_) => onClearValidation(),
                onSubmitted: (_) => onSubmitReauth(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                  suffixIcon: IconButton(
                    tooltip: obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                    onPressed: onToggleObscure,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: app.authBusy ? null : onSubmitReauth,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.login_rounded, size: 18),
                label: Text(app.authBusy ? 'Please wait…' : 'Resume sync'),
              ),
            ],
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: app.syncInFlight
                ? null
                : () => app.pullSyncState(forceFull: true),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: app.syncInFlight
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, size: 18),
            label: Text(app.syncInFlight ? 'Syncing…' : 'Sync now'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: sessionActive || app.authBusy
                ? null
                : () async {
                    final ok = await app.signOutAccount();
                    if (ok && context.mounted && Navigator.canPop(context)) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: EchoPalette.coralText,
              backgroundColor: EchoPalette.coralSoft,
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
          if (sessionActive) ...[
            const SizedBox(height: 10),
            Text(
              'End the active focus session before signing out.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: EchoPalette.ink60),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuthModeSwitch extends StatelessWidget {
  const _AuthModeSwitch({
    required this.createMode,
    required this.enabled,
    required this.onChanged,
  });

  final bool createMode;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: EchoPalette.glassBgDeep,
        borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegment(
              label: 'Sign in',
              active: !createMode,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _buildSegment(
              label: 'Create account',
              active: createMode,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: active ? EchoPalette.charcoal : Colors.transparent,
      borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: EchoPalette.displayFamily,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: -0.15,
              color: active
                  ? EchoPalette.btnInk
                  : (enabled ? EchoPalette.ink90 : EchoPalette.ink40),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.message,
    required this.tone,
  });

  final IconData icon;
  final String message;
  final EchoTileTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      EchoTileTone.aqua => (EchoPalette.aquaSoft, EchoPalette.aquaText),
      EchoTileTone.coral => (EchoPalette.coralSoft, EchoPalette.coralText),
      EchoTileTone.sky => (EchoPalette.accentSoft, EchoPalette.accentText),
      EchoTileTone.muted => (EchoPalette.glassBgSoft, EchoPalette.ink90),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: fg,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openServerDialog(BuildContext context, AppController app) {
  final controller = TextEditingController(text: app.settings.backendBaseUrl);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => ListenableBuilder(
      listenable: app,
      builder: (context, _) => AlertDialog(
        title: const Text('Server connection'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Backend base URL',
                hintText: 'https://backend-echo-2z00.onrender.com',
              ),
            ),
            if (app.backendError != null) ...[
              const SizedBox(height: 8),
              Text(
                app.backendError!,
                style: const TextStyle(
                  color: EchoPalette.coralText,
                  fontSize: 12,
                ),
              ),
            ] else if (app.backendHealth != null) ...[
              const SizedBox(height: 8),
              Text(
                app.backendHealth!.isReady
                    ? 'Backend connected.'
                    : 'Backend reachable (missing Sarvam key).',
                style: const TextStyle(
                  color: EchoPalette.aquaText,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (app.settings.backendBaseUrl !=
              'https://backend-echo-2z00.onrender.com')
            TextButton(
              onPressed: app.checkingBackend
                  ? null
                  : () async {
                      const live = 'https://backend-echo-2z00.onrender.com';
                      controller.text = live;
                      final saved = await app.updateBackendBaseUrl(live);
                      if (saved) await app.checkBackendConnection();
                    },
              child: const Text('Live Render URL'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: app.checkingBackend
                ? null
                : () async {
                    final saved = await app.updateBackendBaseUrl(
                      controller.text,
                    );
                    if (saved) await app.checkBackendConnection();
                  },
            child: Text(app.checkingBackend ? 'Checking…' : 'Save & test'),
          ),
        ],
      ),
    ),
  ).whenComplete(controller.dispose);
}
