import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Single plotted observation in [EchoRibbonChart].
final class EchoRibbonPoint {
  const EchoRibbonPoint({
    required this.label,
    required this.value,
    this.subtitle = '',
    this.unit = '',
    this.color = EchoWindowsColors.accent,
    this.isSynthetic = false,
  });

  /// Short timestamp/date label shown on X-axis ticks & the floating stamp.
  final String label;

  /// Numeric value (typically `0..100`).
  final double value;

  /// Secondary description shown right-aligned next to the hero readout.
  final String subtitle;

  /// Short inline status word beside the hero readout (`on task`, `clean sweep`).
  final String unit;

  /// Semantic curve/glow color for this point.
  final Color color;

  /// True for synthetic start baseline points when only 1 real record exists.
  final bool isSynthetic;
}

/// Auto-domain zoom ported directly from `computeDomain` in
/// `UI reference/extension/src/components/ActivityRibbon.tsx`.
({double min, double max}) computeEchoRibbonDomain(
  List<double> values, {
  double maxValue = 100,
  bool autoDomain = true,
  double minSpan = 40,
}) {
  final safeMax = maxValue.isFinite && maxValue > 0 ? maxValue : 100.0;
  if (!autoDomain) {
    return (min: 0.0, max: safeMax);
  }
  var dataMin = double.infinity;
  var dataMax = double.negativeInfinity;
  for (final raw in values) {
    if (!raw.isFinite) continue;
    final v = raw.clamp(0.0, safeMax);
    if (v < dataMin) dataMin = v;
    if (v > dataMax) dataMax = v;
  }
  if (!dataMin.isFinite || !dataMax.isFinite) {
    return (min: 0.0, max: safeMax);
  }
  final pad = math.max(8.0, (dataMax - dataMin) * 0.16);
  var minV = dataMin - pad;
  var maxV = dataMax + pad;
  if (maxV - minV < minSpan) {
    final mid = (minV + maxV) / 2;
    minV = mid - minSpan / 2;
    maxV = mid + minSpan / 2;
  }
  if (minV < 0) {
    maxV = math.min(safeMax, maxV - minV);
    minV = 0;
  }
  if (maxV > safeMax) {
    minV = math.max(0.0, minV - (maxV - safeMax));
    maxV = safeMax;
  }
  minV = math.max(0.0, (minV / 5).floor() * 5.0);
  maxV = math.min(safeMax, (maxV / 5).ceil() * 5.0);
  if (maxV <= minV) maxV = math.min(safeMax, minV + minSpan);
  return (min: minV, max: maxV);
}

/// Builds a smooth flowing Catmull-Rom cubic-Bezier path and a matching Y
/// sampler so the cursor dot tracks the curve with zero visual offset.
({Path path, double Function(double fraction) sampleY})
buildEchoCatmullRom(
  List<Offset> pts, {
  required double waveTension,
  required double height,
}) {
  final path = Path();
  final last = pts.length - 1;
  if (last < 0) {
    return (path: path, sampleY: (_) => height * 0.5);
  }
  if (last == 0) {
    path.moveTo(0, pts.first.dy);
    path.lineTo(1, pts.first.dy);
    return (path: path, sampleY: (_) => pts.first.dy);
  }

  final tension = waveTension.clamp(0.0, 0.6);
  final scale = tension / 0.35;
  final segs = <(double y0, double c1y, double c2y, double y1)>[];

  path.moveTo(pts.first.dx, pts.first.dy);
  for (var i = 0; i < last; i++) {
    final p0 = pts[math.max(0, i - 1)];
    final p1 = pts[i];
    final p2 = pts[i + 1];
    final p3 = pts[math.min(last, i + 2)];
    final stepX = p2.dx - p1.dx;
    if (tension == 0) {
      segs.add((p1.dy, p1.dy, p2.dy, p2.dy));
      path.lineTo(p2.dx, p2.dy);
    } else {
      final c1y = (p1.dy + ((p2.dy - p0.dy) / 6.0) * scale)
          .clamp(2.0, math.max(2.0, height - 2.0))
          .toDouble();
      final c2y = (p2.dy - ((p3.dy - p1.dy) / 6.0) * scale)
          .clamp(2.0, math.max(2.0, height - 2.0))
          .toDouble();
      segs.add((p1.dy, c1y, c2y, p2.dy));
      path.cubicTo(
        p1.dx + stepX / 3.0,
        c1y,
        p2.dx - stepX / 3.0,
        c2y,
        p2.dx,
        p2.dy,
      );
    }
  }

  double sampleY(double f) {
    final cf = f.clamp(0.0, 1.0);
    final idx = math.min((cf * last).floor(), last - 1);
    final u = cf * last - idx;
    final (y0, c1y, c2y, y1) = segs[idx];
    if (tension == 0) return y0 + (y1 - y0) * u;
    final mu = 1.0 - u;
    return mu * mu * mu * y0 +
        3 * mu * mu * u * c1y +
        3 * mu * u * u * c2y +
        u * u * u * y1;
  }

  return (path: path, sampleY: sampleY);
}

