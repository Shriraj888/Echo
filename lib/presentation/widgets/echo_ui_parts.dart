import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Semantic tint options preserving Echo's midnight-cerulean, sea-glass aqua,
/// and dusk-coral palette.
enum EchoTileTone { sky, aqua, coral, muted }

/// Borderless soft rounded-square icon tile (no harsh 1px wireframe box).
class EchoIconTile extends StatelessWidget {
  const EchoIconTile({
    super.key,
    required this.icon,
    this.tone = EchoTileTone.muted,
    this.size = 42,
    this.borderRadius = 14,
    this.iconSize = 20,
  });

  final IconData icon;
  final EchoTileTone tone;
  final double size;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      EchoTileTone.sky => (EchoPalette.accentSoft, EchoPalette.accentText),
      EchoTileTone.aqua => (EchoPalette.aquaSoft, EchoPalette.aquaText),
      EchoTileTone.coral => (EchoPalette.coralSoft, EchoPalette.coralText),
      EchoTileTone.muted => (EchoPalette.glassBgSoft, EchoPalette.ink90),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Quiet borderless metadata pill with leading icon.
class EchoMetaChip extends StatelessWidget {
  const EchoMetaChip({
    super.key,
    required this.icon,
    required this.label,
    this.tone = EchoTileTone.muted,
  });

