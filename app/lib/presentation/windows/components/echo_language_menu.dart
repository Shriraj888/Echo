import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/language_mode.dart';
import '../theme/echo_windows_theme.dart';

/// Editorial 2-column smoked-glass language picker adapted from
/// `E:\Echo\extension\src\components\LanguageSelect.tsx`.
///
/// Surfaces the 3 primary parity modes (`en-IN`, `hinglish`, `hi-IN`) at the
/// top above a subtle divider for the remaining Indic modes in [LanguageMode].
class EchoLanguageMenu extends StatefulWidget {
  const EchoLanguageMenu({
    super.key,
    required this.value,
    required this.onChanged,
    this.mistStyle = true,
    this.enabled = true,
    this.compact = false,
  });

  final LanguageMode value;
  final ValueChanged<LanguageMode> onChanged;

  /// True when sitting over the bright misty bottom zone (`ld-trigger`).
  final bool mistStyle;
  final bool enabled;
  final bool compact;

  @override
  State<EchoLanguageMenu> createState() => _EchoLanguageMenuState();
}

class _EchoLanguageMenuState extends State<EchoLanguageMenu> {
  static const List<LanguageMode> _primary = [
    LanguageMode.enIn,
    LanguageMode.hinglish,
    LanguageMode.hiIn,
  ];

  static const List<LanguageMode> _secondary = [
    LanguageMode.bnIn,
    LanguageMode.guIn,
    LanguageMode.knIn,
    LanguageMode.mlIn,
    LanguageMode.mrIn,
    LanguageMode.odIn,
    LanguageMode.paIn,
    LanguageMode.taIn,
    LanguageMode.teIn,
  ];

  static const Map<LanguageMode, (String code, String native)> _meta = {
    LanguageMode.enIn: ('EN', 'English'),
    LanguageMode.hinglish: ('HG', 'Hinglish'),
    LanguageMode.hiIn: ('HI', 'हिन्दी'),
    LanguageMode.bnIn: ('BN', 'বাংলা'),
    LanguageMode.guIn: ('GU', 'ગુજરાતી'),
    LanguageMode.knIn: ('KN', 'ಕನ್ನಡ'),
    LanguageMode.mlIn: ('ML', 'മലയാളം'),
    LanguageMode.mrIn: ('MR', 'मराठी'),
    LanguageMode.odIn: ('OD', 'ଓଡ଼ିଆ'),
    LanguageMode.paIn: ('PA', 'ਪੰਜਾਬੀ'),
    LanguageMode.taIn: ('TA', 'தமிழ்'),
    LanguageMode.teIn: ('TE', 'తెలుగు'),
  };

  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  bool _isOpen = false;
  bool _hovered = false;
  LanguageMode? _hoveredOption;
  bool _openAbove = true;
  double _targetLeft = 0;