List<double> _resampleValues(List<double> src, int targetLen) {
  if (targetLen <= 0) return const [];
  if (src.isEmpty) return List<double>.filled(targetLen, 92.0);
  if (src.length == targetLen) return List<double>.from(src);
  if (src.length == 1) return List<double>.filled(targetLen, src.first);
  final out = List<double>.filled(targetLen, 0.0);
  final srcLast = src.length - 1;
  final dstLast = math.max(1, targetLen - 1);
  for (var i = 0; i < targetLen; i++) {
    final pos = (i / dstLast) * srcLast;
    final lo = pos.floor();
    final hi = math.min(srcLast, lo + 1);
    final t = pos - lo;
    out[i] = src[lo] + (src[hi] - src[lo]) * t;
  }
  return out;
}

/// Ref-like repaint notifier driving the silky 60–120fps damped animation loop
/// with ZERO widget rebuilds during interpolation frames.
final class _RibbonMotionController extends ChangeNotifier {
  _RibbonMotionController({
    required TickerProvider vsync,
    required List<double> targetNormY,
    required double targetX,
    required Color targetColor,
    required bool reduceMotion,
    required bool pulseEnabled,
  }) : _targetNormY = List<double>.from(targetNormY),
       _currentNormY = reduceMotion
           ? List<double>.from(targetNormY)
           : List<double>.filled(targetNormY.length, 0.06),
       _targetX = targetX,
       _currentX = reduceMotion ? targetX : 0.0,
       _targetColor = targetColor,
       _currentColor = targetColor,
       _reduceMotion = reduceMotion,
       _pulseEnabled = pulseEnabled {
    _ticker = vsync.createTicker(_onTick);
    if (!reduceMotion && pulseEnabled) {
      _kick();
    } else if (!pulseEnabled) {
      _currentNormY = List<double>.from(targetNormY);
      _currentX = targetX;
    }
  }

  late final Ticker _ticker;
  List<double> _currentNormY;
  List<double> _targetNormY;
  double _currentX;
  double _targetX;
  Color _currentColor;
  Color _targetColor;
  bool _reduceMotion;
  bool _pulseEnabled;
  bool _mounted = false;
  bool _engaged = false;
  bool _disposed = false;
  double _pulsePhase = 0.0;
  Duration? _lastElapsed;

  List<double> get currentNormY => _currentNormY;
  double get currentX => _currentX;
  Color get currentColor => _currentColor;
  double get pulsePhase => _pulsePhase;
  bool get engaged => _engaged;

  void setReduceMotion(bool value) {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    if (value) {
      _currentNormY = List<double>.from(_targetNormY);
      _currentX = _targetX;
      _currentColor = _targetColor;
      _pulsePhase = 0.0;
      _stopTicker();
      notifyListeners();
    } else {
      _kick();
    }
  }

  void updateTargets({
    required List<double> normY,
    required double x,
    required Color color,
    bool? pulseEnabled,
  }) {
    if (_disposed) return;
    if (pulseEnabled != null) _pulseEnabled = pulseEnabled;
    if (_currentNormY.length != normY.length) {
      _currentNormY = _resampleValues(_currentNormY, normY.length);
    }
    _targetNormY = List<double>.from(normY);
    _targetX = x.isFinite ? x.clamp(0.0, 1.0) : 0.5;
    _targetColor = color;
    if (_reduceMotion) {
      _currentNormY = List<double>.from(_targetNormY);
      _currentX = _targetX;
      _currentColor = _targetColor;
      notifyListeners();
      return;
    }
    _kick();
  }

