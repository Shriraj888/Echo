import 'package:material_ui/material_ui.dart';

import '../../app/app_dependencies.dart';
import '../../app/theme.dart';
import '../../domain/models/session.dart';
import '../widgets/echo_ui_parts.dart';
import '../widgets/section_card.dart';
import '../widgets/signal_orb.dart';
import '../widgets/status_pill.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = EchoScope.of(context).appController;
    final allRecaps = app.history;
    final q = _query.trim().toLowerCase();
    final recaps = q.isEmpty
        ? allRecaps
        : allRecaps
              .where(
                (r) =>
                    r.taskDescription.toLowerCase().contains(q) ||
                    r.summaryMessage.toLowerCase().contains(q),
              )
              .toList();
    final textTheme = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final avgRatio = allRecaps.isEmpty
        ? 0.0
        : allRecaps
                  .map(
                    (r) => r.plannedDuration.inSeconds > 0
                        ? (r.actualDuration.inSeconds /
                                  r.plannedDuration.inSeconds)
                              .clamp(0.0, 1.0)
                        : 0.0,
                  )
                  .reduce((a, b) => a + b) /
              allRecaps.length;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 34 : 18,
        isWide ? 24 : 10,
        isWide ? 34 : 18,
        32,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Session history',
                style: EchoText.serif(
                  context,
                  fontSize: isWide ? 34 : 30,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            if (allRecaps.isNotEmpty)
              OutlinedButton.icon(
                onPressed: app.clearHistory,
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Clear history'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Neutral summaries of observed session signals, saved locally.',
          style: textTheme.bodyMedium?.copyWith(color: EchoPalette.ink60),
        ),
        const SizedBox(height: 18),
        if (allRecaps.isNotEmpty) ...[
          // Clean borderless pill search field
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search sessions',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: EchoPalette.ink60,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
                borderSide: const BorderSide(
                  color: EchoPalette.accentLine,
                  width: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Borderless vertical-tick overview card (Image 3 `Over Time` feel)
          SectionCard(
            borderRadius: 26,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${(avgRatio * 100).round()}%',
                      style: EchoText.numeral(
                        fontSize: 40,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -1.8,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'average across ${allRecaps.length} session${allRecaps.length == 1 ? '' : 's'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: EchoPalette.ink60,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                EchoVerticalBarChart(
                  height: 68,
                  values: [
                    for (final r in allRecaps.take(18).toList().reversed)
                      r.plannedDuration.inSeconds > 0
                          ? (r.actualDuration.inSeconds /
                                    r.plannedDuration.inSeconds)
                                .clamp(0.08, 1.0)
                          : 0.25,
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (allRecaps.isEmpty)
          SectionCard(
            tone: SectionCardTone.deep,
            borderRadius: 28,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
            child: Column(
              children: [
                const EchoSignalOrb(
                  size: 118,
                  phase: SignalOrbPhase.idle,
                  tone: SignalOrbTone.subdued,
                ),
                const SizedBox(height: 18),
                Text(
                  'No session recaps yet',
                  style: EchoText.display(
                    context,
                    fontSize: 19,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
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
        else if (recaps.isEmpty)
          const EchoListRowCard(
            icon: Icons.search_off_rounded,
            title: 'No matching sessions',
            subtitle: 'Try a different task keyword.',
            showChevron: false,
          )
        else ...[
          _RecapCard(recap: recaps.first, featured: true),
          if (recaps.length > 1) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
              child: Text(
                'Earlier sessions',
                style: textTheme.titleSmall?.copyWith(
                  color: EchoPalette.ink60,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final recap in recaps.skip(1)) ...[
              _RecapCard(recap: recap, featured: false),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ],
    );
  }
}

/// Sculptural recap card with oversized light numeral (echoes Image 1 `09 / 06 / 03`).
class _RecapCard extends StatelessWidget {
  const _RecapCard({required this.recap, required this.featured});

  final SessionRecap recap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ratio = recap.plannedDuration.inSeconds > 0
        ? (recap.actualDuration.inSeconds / recap.plannedDuration.inSeconds)
              .clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).round();
    final isComplete = recap.endState == SessionState.completed;

    return SectionCard(
      tone: featured
          ? (isComplete ? SectionCardTone.aqua : SectionCardTone.accent)
          : SectionCardTone.standard,
      borderRadius: 26,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Oversized light editorial numeral
              Text(
                pct.toString().padLeft(2, '0'),
                style: EchoText.numeral(
                  fontSize: 44,
                  fontWeight: FontWeight.w300,
                  color: isComplete
                      ? EchoPalette.aquaText
                      : EchoPalette.accentText,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 2),
                child: Text(
                  '%',
                  style: TextStyle(
                    fontFamily: EchoPalette.displayFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: EchoPalette.ink60,
                  ),
                ),
              ),
              const SizedBox(width: 18),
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
                              letterSpacing: -0.3,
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
                    const SizedBox(height: 4),
                    Text(
                      recap.summaryMessage,
                      style: textTheme.bodySmall?.copyWith(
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
              EchoMetaChip(
                icon: Icons.timer_outlined,
                label:
                    '${_fmt(recap.actualDuration)} / ${_fmt(recap.plannedDuration)}',
              ),
              EchoMetaChip(
                icon: Icons.phone_callback_outlined,
                label: '${recap.promptCount} prompts',
              ),
              EchoMetaChip(
                icon: Icons.check_rounded,
                label: '${recap.acceptedCount} accepted',
                tone: recap.acceptedCount > 0
                    ? EchoTileTone.aqua
                    : EchoTileTone.muted,
              ),
              if (recap.probedCount > 0)
                EchoMetaChip(
                  icon: Icons.help_outline_rounded,
                  label: '${recap.probedCount} probed',
                ),
              if (recap.rejectedCount > 0)
                EchoMetaChip(
                  icon: Icons.close_rounded,
                  label: '${recap.rejectedCount} rejected',
                  tone: EchoTileTone.coral,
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
