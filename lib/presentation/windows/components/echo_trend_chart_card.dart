import 'package:material_ui/material_ui.dart';

import '../../../domain/models/session.dart';
import '../theme/echo_windows_theme.dart';
import 'echo_celebration_view.dart';
import 'echo_glass_card.dart';
import 'echo_ribbon_chart.dart';

/// Home **Focus activity** card powered by the shared, damped-motion
/// [EchoRibbonChart] adapted from `UI reference/extension/src/components/ActivityRibbon.tsx`.
class EchoTrendChartCard extends StatelessWidget {
  const EchoTrendChartCard({
    super.key,
    required this.history,
    this.height = 216,
  });

  final List<SessionRecap> history;
  final double? height;

  List<EchoRibbonPoint> _buildPoints() {
    final scored = [
      for (final recap in history.take(10).toList().reversed)
        if (computeEchoRecapPresentation(recap).focusPct case final pct?)
          (recap: recap, p: computeEchoRecapPresentation(recap), pct: pct),
    ];
    if (scored.isEmpty) {
      return const [
        EchoRibbonPoint(label: 'Start', value: 42),
        EchoRibbonPoint(label: 'S2', value: 58),
        EchoRibbonPoint(label: 'S3', value: 50),
        EchoRibbonPoint(label: 'S4', value: 76, color: EchoWindowsColors.aqua),
        EchoRibbonPoint(label: 'S5', value: 84, color: EchoWindowsColors.aqua),
      ];
    }

    if (scored.length == 1) {
      final only = scored.single;
      return [
        const EchoRibbonPoint(
          label: 'Start',
          value: 0,
          subtitle: 'Session start',
          unit: 'baseline',
          color: EchoWindowsColors.aqua,
          isSynthetic: true,
        ),
        EchoRibbonPoint(
          label: _shortStamp(only.recap.endedAt),
          value: only.pct.toDouble(),
          subtitle: only.recap.taskDescription,
          unit: only.p.badge.toLowerCase(),
          color: _toneColor(only.p.tone),
        ),
      ];
    }

    return [
      for (final item in scored)
        EchoRibbonPoint(
          label: _shortStamp(item.recap.endedAt),
          value: item.pct.toDouble(),
          subtitle: item.recap.taskDescription,
          unit: item.p.badge.toLowerCase(),
          color: _toneColor(item.p.tone),
        ),
    ];
  }

  static Color _toneColor(EchoHorizonTone tone) => switch (tone) {
    EchoHorizonTone.sea => EchoWindowsColors.aqua,
    EchoHorizonTone.coral => const Color(0xFFFF7E67),
    EchoHorizonTone.sky => EchoWindowsColors.accent,
  };

  static String _shortStamp(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[(dt.month - 1).clamp(0, 11)]} ${dt.day}';
  }

  @override
  Widget build(BuildContext context) {
    final points = _buildPoints();
    final isEmpty = history.every(
      (r) => computeEchoRecapPresentation(r).focusPct == null,
    );
    final activeColor = isEmpty ? EchoWindowsColors.ink60 : points.last.color;

    final chart = EchoRibbonChart(
      points: points,
      isEmpty: isEmpty,
      emptyOverlayText: 'Complete 2 sessions to plot trends',
      thresholdValue: 75,
      thresholdColor: EchoWindowsColors.accent,
      invertDelta: false,
      autoDomain: true,
      minSpan: 40,
      ariaLabel: 'Focus activity timeline',
      headerLeading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0x24D6EEFF),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              Icons.show_chart_rounded,
              size: 12.5,
              color: activeColor,
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              'Focus activity',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.uiLabel(
                size: 12.5,
                color: EchoWindowsColors.ink95,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return EchoGlassCard(
      variant: EchoCardVariant.bento,
      radius: 26,
      padding: const EdgeInsets.fromLTRB(22, 18, 20, 14),
      child: height != null ? SizedBox(height: height, child: chart) : chart,
    );
  }
}
