import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../domain/models/activity_observation.dart';
import '../state/app_controller.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = EchoScope.of(context);
    final app = deps.appController;
    final sessionController = deps.sessionController;
    final monitor = deps.activityMonitor;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final session = sessionController.session;
    final lastRecap = app.history.isNotEmpty
        ? app.history.first
        : sessionController.lastRecap;
    final platformNote = monitor.platform == ActivityPlatform.android
        ? 'Observes foreground app usage only — never URLs, page titles, or app content.'
        : 'Designed to pair with the Chrome extension for browser tab context and exclusions.';

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (!app.settings.onboardingCompleted) ...[
          SectionCard(
            color: scheme.primaryContainer.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your own voice, calling you back.',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Echo compares your current activity against the task you chose, asks for context before intervening, and lets you pause or stop anytime.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  platformNote,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        app.completeOnboarding();
                        app.selectDestination(EchoDestination.focus);
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start focus session'),
                    ),
                    OutlinedButton(
                      onPressed: app.completeOnboarding,
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          Text(
            'Ready to focus',
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your own voice, calling you back.',
            style: textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (app.lastInterventionBanner != null) ...[
          SectionCard(
            color: scheme.secondaryContainer.withValues(alpha: 0.6),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    app.lastInterventionBanner!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss notice',
                  onPressed: () => app.setInterventionBanner(null),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (session != null && session.state.isActive) ...[
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusPill(
                      label: session.state.displayLabel,
                      icon: Icons.radio_button_checked,
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                    ),
                    const Spacer(),
                    Text(
                      '${session.callCount}/${deps.defaults.maxCallsPerSession} prompts',
                      style: textTheme.labelLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  session.taskDescription,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  session.currentActivity != null
                      ? 'Current signal: ${session.currentActivity!.readableLabel}'
                      : 'Waiting for activity observations…',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => app.selectDestination(EchoDestination.focus),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Open active session'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Begin a focus session',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a concrete task and duration. Echo only monitors while your session is active.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          app.selectDestination(EchoDestination.focus),
                      icon: const Icon(Icons.center_focus_strong_rounded),
                      label: const Text('Configure session'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          app.selectDestination(EchoDestination.voice),
                      icon: const Icon(Icons.graphic_eq_rounded),
                      label: Text(app.settings.voiceProfile.displayName),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _SummaryTile(
              title: 'Monitoring signal',
              value: monitor.signalDescription,
              icon: monitor.platform == ActivityPlatform.android
                  ? Icons.phone_android_rounded
                  : Icons.desktop_windows_rounded,
              pillLabel: app.monitoringPermission.displayLabel,
              isHealthy: app.monitoringPermission.allowsMonitoring,
            ),
            _SummaryTile(
              title: 'Voice & language',
              value:
                  '${app.settings.voiceProfile.displayName} · ${app.settings.languageMode.displayName}',
              icon: Icons.record_voice_over_outlined,
              pillLabel: app.settings.voiceProfile.isReady
                  ? 'Ready'
                  : 'Setup needed',
              isHealthy: app.settings.voiceProfile.isReady,
            ),
            _SummaryTile(
              title: 'Backend status',
              value: !app.settings.useLiveBackend
                  ? 'Local mock mode'
                  : (app.backendHealth?.isReady == true
                        ? 'Connected · Sarvam ready'
                        : (app.backendHealth?.ok == true
                              ? 'Connected · Sarvam key missing'
                              : (app.backendError ?? 'Not checked yet'))),
              icon: app.backendHealth?.isReady == true
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
              pillLabel: !app.settings.useLiveBackend
                  ? 'Mock'
                  : (app.backendHealth?.isReady == true
                        ? 'Live'
                        : 'Offline'),
              isHealthy:
                  app.settings.useLiveBackend &&
                  app.backendHealth?.isReady == true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Latest session recap',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (lastRecap != null)
                    TextButton(
                      onPressed: () =>
                          app.selectDestination(EchoDestination.history),
                      child: const Text('View history'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (lastRecap == null)
                Text(
                  'No sessions recorded yet. Finish a session on the Focus tab to see a calm recap here.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else ...[
                Text(
                  lastRecap.taskDescription,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatDuration(lastRecap.actualDuration)} of ${_formatDuration(lastRecap.plannedDuration)} · '
                  '${lastRecap.promptCount} prompt${lastRecap.promptCount == 1 ? '' : 's'} · '
                  '${lastRecap.acceptedCount} accepted, ${lastRecap.rejectedCount} rejected',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lastRecap.summaryMessage,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${seconds}s';
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.pillLabel,
    required this.isHealthy,
  });

  final String title;
  final String value;
  final IconData icon;
  final String pillLabel;
  final bool isHealthy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: 280,
      child: SectionCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            StatusPill(
              label: pillLabel,
              icon: isHealthy
                  ? Icons.check_circle_outline
                  : Icons.info_outline_rounded,
              backgroundColor: isHealthy
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHighest,
              foregroundColor: isHealthy
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
