import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Hero "Focus Dial" duration control adapted from `.pop2-dial-stage` in
/// `E:\Echo\extension\src\pages\popup\PopupApp.tsx`.
class EchoDurationDial extends StatefulWidget {
  const EchoDurationDial({
    super.key,
    required this.controller,
    required this.minutes,
    required this.presets,
    required this.minMinutes,
    required this.maxMinutes,
    required this.onChanged,
  });

  final TextEditingController controller;
  final int minutes;
  final List<int> presets;
  final int minMinutes;
  final int maxMinutes;
  final ValueChanged<int> onChanged;

  @override
  State<EchoDurationDial> createState() => _EchoDurationDialState();
}

class _EchoDurationDialState extends State<EchoDurationDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popController;
  late final Animation<double> _popScale;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 55),
    ]).animate(
      CurvedAnimation(
        parent: _popController,
        curve: EchoWindowsMotion.easeSpring,
      ),
    );
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  void _triggerPop() {
    if (!EchoWindowsMotion.reduceMotion(context)) {
      _popController.forward(from: 0);
    }
  }

  void _step(int delta) {
    final next = (widget.minutes + delta).clamp(
      widget.minMinutes,
      widget.maxMinutes,
    );
    widget.controller.text = '$next';
    widget.onChanged(next);
    _triggerPop();
  }

  String? _validate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Enter ${widget.minMinutes}–${widget.maxMinutes} min';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Whole minutes only (${widget.minMinutes}–${widget.maxMinutes})';
    }
    if (parsed < widget.minMinutes || parsed > widget.maxMinutes) {
      return 'Limit: ${widget.minMinutes}–${widget.maxMinutes} min';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final error = _validate(widget.controller.text);
    final isInvalid = error != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CircleStepButton(
              icon: Icons.remove_rounded,
              tooltip: 'Decrease duration by 5 minutes',
              onPressed: widget.minutes > widget.minMinutes
                  ? () => _step(-5)
                  : null,
            ),
            const SizedBox(width: 22),
            ScaleTransition(
              scale: _popScale,
              child: Container(
                constraints: const BoxConstraints(minWidth: 146),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isInvalid
                          ? EchoWindowsColors.coral
                          : const Color(0x00FFFFFF),
                      width: 1.5,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SizedBox(
                      width: 104,
                      child: TextField(
                        controller: widget.controller,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        style: EchoWindowsTypography.tabularNum(size: 56),
                        cursorColor: EchoWindowsColors.accent,
                        decoration: const InputDecoration(
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (raw) {
                          final parsed = int.tryParse(raw.trim());
                          if (parsed != null) {
                            widget.onChanged(parsed);
                          } else {
                            setState(() {});
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'min',
                      style: EchoWindowsTypography.uiLabel(
                        size: 14.5,
                        color: EchoWindowsColors.ink60,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 22),
            _CircleStepButton(
              icon: Icons.add_rounded,
              tooltip: 'Increase duration by 5 minutes',
              onPressed: widget.minutes < widget.maxMinutes
                  ? () => _step(5)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final preset in widget.presets)
              _PresetChip(
                label: '${preset}m',
                selected: widget.minutes == preset && !isInvalid,
                onTap: () {
                  widget.controller.text = '$preset';
                  widget.onChanged(preset);
                  _triggerPop();
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (error != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 13,
                color: EchoWindowsColors.coralText,
              ),
              const SizedBox(width: 5),
              Text(
                error,
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: EchoWindowsColors.coralText,
                ),
              ),
            ],
          )
        else
          Text(
            '${widget.minMinutes}–${widget.maxMinutes} min · click number to edit',
            style: EchoWindowsTypography.uiLabel(
              size: 11.5,
              color: const Color(0x99E2F1FA),
            ),
          ),
      ],
    );
  }
}

class _CircleStepButton extends StatefulWidget {
  const _CircleStepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  State<_CircleStepButton> createState() => _CircleStepButtonState();
}

class _CircleStepButtonState extends State<_CircleStepButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduce = EchoWindowsMotion.reduceMotion(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: AnimatedScale(
            duration: reduce ? Duration.zero : EchoWindowsMotion.fast,
            scale: _pressed && !reduce ? 0.88 : 1.0,
            child: AnimatedContainer(
              duration: reduce ? Duration.zero : EchoWindowsMotion.fast,
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _hovered && enabled
                    ? const Color(0x29D6EEFF)
                    : const Color(0x42051422),
                border: Border.all(
                  color: _hovered && enabled
                      ? const Color(0x6BEBF8FF)
                      : const Color(0x38EBF8FF),
                ),
              ),
              child: Icon(
                widget.icon,
                size: 19,
                color: enabled
                    ? EchoWindowsColors.ink
                    : EchoWindowsColors.ink40,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatefulWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PresetChip> createState() => _PresetChipState();
}

class _PresetChipState extends State<_PresetChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : EchoWindowsMotion.standard,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: widget.selected
                ? EchoWindowsColors.ink
                : (_hovered
                      ? const Color(0x24D6EEFF)
                      : const Color(0x33051422)),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.selected
                  ? EchoWindowsColors.ink
                  : (_hovered
                        ? const Color(0x57E2F2FF)
                        : const Color(0x29E2F2FF)),
            ),
          ),
          child: Text(
            widget.label,
            style: EchoWindowsTypography.uiLabel(
              size: 12.5,
              color: widget.selected
                  ? EchoWindowsColors.btnInk
                  : (_hovered
                        ? EchoWindowsColors.ink
                        : EchoWindowsColors.ink60),
            ).copyWith(
              fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
