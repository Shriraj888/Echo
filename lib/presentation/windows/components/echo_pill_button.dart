import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

enum EchoButtonVariant {
  /// High-contrast light conversion pill (`#eef6fb` / `#061826`, `web` primary).
  primary,

  /// Dark abyss pill for controls over the bright misty bottom (`popup-cta-dark`).
  darkMist,

  /// Translucent frosted pill over dark glass (`pill-btn--ghost`).
  ghost,

  /// Quiet borderless ghost link button.
  text,

  /// Frosted dark-ink pill over bright misty bottom (`popup-secondary-cream`).
  mistSecondary,

  /// Calm coral warning pill (`btn-coral-soft`).
  coralSoft,

  /// Solid vermillion destructive confirm (`btn-coral-solid`).
  coralSolid,
}

class EchoPillButton extends StatefulWidget {
  const EchoPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = EchoButtonVariant.primary,
    this.loading = false,
    this.compact = false,
    this.expand = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final EchoButtonVariant variant;
  final bool loading;
  final bool compact;
  final bool expand;
  final String? tooltip;

  @override
  State<EchoPillButton> createState() => _EchoPillButtonState();
}

class _EchoPillButtonState extends State<EchoPillButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final (bg, bgHover, fg, border) = switch (widget.variant) {
      EchoButtonVariant.primary => (
        EchoWindowsColors.charcoal,
        Colors.white,
        EchoWindowsColors.btnInk,
        const Color(0xA6FFFFFF),
      ),
      EchoButtonVariant.darkMist => (
        EchoWindowsColors.mistCtaBg,
        EchoWindowsColors.mistCtaHover,
        EchoWindowsColors.ink,
        const Color(0xF0051826),
      ),
      EchoButtonVariant.ghost => (
        EchoWindowsColors.glassBgSoft,
        EchoWindowsColors.glassBgHover,
        EchoWindowsColors.ink95,
        EchoWindowsColors.glassBorder,
      ),
      EchoButtonVariant.text => (
        Colors.transparent,
        EchoWindowsColors.ink08,
        EchoWindowsColors.ink60,
        Colors.transparent,
      ),
      EchoButtonVariant.mistSecondary => (
        EchoWindowsColors.mistSecondaryBg,
        EchoWindowsColors.mistSecondaryHover,
        EchoWindowsColors.creamInk,
        const Color(0x3D071926),
      ),
      EchoButtonVariant.coralSoft => (
        EchoWindowsColors.coralSoft,
        const Color(0x52F64932),
        EchoWindowsColors.coralText,
        EchoWindowsColors.coralLine,
      ),
      EchoButtonVariant.coralSolid => (
        EchoWindowsColors.vermillion,
        const Color(0xFFC82510),
        Colors.white,
        const Color(0x52FFCEC2),
      ),
    };

    final disabledBg = widget.variant == EchoButtonVariant.darkMist
        ? const Color(0x6B071A28)
        : bg.withValues(alpha: bg.a * 0.45);
    final disabledFg = widget.variant == EchoButtonVariant.darkMist
        ? const Color(0xD1F2F8FC)
        : fg.withValues(alpha: 0.42);

    final effectiveBg = !_enabled ? disabledBg : (_hovered ? bgHover : bg);
    final effectiveFg = !_enabled
        ? disabledFg
        : (widget.variant == EchoButtonVariant.text && _hovered
              ? EchoWindowsColors.ink
              : fg);

    final padding = widget.compact
        ? const EdgeInsets.symmetric(horizontal: 13, vertical: 7)
        : const EdgeInsets.symmetric(horizontal: 18, vertical: 11);

    final buttonCore = Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (_enabled) widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTap: _enabled ? widget.onPressed : null,
          child: AnimatedScale(
            duration: reduce ? Duration.zero : EchoWindowsMotion.fast,
            curve: EchoWindowsMotion.easeOut,
            scale: _pressed && !reduce ? 0.975 : 1.0,
            child: AnimatedContainer(
              duration: reduce ? Duration.zero : EchoWindowsMotion.standard,
              curve: EchoWindowsMotion.easeOut,
              padding: padding,
              decoration: BoxDecoration(
                color: effectiveBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _focused
                      ? EchoWindowsColors.accent
                      : (!_enabled ? border.withValues(alpha: 0.25) : border),
                  width: _focused ? 1.8 : 1,
                ),
                boxShadow:
                    _enabled &&
                        widget.variant == EchoButtonVariant.darkMist &&
                        _hovered
                    ? const [
                        BoxShadow(
                          color: Color(0x38041624),
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize:
                    widget.expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.loading) ...[
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: effectiveFg,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: widget.compact ? 14 : 16,
                      color: effectiveFg,
                    ),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EchoWindowsTypography.uiLabel(
                        size: widget.compact ? 12.5 : 13.5,
                        color: effectiveFg,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (widget.trailingIcon != null) ...[
                    const SizedBox(width: 6),
                    Icon(
                      widget.trailingIcon,
                      size: widget.compact ? 14 : 15,
                      color: effectiveFg,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: buttonCore);
    }
    return buttonCore;
  }
}
