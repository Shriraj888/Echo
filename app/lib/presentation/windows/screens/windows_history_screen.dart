import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../domain/models/session.dart';
import '../../state/app_controller.dart';
import '../components/echo_celebration_view.dart';
import '../components/echo_dialog.dart';
import '../components/echo_glass_card.dart';
import '../components/echo_horizon_background.dart';
import '../components/echo_pill_button.dart';
import '../components/echo_session_row_tile.dart';
import '../components/echo_signal_orb.dart';
import '../theme/echo_windows_theme.dart';

enum _HistorySort { recent, focusPct, duration, prompts }

/// Windows Session History screen with the frosted 4-KPI summary strip and
/// full-width rounded pill-row table matching the redesigned Home dashboard.
class WindowsHistoryScreen extends StatefulWidget {
  const WindowsHistoryScreen({super.key});

  @override
  State<WindowsHistoryScreen> createState() => _WindowsHistoryScreenState();
}

class _WindowsHistoryScreenState extends State<WindowsHistoryScreen> {
  _HistorySort _sort = _HistorySort.recent;

  List<SessionRecap> _sorted(List<SessionRecap> source) {
    final copy = List<SessionRecap>.from(source);
    switch (_sort) {
      case _HistorySort.recent:
        return copy;
      case _HistorySort.focusPct:
        copy.sort(
          (a, b) => (computeEchoRecapPresentation(b).focusPct ?? -1)
              .compareTo(computeEchoRecapPresentation(a).focusPct ?? -1),
        );
      case _HistorySort.duration:
        copy.sort((a, b) => b.actualDuration.compareTo(a.actualDuration));
      case _HistorySort.prompts:
        copy.sort((a, b) => b.promptCount.compareTo(a.promptCount));
    }
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final app = EchoScope.of(context).appController;
    final recaps = _sorted(app.history);

    final completedCount = app.history
        .where((r) => r.endState == SessionState.completed)
        .length;
    final totalFocus = app.history.fold<Duration>(
      Duration.zero,
      (sum, r) => sum + r.actualDuration,
    );
    final totalPrompts = app.history.fold<int>(
      0,
      (sum, r) => sum + r.promptCount,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 8, 28, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Neutral summaries of observed session signals, stored locally on this device.',
                      style: EchoWindowsTypography.uiBody(
                        size: 13.5,
                        color: EchoWindowsColors.ink60,
                      ),
                    ),
                  ),
                  if (recaps.isNotEmpty) ...[
                    const SizedBox(width: 12),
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
                ],
              ),
              if (recaps.isNotEmpty) ...[
                const SizedBox(height: 18),
                EchoGlassCard(
                  variant: EchoCardVariant.bento,
                  radius: 26,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HistoryKpi(
                          label: 'Sessions',
                          value: '${app.history.length}',
                          accentColor: EchoWindowsColors.dotBlue,
                        ),
                      ),
                      Expanded(
                        child: _HistoryKpi(
                          label: 'Completed',
                          value: '$completedCount',
                          accentColor: EchoWindowsColors.dotMint,
                        ),
                      ),
                      Expanded(
                        child: _HistoryKpi(
                          label: 'Total focus',
                          value: _fmtShort(totalFocus),
                          accentColor: EchoWindowsColors.dotSage,
                        ),
                      ),
                      Expanded(
                        child: _HistoryKpi(
                          label: 'Prompts',
                          value: '$totalPrompts',
                          accentColor: EchoWindowsColors.dotPeach,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (recaps.isEmpty)
                EchoGlassCard(
                  variant: EchoCardVariant.bento,
                  radius: 28,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 48,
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
                      const SizedBox(height: 22),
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
                EchoGlassCard(
                  variant: EchoCardVariant.bento,
                  radius: 26,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'All sessions (${recaps.length})',
                              style: EchoWindowsTypography.uiTitle(size: 16),
                            ),
                          ),
                          PopupMenuButton<_HistorySort>(
                            tooltip: 'Sort history',
                            onSelected: (next) => setState(() => _sort = next),
                            color: EchoWindowsColors.dialogBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(
                                color: EchoWindowsColors.glassBorderStrong,
                              ),
                            ),
                            itemBuilder: (_) => [
                              for (final s in _HistorySort.values)
                                PopupMenuItem<_HistorySort>(
                                  value: s,
                                  child: Text(
                                    _sortLabel(s),
                                    style: EchoWindowsTypography.uiLabel(
                                      size: 13,
                                      color: s == _sort
                                          ? EchoWindowsColors.dotAmber
                                          : EchoWindowsColors.ink95,
                                    ),
                                  ),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x1AD6EEFF),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: EchoWindowsColors.glassBorder,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _sortLabel(_sort),
                                    style: EchoWindowsTypography.uiLabel(
                                      size: 12.5,
                                      color: EchoWindowsColors.ink95,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 17,
                                    color: EchoWindowsColors.ink90,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < recaps.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        EchoSessionRowTile(
                          recap: recaps[i],
                          onTap: () => _openRecap(context, recaps[i]),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _sortLabel(_HistorySort s) => switch (s) {
    _HistorySort.recent => 'Newest',
    _HistorySort.focusPct => 'Highest Focus',
    _HistorySort.duration => 'Longest',
    _HistorySort.prompts => 'Most Prompts',
  };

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
              borderRadius: BorderRadius.circular(28),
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

class _HistoryKpi extends StatelessWidget {
  const _HistoryKpi({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: EchoWindowsTypography.tabularNum(
            size: 28,
            color: EchoWindowsColors.ink,
          ).copyWith(letterSpacing: -0.7),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: EchoWindowsTypography.uiLabel(
            size: 11.5,
            color: EchoWindowsColors.ink90,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 48,
          height: 2,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ],
    );
  }
}