  void setEngaged(bool value) {
    if (_disposed || _engaged == value) return;
    _engaged = value;
    if (value) _pulsePhase = 0.0;
    notifyListeners();
    if (!value && !_reduceMotion) _kick();
  }

  void _kick() {
    if (_disposed || _ticker.isActive) return;
    _lastElapsed = null;
    _ticker.start();
  }

  void _stopTicker() {
    if (_ticker.isActive) _ticker.stop();
    _lastElapsed = null;
  }

  void _onTick(Duration elapsed) {
    if (_disposed) return;
    final dt = _lastElapsed == null
        ? 0.016
        : ((elapsed - _lastElapsed!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    // Exact exponential damping constants from ActivityRibbon.tsx:
    // snappy scrub tracking on X, velvety wave morph/bloom on Y.
    final kX = 1.0 - math.exp(-dt * (_mounted ? 18.0 : 6.5));
    final kY = 1.0 - math.exp(-dt * (_mounted ? 10.0 : 7.5));
    final kC = 1.0 - math.exp(-dt * 9.0);

    var maxDiffY = 0.0;
    for (var i = 0; i < _targetNormY.length; i++) {
      final diff = _targetNormY[i] - _currentNormY[i];
      _currentNormY[i] += diff * kY;
      final ad = diff.abs();
      if (ad > maxDiffY) maxDiffY = ad;
    }

    final dx = _targetX - _currentX;
    _currentX += dx * kX;
    final xSettled = dx.abs() < 0.0008;
    final ySettled = maxDiffY < 0.0012;
    if (xSettled) _currentX = _targetX;
    if (ySettled) _currentNormY = List<double>.from(_targetNormY);

    _currentColor = Color.lerp(_currentColor, _targetColor, kC) ?? _targetColor;
    final colorSettled =
        (_currentColor.toARGB32() == _targetColor.toARGB32()) ||
        kC > 0.99;
    if (colorSettled) _currentColor = _targetColor;

    if (xSettled && ySettled) _mounted = true;

    final shouldPulse = _pulseEnabled && !_reduceMotion && !_engaged;
    if (shouldPulse) {
      _pulsePhase = (_pulsePhase + dt / 2.6) % 1.0;
    }

    notifyListeners();

    if (xSettled && ySettled && colorSettled && !shouldPulse) {
      _stopTicker();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    super.dispose();
  }
}

/// Faithful, silky-smooth Flutter port of `ActivityRibbon.tsx` +
/// `ActivityRibbon.css` from `e:\app-echo\UI reference\extension`.
///
/// Uses a single [Ticker]-driven [_RibbonMotionController] + [RepaintBoundary]
/// so 60–120fps wave blooms, damped scrubbing, color lerps, and pulse halos
/// cause zero unnecessary widget rebuilds or backdrop repaints.
class EchoRibbonChart extends StatefulWidget {
  const EchoRibbonChart({
    super.key,
    required this.points,
    this.headerLeading,
    this.selectedIndex,
    this.onIndexChanged,
    this.thresholdValue,
    this.thresholdColor = const Color(0xE6FFA694),
    this.invertDelta = false,
    this.autoDomain = true,
    this.minSpan = 40,
    this.maxValue = 100,
    this.waveTension = 0.44,
    this.strokeWidth = 2.25,
    this.height,
    this.showScale = true,
    this.showRange = true,
    this.showDelta = true,
    this.emptyOverlayText,
    this.isEmpty = false,
    this.ariaLabel = 'Focus activity timeline',
    this.formatValue,
    this.readoutSize = 27,
  });

  final List<EchoRibbonPoint> points;
  final Widget? headerLeading;
  final int? selectedIndex;
  final ValueChanged<int>? onIndexChanged;
  final double? thresholdValue;
  final Color thresholdColor;

  /// When true (drift charts), rising values render coral/worse and falling
  /// values render aqua/better.
  final bool invertDelta;
  final bool autoDomain;
  final double minSpan;
  final double maxValue;
  final double waveTension;
  final double strokeWidth;

  /// When null, fills remaining space inside an `Expanded` parent.
  final double? height;
  final bool showScale;
  final bool showRange;
  final bool showDelta;
  final String? emptyOverlayText;
  final bool isEmpty;
  final String ariaLabel;
  final String Function(double value)? formatValue;
  final double readoutSize;

  @override
  State<EchoRibbonChart> createState() => _EchoRibbonChartState();
}

class _EchoRibbonChartState extends State<EchoRibbonChart>
    with TickerProviderStateMixin {
  int? _localIndex;
  _RibbonMotionController? _motion;
  bool _motionInitialized = false;
  String? _lastValueText;
  int _valueSeq = 0;
  String? _lastSubtitleText;
  int _subtitleSeq = 0;

  int get _activeIndex {
    final n = widget.points.length;
    if (n <= 0) return 0;
    final raw = widget.selectedIndex ?? _localIndex ?? (n - 1);
    return raw.clamp(0, n - 1);
  }

  double get _safeMax =>
      widget.maxValue.isFinite && widget.maxValue > 0 ? widget.maxValue : 100.0;

  ({double min, double max}) _domain() {
    if (widget.isEmpty || widget.points.isEmpty) {
      return (min: 0.0, max: _safeMax);
    }
    return computeEchoRibbonDomain(
      [for (final p in widget.points) p.value],
      maxValue: _safeMax,
      autoDomain: widget.autoDomain,
      minSpan: widget.minSpan,
    );
  }

  List<double> _normY(({double min, double max}) domain) {
    if (widget.points.isEmpty) return const [0.5, 0.5];
    final span = math.max(1.0, domain.max - domain.min);
    final safeMax = _safeMax;
    return [
      for (final p in widget.points)
        (((p.value.isFinite ? p.value : 0.0).clamp(0.0, safeMax) - domain.min) /
                span)
            .clamp(0.0, 1.0),
    ];
  }

  double _targetFraction() {
    final n = widget.points.length;
    if (n <= 1) return 0.5;
    return _activeIndex / (n - 1);
  }

  Color _activeColor() {
    if (widget.points.isEmpty) return EchoWindowsColors.accent;
    return widget.points[_activeIndex].color;
  }

  void _ensureMotion(BuildContext context) {
    final domain = _domain();
    final reduce = EchoWindowsMotion.reduceMotion(context);
    if (!_motionInitialized) {
      _motion = _RibbonMotionController(
        vsync: this,
        targetNormY: _normY(domain),
        targetX: _targetFraction(),
        targetColor: _activeColor(),
        reduceMotion: reduce,
        pulseEnabled: !widget.isEmpty,
      );
      _motionInitialized = true;
    } else {
      _motion!.setReduceMotion(reduce);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureMotion(context);
  }

  @override
  void didUpdateWidget(covariant EchoRibbonChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.points.length != oldWidget.points.length &&
        widget.selectedIndex == null) {
      _localIndex = null;
    }
    if (_motion != null) {
      final domain = _domain();
      _motion!.updateTargets(
        normY: _normY(domain),
        x: _targetFraction(),
        color: _activeColor(),
        pulseEnabled: !widget.isEmpty,
      );
    }
  }

  @override
  void dispose() {
    _motion?.dispose();
    super.dispose();
  }

  void _selectIndex(int raw) {
    if (widget.isEmpty || widget.points.isEmpty) return;
    final next = raw.clamp(0, widget.points.length - 1);
    if (next == _activeIndex) return;
    if (widget.selectedIndex == null) {
      setState(() => _localIndex = next);
    }
    widget.onIndexChanged?.call(next);
    final domain = _domain();
    _motion?.updateTargets(
      normY: _normY(domain),
      x: widget.points.length > 1 ? next / (widget.points.length - 1) : 0.5,
      color: widget.points[next].color,
    );
  }

  void _scrubAt(double dx, double plotWidth) {
    if (widget.isEmpty || widget.points.length <= 1 || plotWidth <= 0) return;
    final idx = ((dx / plotWidth) * (widget.points.length - 1))
        .round()
        .clamp(0, widget.points.length - 1);
    _selectIndex(idx);
  }

  String _format(double value) =>
      widget.formatValue?.call(value) ?? '${value.round()}%';

  @override
  Widget build(BuildContext context) {
    _ensureMotion(context);
    final motion = _motion!;
    final n = widget.points.length;
    final idx = _activeIndex;
    final active = n > 0
        ? widget.points[idx]
        : const EchoRibbonPoint(label: 'Now', value: 0);
    final prev = idx > 0 && n > 1 ? widget.points[idx - 1] : null;
    final showDelta =
        widget.showDelta &&
        !widget.isEmpty &&
        prev != null &&
        !active.isSynthetic &&
        !prev.isSynthetic;
    final delta = showDelta ? (active.value - prev.value) : 0.0;
    final isFlat = delta.abs() < 0.5;
    final isWorse =
        !isFlat && (widget.invertDelta ? delta > 0 : delta < 0);

    final domain = _domain();
    final scaleTicks = [
      domain.max.round(),
      ((domain.min + domain.max) / 2).round(),
      domain.min.round(),
    ];
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final formattedValue = widget.isEmpty ? '—' : _format(active.value);
    final subtitleText = widget.isEmpty ? '' : active.subtitle;
    if (formattedValue != _lastValueText) {
      _lastValueText = formattedValue;
      _valueSeq++;
    }
    if (subtitleText != _lastSubtitleText) {
      _lastSubtitleText = subtitleText;
      _subtitleSeq++;
    }

    final plotArea = LayoutBuilder(
      builder: (context, constraints) {
        final scaleW = widget.showScale ? 32.0 : 0.0;
        final plotW = math.max(1.0, constraints.maxWidth - scaleW);
        final rawPlotH = constraints.maxHeight;
        final tickRowH = widget.showRange ? 22.0 : 4.0;
        final curveH = math.max(24.0, rawPlotH - tickRowH);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Semantics(
                          slider: !widget.isEmpty,
                          label: widget.ariaLabel,
                          value: widget.isEmpty
                              ? 'No data'
                              : '${active.label}, $formattedValue ${active.unit}',
                          child: Focus(
                            onKeyEvent: (_, event) {
                              if (widget.isEmpty ||
                                  event is! KeyDownEvent ||
                                  n <= 1) {
                                return KeyEventResult.ignored;
                              }
                              final key = event.logicalKey;
                              if (key == LogicalKeyboardKey.arrowLeft ||
                                  key == LogicalKeyboardKey.arrowDown) {
                                _selectIndex(idx - 1);
                                return KeyEventResult.handled;
                              }
                              if (key == LogicalKeyboardKey.arrowRight ||
                                  key == LogicalKeyboardKey.arrowUp) {
                                _selectIndex(idx + 1);
                                return KeyEventResult.handled;
                              }
                              if (key == LogicalKeyboardKey.home) {
                                _selectIndex(0);
                                return KeyEventResult.handled;
                              }
                              if (key == LogicalKeyboardKey.end) {
                                _selectIndex(n - 1);
                                return KeyEventResult.handled;
                              }
                              return KeyEventResult.ignored;
                            },
                            child: MouseRegion(
                              cursor: widget.isEmpty
                                  ? SystemMouseCursors.basic
                                  : SystemMouseCursors.precise,
                              onEnter: widget.isEmpty
                                  ? null
                                  : (_) => motion.setEngaged(true),
                              onExit: widget.isEmpty
                                  ? null
                                  : (_) => motion.setEngaged(false),
                              onHover: widget.isEmpty
                                  ? null
                                  : (ev) => _scrubAt(ev.localPosition.dx, plotW),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: widget.isEmpty
                                    ? null
                                    : (d) =>
                                          _scrubAt(d.localPosition.dx, plotW),
                                onHorizontalDragStart: widget.isEmpty
                                    ? null
                                    : (_) => motion.setEngaged(true),
                                onHorizontalDragUpdate: widget.isEmpty
                                    ? null
                                    : (d) =>
                                          _scrubAt(d.localPosition.dx, plotW),
                                onHorizontalDragEnd: widget.isEmpty
                                    ? null
                                    : (_) => motion.setEngaged(false),
                                child: RepaintBoundary(
                                  child: Opacity(
                                    opacity: widget.isEmpty ? 0.36 : 1.0,
                                    child: CustomPaint(
                                      size: Size(plotW, curveH),
                                      painter: _SmoothRibbonPainter(
                                        motion: motion,
                                        waveTension: widget.waveTension,
                                        strokeWidth: widget.strokeWidth,
                                        thresholdNorm:
                                            (!widget.isEmpty &&
                                                widget.thresholdValue != null &&
                                                widget.thresholdValue!.isFinite)
                                            ? ((widget.thresholdValue! -
                                                      domain.min) /
                                                  math.max(
                                                    1.0,
                                                    domain.max - domain.min,
                                                  ))
                                            : null,
                                        thresholdColor: widget.thresholdColor,
                                        showCursor: !widget.isEmpty,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.showRange) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 16,
                          child: AnimatedBuilder(
                            animation: motion,
                            builder: (context, _) {
                              if (widget.isEmpty || n == 0) {
                                return const SizedBox.shrink();
                              }
                              final fx = motion.currentX.clamp(0.0, 1.0);
                              final stampW = math.min(78.0, plotW);
                              final halfStamp = stampW * 0.5;
                              final stampX = (fx * plotW).clamp(
                                halfStamp,
                                math.max(halfStamp, plotW - halfStamp),
                              );
                              double tickOpacity(double at) {
                                final tx = at * plotW;
                                final dist = (tx - stampX).abs() - 34.0;
                                return ((dist - 4.0) / 14.0).clamp(0.0, 1.0);
                              }

                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Opacity(
                                      opacity: tickOpacity(0.0),
                                      child: Text(
                                        widget.points.first.label,
                                        style: EchoWindowsTypography.uiLabel(
                                          size: 10,
                                          color: EchoWindowsColors.ink40,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (n >= 3)
                                    Align(
                                      alignment: Alignment.center,
                                      child: Opacity(
                                        opacity: tickOpacity(0.5),
                                        child: Text(
                                          widget.points[n ~/ 2].label,
                                          style: EchoWindowsTypography.uiLabel(
                                            size: 10,
                                            color: EchoWindowsColors.ink40,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Opacity(
                                      opacity: tickOpacity(1.0),
                                      child: Text(
                                        widget.points.last.label,
                                        style: EchoWindowsTypography.uiLabel(
                                          size: 10,
                                          color: EchoWindowsColors.ink40,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: (stampX - halfStamp).clamp(
                                      0.0,
                                      math.max(0.0, plotW - stampW),
                                    ),
                                    width: stampW,
                                    top: -1,
                                    child: Center(
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minWidth: 42,
                                          maxWidth: 78,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0x94051626),
                                          borderRadius: BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          active.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: EchoWindowsTypography.uiLabel(
                                            size: 9.5,
                                            color: const Color(0xF5F4FAFF),
                                          ).copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.showScale) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 24,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: tickRowH),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final v in scaleTicks)
                            Text(
                              '$v',
                              style: EchoWindowsTypography.uiLabel(
                                size: 10,
                                color: EchoWindowsColors.ink40,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (widget.isEmpty && widget.emptyOverlayText != null)
              Positioned.fill(
                bottom: tickRowH,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC04101B),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: EchoWindowsColors.glassBorder,
                      ),
                    ),
                    child: Text(
                      widget.emptyOverlayText!,
                      style: EchoWindowsTypography.uiLabel(
                        size: 11.5,
                        color: EchoWindowsColors.ink90,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row (.activity-ribbon__header)
        Row(
          children: [
            Expanded(
              child: widget.headerLeading ?? const SizedBox.shrink(),
            ),
            if (showDelta) ...[
              const SizedBox(width: 8),
              _EchoDeltaChip(
                delta: delta,
                isFlat: isFlat,
                isWorse: isWorse,
              ),
            ],
          ],
        ),
        const SizedBox(height: 3),
        // Readout line (.activity-ribbon__line) with smooth digit roll
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            AnimatedSwitcher(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              switchInCurve: EchoWindowsMotion.easeOut,
              transitionBuilder: (child, anim) {
                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.20),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                );
              },
              child: Text(
                formattedValue,
                key: ValueKey<int>(_valueSeq),
                style: EchoWindowsTypography.tabularNum(
                  size: widget.readoutSize,
                  color: EchoWindowsColors.ink,
                ).copyWith(letterSpacing: -1.1),
              ),
            ),
            if (active.unit.isNotEmpty || widget.isEmpty) ...[
              const SizedBox(width: 6),
              Text(
                widget.isEmpty ? 'no data yet' : active.unit,
                style: EchoWindowsTypography.uiLabel(
                  size: 12,
                  color: widget.isEmpty
                      ? EchoWindowsColors.ink40
                      : const Color(0xC7EBF8FF),
                ),
              ),
            ],
            const SizedBox(width: 10),
            Expanded(
              child: AnimatedSwitcher(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: Text(
                  subtitleText,
                  key: ValueKey<int>(_subtitleSeq),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: EchoWindowsTypography.uiLabel(
                    size: 11,
                    color: EchoWindowsColors.ink40,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.height != null)
          SizedBox(height: widget.height, child: plotArea)
        else
          Expanded(child: plotArea),
      ],
    );
  }
}

class _EchoDeltaChip extends StatelessWidget {
  const _EchoDeltaChip({
    required this.delta,
    required this.isFlat,
    required this.isWorse,
  });

  final double delta;
  final bool isFlat;
  final bool isWorse;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = isFlat
        ? (const Color(0x1AE2F2FF), const Color(0xB8E2F2FF))
        : (isWorse
              ? (const Color(0x33FF7E67), const Color(0xFFFFC2B6))
              : (const Color(0x295FC4BC), const Color(0xFFB8EEE8)));

    final icon = isFlat
        ? Icons.horizontal_rule_rounded
        : (delta > 0
              ? Icons.trending_up_rounded
              : Icons.trending_down_rounded);
    final rounded = delta.round();
    final label = '${rounded > 0 ? '+' : ''}$rounded%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: EchoWindowsTypography.uiLabel(
              size: 11,
              color: fg,
            ).copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmoothRibbonPainter extends CustomPainter {
  _SmoothRibbonPainter({
    required this.motion,
    required this.waveTension,
    required this.strokeWidth,
    required this.thresholdNorm,
    required this.thresholdColor,
    required this.showCursor,
  }) : super(repaint: motion);

  final _RibbonMotionController motion;
  final double waveTension;
  final double strokeWidth;
  final double? thresholdNorm;
  final Color thresholdColor;
  final bool showCursor;

  @override
  void paint(Canvas canvas, Size size) {
    final ys = motion.currentNormY;
    if (ys.length < 2 || size.width <= 1 || size.height <= 1) return;

    // 1. Dashed horizontal grid guides (0%, 50%, 100%)
    for (final fy in const [0.0, 0.5, 1.0]) {
      _drawDashedLine(
        canvas,
        y: size.height * fy,
        width: size.width,
        color: const Color(0x29E8F5FF),
      );
    }

    final padY = math.max(3.0, size.height * 0.05);
    final usableH = math.max(1.0, size.height - padY * 2);

    // 2. Optional dashed threshold line
    if (thresholdNorm != null &&
        thresholdNorm! >= 0.0 &&
        thresholdNorm! <= 1.0) {
      final ty = padY + (1.0 - thresholdNorm!) * usableH;
      _drawDashedLine(
        canvas,
        y: ty,
        width: size.width,
        color: thresholdColor.withValues(alpha: 0.42),
      );
    }

    // 3. Build Catmull-Rom path from interpolated Y values
    final pts = <Offset>[
      for (var i = 0; i < ys.length; i++)
        Offset(
          (i / (ys.length - 1)) * size.width,
          padY + (1.0 - ys[i].clamp(0.0, 1.0)) * usableH,
        ),
    ];
    final curve = buildEchoCatmullRom(
      pts,
      waveTension: waveTension,
      height: size.height,
    );

    final fx = motion.currentX.clamp(0.0, 1.0);
    final cursorX = fx * size.width;
    final cursorY = curve.sampleY(fx);
    final color = motion.currentColor;

    // 4. Full muted background curve
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = const Color(0x47EBF8FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 5. Clipped active region up to damped cursor X (area fill + glow + stroke)
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(-4, -8, cursorX + 4, size.height + 16));

    final area = Path.from(curve.path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.50),
            color.withValues(alpha: 0.14),
            color.withValues(alpha: 0.01),
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Soft drop glow behind active line
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = color.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.drawPath(
      curve.path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    if (!showCursor) return;

    // 6. Vertical gradient hairline at cursor X
    canvas.drawLine(
      Offset(cursorX, -2),
      Offset(cursorX, size.height + 3),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.0),
            color.withValues(alpha: 0.72),
            color.withValues(alpha: 0.72),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.28, 0.72, 1.0],
        ).createShader(Rect.fromLTWH(cursorX - 1, -2, 2, size.height + 5)),
    );

    final cursor = Offset(cursorX, cursorY);

    // 7. Gentle idle halo pulse ring (pauses during hover/drag)
    if (!motion.engaged) {
      final p = (motion.pulsePhase / 0.70).clamp(0.0, 1.0);
      if (motion.pulsePhase < 0.70) {
        final eased = Curves.easeOutCubic.transform(p);
        canvas.drawCircle(
          cursor,
          4.25 + 7.5 * eased,
          Paint()..color = color.withValues(alpha: 0.50 * (1.0 - eased)),
        );
      }
    }

    // 8. Active dot with outer shadow halo & crisp dark border ring
    final r = motion.engaged ? 5.25 : 4.25;
    canvas.drawCircle(
      cursor,
      r + 4.5,
      Paint()..color = color.withValues(alpha: 0.26),
    );
    canvas.drawCircle(
      cursor,
      r + 2.0,
      Paint()..color = const Color(0xB808243E),
    );
    canvas.drawCircle(cursor, r, Paint()..color = color);
  }

  void _drawDashedLine(
    Canvas canvas, {
    required double y,
    required double width,
    required Color color,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < width) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 3.0, width), y), paint);
      x += 7.0;
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothRibbonPainter oldDelegate) =>
      oldDelegate.waveTension != waveTension ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.thresholdNorm != thresholdNorm ||
      oldDelegate.thresholdColor != thresholdColor ||
      oldDelegate.showCursor != showCursor ||
      oldDelegate.motion != motion;
}

/// Compact mini-ribbon used in **Your recent sessions** and **History** rows,
/// sharing the exact Catmull-Rom curve, soft vertical area gradient, glow, and
/// active endpoint dot from `ActivityRibbon.tsx`.
class EchoRibbonSparkline extends StatelessWidget {
  const EchoRibbonSparkline({
    super.key,
    required this.values,
    this.color = EchoWindowsColors.aqua,
    this.width = 86,
    this.height = 30,
  });

  final List<double> values;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _MiniRibbonPainter(values: values, color: color),
        ),
      ),
    );
  }
}

class _MiniRibbonPainter extends CustomPainter {
  const _MiniRibbonPainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final raw = values.length >= 2
        ? values
        : const [0.45, 0.56, 0.50, 0.62, 0.58];
    var minV = raw.first;
    var maxV = raw.first;
    for (final v in raw) {
      minV = math.min(minV, v);
      maxV = math.max(maxV, v);
    }
    final range = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);
    final padX = 3.0;
    final padY = 4.0;
    final usableW = math.max(1.0, size.width - padX * 2);
    final usableH = math.max(1.0, size.height - padY * 2);

    // Faint dashed baseline matching ActivityRibbon guides
    final dashPaint = Paint()
      ..color = const Color(0x1FE8F5FF)
      ..strokeWidth = 1;
    var gx = 0.0;
    final gy = size.height * 0.72;
    while (gx < size.width) {
      canvas.drawLine(
        Offset(gx, gy),
        Offset(math.min(gx + 3.0, size.width), gy),
        dashPaint,
      );
      gx += 7.0;
    }

    final pts = <Offset>[
      for (var i = 0; i < raw.length; i++)
        Offset(
          padX + (i / (raw.length - 1)) * usableW,
          padY +
              (1.0 -
                      ((maxV - minV).abs() < 0.001
                          ? 0.5
                          : ((raw[i] - minV) / range).clamp(0.0, 1.0))) *
                  usableH,
        ),
    ];

    final curve = buildEchoCatmullRom(
      pts,
      waveTension: 0.44,
      height: size.height,
    );

    // Area gradient fade
    final area = Path.from(curve.path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.36),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    // Soft glow stroke
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Crisp foreground stroke
    canvas.drawPath(
      curve.path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.85
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Endpoint dot with halo
    final end = pts.last;
    canvas.drawCircle(end, 4.8, Paint()..color = color.withValues(alpha: 0.26));
    canvas.drawCircle(end, 3.2, Paint()..color = const Color(0xB808243E));
    canvas.drawCircle(end, 2.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MiniRibbonPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.values != values;
}
