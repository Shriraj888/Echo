import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/models/session.dart';
import '../../state/app_controller.dart';
import '../components/echo_celebration_view.dart';
import '../components/echo_dialog.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_horizon_background.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_signal_orb.dart';
import '../components/echo_status_badge.dart';
import '../theme/echo_windows_theme.dart';

/// Windows Session History screen adapting `E:\Echo\web` bento cards and
/// `E:\Echo\extension`'s celebration recap dialog.
class WindowsHistoryScreen extends StatelessWidget {
  const WindowsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = EchoScope.of(context).appController;
    final recaps = app.history;

    final completedCount = recaps
        .where((r) => r.endState == SessionState.completed)
        .length;
    final totalFocus = recaps.fold<Duration>(
      Duration.zero,
      (sum, r) => sum + r.actualDuration,
    );
    final totalPrompts = recaps.fold<int>(0, (sum, r) => sum + r.promptCount);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Session history',
                          style: EchoWindowsTypography.displayHeading(size: 34),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Neutral summaries of observed session signals, saved locally on this device.',
                          style: EchoWindowsTypography.uiBody(
                            size: 14,
                            color: EchoWindowsColors.ink60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (recaps.isNotEmpty)
                    EchoPillButton(
                      label: 'Clear history',
                      icon: Icons.delete_outline_rounded,
                      variant: EchoButtonVariant.coralSoft,
                      compact: true,
                      onPressed: () async {
                        final confirmed = await showEchoConfirmDialog(
                          context,
                          title: 'Clear session history?',
                          message:
                              'All saved session recaps on this Windows device will be permanently removed.',
                          confirmLabel: 'Clear history',
                          destructive: true,
                        );
                        if (confirmed == true) {
                          await app.clearHistory();
                        }
                      },
                    ),
                ],
              ),
              if (recaps.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _KpiBento(
                        label: 'SESSIONS',
                        value: '${recaps.length}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiBento(
                        label: 'COMPLETED',
                        value: '$completedCount',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiBento(
                        label: 'TOTAL FOCUS',
                        value: _fmtShort(totalFocus),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiBento(
                        label: 'PROMPTS',
                        value: '$totalPrompts',
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              if (recaps.isEmpty)
                EchoGlassCard(
                  variant: EchoCardVariant.glassDeep,
                  radius: 24,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 42,
                  ),
                  child: Column(
                    children: [
                      EchoSignalOrb(
                        phase: EchoOrbPhase.idle,
                        size: 92,
                        color: EchoWindowsColors.orbSubdued.$1,
                        highlight: EchoWindowsColors.orbSubdued.$2,
                        ariaLabel: 'No session recaps yet',
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'No session recaps yet',
                        style: EchoWindowsTypography.displayHeading(size: 24),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Text(
                          'Complete or end a focus session to review duration, prompts, grace periods, and interruptions.',
                          textAlign: TextAlign.center,
                          style: EchoWindowsTypography.uiBody(
                            size: 13.5,
                            color: EchoWindowsColors.ink60,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      EchoPillButton(
                        label: 'Start focus session',
                        icon: Icons.play_arrow_rounded,
                        variant: EchoButtonVariant.primary,
                        onPressed: () =>
                            app.selectDestination(EchoDestination.focus),
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < recaps.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _RecapBentoCard(
                    recap: recaps[i],
                    onOpenRecap: () => _openRecap(context, recaps[i]),
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }

  void _openRecap(BuildContext context, SessionRecap recap) {
    final presentation = computeEchoRecapPresentation(recap);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close recap',
      barrierColor: const Color(0xB8020810),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Material(
                color: Colors.transparent,
                child: EchoHorizonBackground(
                  tone: presentation.tone,
                  child: EchoCelebrationView(
                    recap: recap,
                    celebrate: false,
                    primaryLabel: 'Close',
                    onPrimary: () => Navigator.of(dialogContext).pop(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static String _fmtShort(Duration d) {
    if (d.inHours >= 1) {
      final m = d.inMinutes % 60;
      return m > 0 ? '${d.inHours}h ${m}m' : '${d.inHours}h';
    }
    if (d.inMinutes >= 1) return '${d.inMinutes}m';
    return '${d.inSeconds}s';
  }
}

class _KpiBento extends StatelessWidget {
  const _KpiBento({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: EchoWindowsTypography.uiLabel(
              size: 10.5,
              color: EchoWindowsColors.stone,
            ).copyWith(letterSpacing: 0.5),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: EchoWindowsTypography.tabularNum(
              size: 26,
              color: EchoWindowsColors.ink,
            ).copyWith(letterSpacing: -0.6),
          ),
        ],
      ),
    );
  }
}

class _RecapBentoCard extends StatelessWidget {
  const _RecapBentoCard({required this.recap, required this.onOpenRecap});

  final SessionRecap recap;
  final VoidCallback onOpenRecap;

  @override
  Widget build(BuildContext context) {
    final p = computeEchoRecapPresentation(recap);
    final badgeTone = switch (p.tone) {
      EchoHorizonTone.sea => EchoBadgeTone.aqua,
      EchoHorizonTone.coral => EchoBadgeTone.coral,
      EchoHorizonTone.sky => EchoBadgeTone.cerulean,
    };

    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0x14D6EEFF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: EchoWindowsColors.ink12),
                ),
                child: Text(
                  '${p.focusPct}%',
                  style: EchoWindowsTypography.uiLabel(
                    size: 12.5,
                    color: EchoWindowsColors.ink,
                  ).copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  recap.taskDescription,
                  style: EchoWindowsTypography.editorialQuote(
                    size: 17,
                    color: EchoWindowsColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              EchoStatusBadge(label: p.badge, tone: badgeTone, compact: true),
              const SizedBox(width: 10),
              EchoPillButton(
                label: 'Recap',
                trailingIcon: Icons.arrow_forward_rounded,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: onOpenRecap,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            recap.summaryMessage,
            style: EchoWindowsTypography.uiBody(
              size: 13.5,
              color: EchoWindowsColors.ink60,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetricTag(
                'Focus: ${_fmt(recap.actualDuration)} / ${_fmt(recap.plannedDuration)}',
              ),
              _MetricTag('Prompts: ${recap.promptCount}'),
              _MetricTag('Accepted: ${recap.acceptedCount}'),
              _MetricTag('Probed: ${recap.probedCount}'),
              _MetricTag('Rejected: ${recap.rejectedCount}'),
              _MetricTag('Grace: ${_fmt(recap.totalGraceGranted)}'),
              _MetricTag('Pauses: ${recap.pauseCount}'),
              if (recap.totalPausedDuration > Duration.zero)
                _MetricTag('Paused: ${_fmt(recap.totalPausedDuration)}'),
              if (recap.interruptionDuration > Duration.zero)
                _MetricTag('Interrupted: ${_fmt(recap.interruptionDuration)}'),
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

class _MetricTag extends StatelessWidget {
  const _MetricTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: EchoWindowsColors.surfaceInset,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: EchoWindowsColors.ink08),
      ),
      child: Text(
        label,
        style: EchoWindowsTypography.uiLabel(
          size: 11.5,
          color: EchoWindowsColors.ink60,
        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}
