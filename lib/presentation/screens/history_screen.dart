import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/session.dart';
import '../widgets/countdown_ring.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = EchoScope.of(context).appController;
    final recaps = app.history;
    final textTheme = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        isWide ? 28 : 12,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Session history',
                style: EchoText.serif(
                  context,
                  fontSize: isWide ? 34 : 28,
                  letterSpacing: -0.7,
                ),
              ),
            ),
            if (recaps.isNotEmpty)
              OutlinedButton.icon(
                onPressed: app.clearHistory,
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Clear history'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Neutral summaries of observed session signals, saved locally on this device.',
          style: textTheme.bodyLarge?.copyWith(color: EchoPalette.ink60),
        ),
        const SizedBox(height: 20),
        if (recaps.isEmpty)
          SectionCard(
            tone: SectionCardTone.deep,
            borderRadius: EchoPalette.radiusPanel,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
            child: Column(
              children: [
                const EchoSignalOrb(
                  size: 84,
                  phase: SignalOrbPhase.idle,
                  tone: SignalOrbTone.subdued,
                ),
                const SizedBox(height: 18),
                Text(
                  'No session recaps yet',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Text(
                    'Complete or end a focus session to review duration, prompts, grace periods, and interruptions.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: EchoPalette.ink60,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (final recap in recaps) ...[
            _RecapCard(recap: recap),
            const SizedBox(height: 14),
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
    final textTheme = Theme.of(context).textTheme;
    final ratio = recap.plannedDuration.inSeconds > 0
        ? (recap.actualDuration.inSeconds / recap.plannedDuration.inSeconds)
              .clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).round();
    final isComplete = recap.endState == SessionState.completed;
    final ringColor = isComplete ? EchoPalette.aqua : EchoPalette.accent;

    return SectionCard(
      tone: isComplete ? SectionCardTone.aqua : SectionCardTone.standard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EchoProgressRing(
                progress: ratio,
                color: ringColor,
                size: 56,
                strokeWidth: 3.5,
                fillColor: EchoPalette.glassBgSoft,
                child: Text(
                  '$pct%',
                  style: EchoText.tabular(
                    const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: EchoPalette.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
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
                        const SizedBox(width: 8),
                        StatusPill(
                          label: recap.endState.displayLabel,
                          icon: isComplete
                              ? Icons.check_circle_outline
                              : Icons.stop_circle_outlined,
                          tone: isComplete ? StatusTone.aqua : StatusTone.muted,
                          showDot: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recap.summaryMessage,
                      style: textTheme.bodyMedium?.copyWith(
                        color: EchoPalette.ink60,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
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
        color: EchoPalette.glassBgSoft,
        borderRadius: BorderRadius.circular(EchoPalette.radiusSm),
        border: Border.all(color: EchoPalette.ink12),
      ),
      child: Text(
        label,
        style: EchoText.tabular(
          const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: EchoPalette.ink90,
          ),
        ),
      ),
    );
  }
}