  void _toggle() {
    if (!widget.enabled) return;
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final topLeft = renderBox.localToGlobal(Offset.zero);
      final screenHeight = MediaQuery.sizeOf(context).height;
      final spaceBelow = screenHeight - (topLeft.dy + renderBox.size.height);
      _openAbove = spaceBelow < 290 && topLeft.dy > spaceBelow;
      _targetLeft = topLeft.dx;
    }
    setState(() {
      _isOpen = true;
      _hoveredOption = widget.value;
    });
    _portal.show();
  }

  void _close() {
    if (!_isOpen) return;
    setState(() => _isOpen = false);
    if (_portal.isShowing) {
      _portal.hide();
    }
  }

  void _select(LanguageMode mode) {
    widget.onChanged(mode);
    _close();
  }

  @override
  void dispose() {
    if (_portal.isShowing) _portal.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (code, native) = _meta[widget.value] ?? ('EN', widget.value.displayName);

    final bg = _isOpen
        ? EchoWindowsColors.glassBgHover
        : (_hovered
              ? EchoWindowsColors.glassBgHover
              : EchoWindowsColors.glassBgSoft);
    final border = _isOpen || _hovered
        ? EchoWindowsColors.glassBorderStrong
        : EchoWindowsColors.glassBorder;
    final fg = EchoWindowsColors.ink95;
    final subFg = EchoWindowsColors.ink60;

    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (overlayContext) {
          return _buildMenuOverlay(overlayContext);
        },
        child: Focus(
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.escape &&
                _isOpen) {
              _close();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Semantics(
            button: true,
            label: 'Language: ${widget.value.displayName}',
            child: MouseRegion(
              cursor: widget.enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                onTap: _toggle,
                child: Opacity(
                  opacity: widget.enabled ? 1 : 0.48,
                  child: AnimatedContainer(
                    duration: EchoWindowsMotion.reduceMotion(context)
                        ? Duration.zero
                        : EchoWindowsMotion.fast,
                    height: 40,
                    constraints: BoxConstraints(
                      minWidth: widget.compact ? 114 : 156,
                      maxWidth: widget.compact ? 168 : 220,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          code,
                          style: EchoWindowsTypography.uiLabel(
                            size: 11.5,
                            color: fg,
                          ).copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.compact ? native : widget.value.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: EchoWindowsTypography.uiLabel(
                              size: 12.5,
                              color: subFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        AnimatedRotation(
                          turns: _isOpen ? 0.5 : 0.0,
                          duration: EchoWindowsMotion.reduceMotion(context)
                              ? Duration.zero
                              : EchoWindowsMotion.standard,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: subFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOverlay(BuildContext overlayContext) {
    final screenSize = MediaQuery.sizeOf(overlayContext);
    final menuWidth = math.min(440.0, screenSize.width - 24.0);
    final desiredLeft = _targetLeft.clamp(
      12.0,
      math.max(12.0, screenSize.width - menuWidth - 12.0),
    );
    final dx = desiredLeft - _targetLeft;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _close,
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: _openAbove ? Alignment.topLeft : Alignment.bottomLeft,
          followerAnchor: _openAbove ? Alignment.bottomLeft : Alignment.topLeft,
          offset: Offset(dx, _openAbove ? -8 : 8),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: menuWidth,
                maxHeight: math.min(440.0, screenSize.height * 0.65),
              ),
              child: SingleChildScrollView(
                child: Container(
                  width: menuWidth,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: EchoWindowsColors.dialogBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: EchoWindowsColors.glassBorderStrong,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x8F000000),
                        blurRadius: 44,
                        offset: Offset(0, 18),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildGrid(_primary),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Divider(color: Color(0x14FFFFFF), height: 1),
                      ),
                      _buildGrid(_secondary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGrid(List<LanguageMode> modes) {
    final rows = <Widget>[];
    for (var i = 0; i < modes.length; i += 2) {
      final left = modes[i];
      final right = i + 1 < modes.length ? modes[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(child: _buildItem(left)),
            const SizedBox(width: 6),
            Expanded(
              child: right != null ? _buildItem(right) : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  Widget _buildItem(LanguageMode mode) {
    final isSelected = mode == widget.value;
    final isHovered = mode == _hoveredOption;
    final (_, native) = _meta[mode] ?? ('', mode.displayName);
    final shortLabel = switch (mode) {
      LanguageMode.enIn => 'English',
      _ => mode.displayName,
    };

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredOption = mode),
      child: GestureDetector(
        onTap: () => _select(mode),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isHovered ? const Color(0x14FFFFFF) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 14,
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: EchoWindowsColors.accent,
                      )
                    : null,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EchoWindowsTypography.uiLabel(
                    size: 13,
                    color: isSelected
                        ? Colors.white
                        : EchoWindowsColors.ink90,
                  ).copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  native,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EchoWindowsTypography.uiLabel(
                    size: 11.5,
                    color: isSelected || isHovered
                        ? EchoWindowsColors.ink90
                        : EchoWindowsColors.ink40,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
