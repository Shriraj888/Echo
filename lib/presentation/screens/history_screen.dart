import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../domain/models/session.dart';
import '../widgets/section_card.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = EchoScope.of(context).appController;
    final recaps = app.history;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Session history',
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (recaps.isNotEmpty)
              OutlinedButton.icon(
                onPressed: app.clearHistory,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Clear history'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Neutral summaries of observed session signals, saved locally on this device.',
          style: textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        if (recaps.isEmpty)
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.history_rounded, size: 32, color: scheme.primary),
                const SizedBox(height: 12),
                Text(
                  'No session recaps yet',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Complete or end a focus session to review duration, prompts, grace periods, and interruptions.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
          for (final recap in recaps) ...[
            _RecapCard(recap: recap),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _RecapCard extends StatelessWidget {
  const _RecapCard({required this.recap});

  final SessionRecap recap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  recap.taskDescription,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                recap.endState.displayLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            recap.summaryMessage,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _MetricChip(
                label:
                    'Focus: ${_fmt(recap.actualDuration)} / ${_fmt(recap.plannedDuration)}',
              ),
              _MetricChip(label: 'Prompts: ${recap.promptCount}'),
              _MetricChip(label: 'Accepted: ${recap.acceptedCount}'),
              _MetricChip(label: 'Probed: ${recap.probedCount}'),
              _MetricChip(label: 'Rejected: ${recap.rejectedCount}'),
              _MetricChip(label: 'Grace: ${_fmt(recap.totalGraceGranted)}'),
              _MetricChip(label: 'Pauses: ${recap.pauseCount}'),
              if (recap.totalPausedDuration > Duration.zero)
                _MetricChip(label: 'Paused: ${_fmt(recap.totalPausedDuration)}'),
              if (recap.interruptionDuration > Duration.zero)
                _MetricChip(
                  label: 'Interrupted: ${_fmt(recap.interruptionDuration)}',
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _fmt(Duration d) {
    if (d.inMinutes >= 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
    return '${d.inSeconds}s';
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium),
    );
  }
}
