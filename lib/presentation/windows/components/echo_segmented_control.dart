import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Sliding pill segmented control adapted from `.set2-mode-switch` and
/// `.segmented` in `E:\Echo\extension` and `E:\Echo\web`.
class EchoSegmentedControl<T> extends StatelessWidget {
  const EchoSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.lightThumb = true,
    this.width,
  });

  final List<(T value, String label)> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool enabled;
  final bool lightThumb;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final selectedIndex = segments.indexWhere((s) => s.$1 == selected);
    final activeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final count = segments.length;

    final track = Container(
      width: width,
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: EchoWindowsColors.railBg.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: EchoWindowsColors.glassBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segWidth = count > 0 ? constraints.maxWidth / count : 0.0;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: reduce
                    ? Duration.zero
                    : EchoWindowsMotion.springDuration,
                curve: EchoWindowsMotion.easeSpring,
                left: activeIndex * segWidth,
                top: 0,
                bottom: 0,
                width: segWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: lightThumb
                        ? EchoWindowsColors.ink
                        : EchoWindowsColors.surfaceBentoElevated,
                    borderRadius: BorderRadius.circular(999),
                    border: lightThumb
                        ? null
                        : Border.all(color: EchoWindowsColors.ink12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == activeIndex,
                        label: segments[i].$2,
                        child: MouseRegion(
                          cursor: enabled
                              ? SystemMouseCursors.click
                              : SystemMouseCursors.basic,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: enabled
                                ? () => onChanged(segments[i].$1)
                                : null,
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: reduce
                                    ? Duration.zero
                                    : EchoWindowsMotion.fast,
                                style: EchoWindowsTypography.uiLabel(
                                  size: 12.5,
                                  color: i == activeIndex
                                      ? (lightThumb
                                            ? EchoWindowsColors.btnInk
                                            : EchoWindowsColors.ink)
                                      : EchoWindowsColors.ink60,
                                ).copyWith(fontWeight: FontWeight.w600),
                                child: Text(
                                  segments[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return Opacity(opacity: enabled ? 1 : 0.5, child: track);
  }
}