  final IconData icon;
  final String label;
  final EchoTileTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      EchoTileTone.sky => (EchoPalette.accentSoft, EchoPalette.accentText),
      EchoTileTone.aqua => (EchoPalette.aquaSoft, EchoPalette.aquaText),
      EchoTileTone.coral => (EchoPalette.coralSoft, EchoPalette.coralText),
      EchoTileTone.muted => (const Color(0x47020A12), EchoPalette.ink90),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoText.tabular(
                TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: fg,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal borderless stat pill strip (mirrors reference `36 Tasks`,
/// `09 New Leads`, `16 Today` pills in Echo's smoked-glass tones).
class EchoPillStatStrip extends StatelessWidget {
  const EchoPillStatStrip({
    super.key,
    required this.items,
  });

  final List<({String value, String label, EchoTileTone tone})> items;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            _StatPillItem(
              value: items[i].value,
              label: items[i].label,
              tone: items[i].tone,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatPillItem extends StatelessWidget {
  const _StatPillItem({
    required this.value,
    required this.label,
    required this.tone,
  });

  final String value;
  final String label;
  final EchoTileTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      EchoTileTone.sky => (EchoPalette.accentSoft, EchoPalette.accentText),
      EchoTileTone.aqua => (EchoPalette.aquaSoft, EchoPalette.aquaText),
      EchoTileTone.coral => (EchoPalette.coralSoft, EchoPalette.coralText),
      EchoTileTone.muted => (EchoPalette.glassBg, EchoPalette.ink),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            value,
            style: EchoText.tabular(
              TextStyle(
                fontFamily: EchoPalette.displayFamily,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: fg,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: EchoPalette.displayFamily,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: EchoPalette.ink60,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sculptural borderless stacked focal card inspired by Image 2's misty
/// floating sheet over the deep cobalt-cerulean sky — using Echo's own
/// `.card-cream-adaptive` mist surface (`#E8F2F8`) and `#071926` abyss ink.
class EchoStackedFocusCard extends StatelessWidget {
  const EchoStackedFocusCard({
    super.key,
    this.topLeftLabel,
    this.topRightLabel,
    required this.eyebrow,
    required this.headline,
    required this.body,
    required this.primaryLabel,
    this.primaryIcon = Icons.play_arrow_rounded,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.trailingBadge,
    this.footerPrefix,
    this.footerText,
    this.onFooterTap,
    this.noteText,
  });

  final String? topLeftLabel;
  final String? topRightLabel;
  final String eyebrow;
  final String headline;
  final String body;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Widget? trailingBadge;
  final String? footerPrefix;
  final String? footerText;
  final VoidCallback? onFooterTap;
  final String? noteText;

  @override
  Widget build(BuildContext context) {
    final hasTopBar = topLeftLabel != null || topRightLabel != null;
    final hasFooter = footerText != null && footerText!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0x47D4ECFC),
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3D000814),
            blurRadius: 36,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasTopBar)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 10),
              child: Row(
                children: [
                  if (topLeftLabel != null)
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: EchoPalette.ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              topLeftLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: EchoPalette.displayFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: EchoPalette.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (topRightLabel != null)
                    Text(
                      topRightLabel!,
                      style: EchoText.tabular(
                        const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: EchoPalette.ink90,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          // Main luminous frosted mist card (zero inner boxes!)
          Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            decoration: BoxDecoration(
              color: EchoPalette.mistCard,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        eyebrow,
                        style: const TextStyle(
                          fontFamily: EchoPalette.displayFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: EchoPalette.abyssInkSubtle,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    ?trailingBadge,
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  headline,
                  style: EchoText.display(
                    context,
                    fontSize: 27,
                    fontWeight: FontWeight.w600,
                    height: 1.12,
                    letterSpacing: -1.1,
                    color: EchoPalette.abyssInk,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  body,
                  style: const TextStyle(
                    fontFamily: EchoPalette.displayFamily,
                    fontSize: 14,
                    height: 1.5,
                    color: EchoPalette.abyssInkMuted,
                  ),
                ),
                if (noteText != null && noteText!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    noteText!,
                    style: const TextStyle(
                      fontFamily: EchoPalette.displayFamily,
                      fontSize: 12,
                      height: 1.4,
                      color: EchoPalette.abyssInkSubtle,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Material(
                      color: EchoPalette.btnInk,
                      borderRadius: BorderRadius.circular(
                        EchoPalette.radiusPill,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onPrimary,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 13,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                primaryIcon,
                                size: 18,
                                color: EchoPalette.ink,
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  primaryLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: EchoPalette.displayFamily,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                    color: EchoPalette.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (secondaryLabel != null && onSecondary != null)
                      TextButton(
                        onPressed: onSecondary,
                        style: TextButton.styleFrom(
                          foregroundColor: EchoPalette.abyssInk,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        child: Text(secondaryLabel!),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (hasFooter)
            InkWell(
              onTap: onFooterTap,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(30),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
                child: Row(
                  children: [
                    if (footerPrefix != null) ...[
                      Text(
                        footerPrefix!,
                        style: const TextStyle(
                          fontFamily: EchoPalette.displayFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: EchoPalette.abyssInkSubtle,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        footerText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: EchoPalette.displayFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: EchoPalette.abyssInk,
                        ),
                      ),
                    ),
                    if (onFooterTap != null)
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: EchoPalette.abyssInkMuted,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Borderless rounded card row (generous radius, tonal surface only — no grid outlines).
class EchoListRowCard extends StatelessWidget {
  const EchoListRowCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.meta,
    this.tone = EchoTileTone.muted,
    this.highlighted = false,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? meta;
  final EchoTileTone tone;
  final bool highlighted;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final bg = highlighted
        ? switch (tone) {
            EchoTileTone.aqua => const Color(0x385FC4BC),
            EchoTileTone.coral => const Color(0x38F64932),
            _ => const Color(0x3362AEF0),
          }
        : EchoPalette.glassBg;
    final metaColor = switch (tone) {
      EchoTileTone.aqua => EchoPalette.aquaText,
      EchoTileTone.coral => EchoPalette.coralText,
      _ => EchoPalette.accentText,
    };

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              EchoIconTile(
                icon: icon,
                tone: tone,
                size: 42,
                borderRadius: 14,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: EchoPalette.displayFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.25,
                        color: EchoPalette.ink,
                        height: 1.25,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2.5),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: EchoPalette.displayFamily,
                          fontSize: 12.5,
                          color: EchoPalette.ink60,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (meta != null && meta!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        meta!,
                        style: EchoText.tabular(
                          TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: metaColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 10),
                trailing!,
              ],
              if (showChevron) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: EchoPalette.ink40,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Thin vertical tick-bar chart inspired by Image 3 (`Over Time`) & Image 1
/// (`Yearly Revenue Goal`), colored purely in Echo's aqua → sky → coral ramp.
class EchoVerticalBarChart extends StatelessWidget {
  const EchoVerticalBarChart({
    super.key,
    required this.values,
    this.height = 68,
  });

  /// Normalized `0.0..1.0` focus ratio values (oldest to newest).
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _VerticalTickPainter(values: values),
      ),
    );
  }
}

class _VerticalTickPainter extends CustomPainter {
  const _VerticalTickPainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const barCount = 46;
    final step = size.width / barCount;
    final strokeW = math.min(2.6, math.max(1.4, step * 0.38));

    for (var i = 0; i < barCount; i++) {
      final t = i / (barCount - 1);
      final double v;
      if (values.isEmpty) {
        v = 0.25 + 0.12 * math.sin(t * math.pi * 2.2);
      } else if (values.length == 1) {
        v = values.first.clamp(0.12, 1.0);
      } else {
        final pos = t * (values.length - 1);
        final lo = pos.floor();
        final hi = math.min(values.length - 1, lo + 1);
        final frac = pos - lo;
        v = (values[lo] + (values[hi] - values[lo]) * frac).clamp(0.10, 1.0);
      }

      // Smooth subtle organic crest
      final crest = (v * (0.86 + 0.14 * math.sin(t * math.pi * 3.0))).clamp(
        0.10,
        1.0,
      );
      final barH = size.height * crest;
      final x = i * step + step / 2;

      final color = crest >= 0.72
          ? EchoPalette.aqua
          : (crest >= 0.42 ? EchoPalette.accent : EchoPalette.coral);

      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - barH),
        Paint()
          ..color = color.withValues(alpha: values.isEmpty ? 0.35 : 0.85)
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalTickPainter oldDelegate) =>
      oldDelegate.values != values;
}

/// Symmetric rounded vertical waveform bar graphic mirroring the clean audio
/// strip in Echo's curved call dock.
class EchoWaveformBars extends StatelessWidget {
  const EchoWaveformBars({
    super.key,
    this.barCount = 34,
    this.height = 28,
    this.active = true,
    this.color = EchoPalette.accent,
    this.inactiveColor = EchoPalette.ink20,
    this.seed = 0.0,
  });

  final int barCount;
  final double height;
  final bool active;
  final Color color;
  final Color inactiveColor;
  final double seed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _WaveformPainter(
          barCount: barCount,
          active: active,
          color: color,
          inactiveColor: inactiveColor,
          seed: seed,
        ),
        size: Size(double.infinity, height),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({
    required this.barCount,
    required this.active,
    required this.color,
    required this.inactiveColor,
    required this.seed,
  });

  final int barCount;
  final bool active;
  final Color color;
  final Color inactiveColor;
  final double seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (barCount <= 0 || size.width <= 0) return;
    final step = size.width / barCount;
    final barWidth = math.min(3.0, math.max(1.6, step * 0.42));
    final centerY = size.height / 2;
    final maxHalf = (size.height - 2) / 2;

    for (var i = 0; i < barCount; i++) {
      final norm = (i / (barCount - 1)) * 2 - 1;
      final envelope = math.exp(-norm * norm * 3.2);
      final ripple = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(i * 1.15 + seed));
      const minAmp = 0.14;
      final amp = active
          ? (minAmp + envelope * ripple * (1 - minAmp))
          : (0.12 + envelope * 0.16);
      final halfH = math.max(1.5, maxHalf * amp);
      final x = i * step + step / 2;
      final isCore = norm.abs() < 0.48;

      final paint = Paint()
        ..color = active && isCore ? color : inactiveColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = barWidth;

      canvas.drawLine(
        Offset(x, centerY - halfH),
        Offset(x, centerY + halfH),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.barCount != barCount ||
      oldDelegate.active != active ||
      oldDelegate.color != color ||
      oldDelegate.inactiveColor != inactiveColor ||
      oldDelegate.seed != seed;
}

/// Borderless dark obsidian curved command dock (echoes Image 3 & Call reference).
class EchoCurvedDock extends StatelessWidget {
  const EchoCurvedDock({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 16),
    this.borderRadius = 28,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xEC030910),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x5200040A),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Clean rounded-square action button for the curved call dock.
class EchoDockActionButton extends StatelessWidget {
  const EchoDockActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.tone = EchoTileTone.muted,
    this.width = 52,
    this.height = 44,
    this.label,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final EchoTileTone tone;
  final double width;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final (bg, fg) = switch (tone) {
      EchoTileTone.coral => (
        enabled ? EchoPalette.coralSolid : EchoPalette.ink12,
        enabled ? Colors.white : EchoPalette.ink40,
      ),
      EchoTileTone.aqua => (
        enabled ? EchoPalette.aqua : EchoPalette.ink12,
        enabled ? EchoPalette.abyssInk : EchoPalette.ink40,
      ),
      EchoTileTone.sky => (
        enabled ? EchoPalette.charcoal : EchoPalette.ink12,
        enabled ? EchoPalette.btnInk : EchoPalette.ink40,
      ),
      EchoTileTone.muted => (
        enabled ? const Color(0x1FD6EEFF) : EchoPalette.ink08,
        enabled ? EchoPalette.ink : EchoPalette.ink40,
      ),
    };

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(15),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: BoxConstraints(minWidth: width, minHeight: height),
            padding: EdgeInsets.symmetric(horizontal: label != null ? 15 : 0),
            alignment: Alignment.center,
            child: label == null
                ? Icon(icon, size: 21, color: fg)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18, color: fg),
                      const SizedBox(width: 6),
                      Text(
                        label!,
                        style: TextStyle(
                          fontFamily: EchoPalette.displayFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
