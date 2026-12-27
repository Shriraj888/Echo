import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';

/// Full-window atmospheric horizon backdrop ported faithfully from `--sky-fade`,
/// `--sea-fade`, `--coral-fade`, `--grain-svg`, and `echo-horizon-rise` in
/// `e:\app-echo\UI reference\extension`.
class EchoHorizonBackground extends StatefulWidget {
  const EchoHorizonBackground({
    super.key,
    required this.tone,
    required this.child,
  });

  final EchoHorizonTone tone;
  final Widget child;

  @override
  State<EchoHorizonBackground> createState() => _EchoHorizonBackgroundState();
}

class _EchoHorizonBackgroundState extends State<EchoHorizonBackground>
    with SingleTickerProviderStateMixin {
  static ui.Image? _grainTile;
  static bool _grainGenerating = false;

  late final AnimationController _riseController;
  late final Animation<double> _riseOffset;
  late final Animation<double> _riseOpacity;

  @override
  void initState() {
    super.initState();
    _riseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _riseOffset = Tween<double>(begin: 0.34, end: 0.0).animate(
      CurvedAnimation(
        parent: _riseController,
        curve: const Cubic(0.3, 0.02, 0.18, 1.0),
      ),
    );
    _riseOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.80, end: 0.98), weight: 55),
      TweenSequenceItem(tween: Tween(begin: 0.98, end: 1.00), weight: 45),
    ]).animate(_riseController);
    _ensureGrainTile();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (EchoWindowsMotion.reduceMotion(context)) {
      _riseController.value = 1.0;
    } else if (_riseController.status == AnimationStatus.dismissed) {
      _riseController.forward();
    }
  }

  @override
  void dispose() {
    _riseController.dispose();
    super.dispose();
  }

  void _ensureGrainTile() {
    if (_grainTile != null || _grainGenerating) return;
    _grainGenerating = true;
    const size = 180;
    final rng = math.Random(42);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();

    // Fine anti-banding film grain approximating `--grain-svg` at 0.038 opacity.
    for (var y = 0; y < size; y += 2) {
      for (var x = 0; x < size; x += 2) {
        final v = rng.nextInt(256);
        final alpha = rng.nextInt(10); // ~0..3.8% visual dithering
        if (alpha == 0) continue;
        paint.color = Color.fromARGB(alpha, v, v, v);
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 2, 2),
          paint,
        );
      }
    }

    final picture = recorder.endRecording();
    picture
        .toImage(size, size)
        .then((img) {
          _grainTile = img;
          _grainGenerating = false;
          if (mounted) setState(() {});
        })
        .catchError((_) {
          _grainGenerating = false;
        });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    return ColoredBox(
      color: EchoWindowsColors.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _riseController,
            builder: (context, _) {
              return FractionalTranslation(
                translation: Offset(0, reduce ? 0 : _riseOffset.value),
                child: Opacity(
                  opacity: reduce ? 1.0 : _riseOpacity.value,
                  child: AnimatedSwitcher(
                    duration: reduce
                        ? Duration.zero
                        : EchoWindowsMotion.horizonCrossFade,
                    child: SizedBox.expand(
                      key: ValueKey(widget.tone),
                      child: CustomPaint(
                        painter: _HorizonPainter(tone: widget.tone),
                        isComplex: true,
                        willChange: false,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (_grainTile != null)
            IgnorePointer(
              child: CustomPaint(
                painter: _GrainPainter(tile: _grainTile!),
                isComplex: true,
                willChange: false,
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _HorizonPainter extends CustomPainter {
  const _HorizonPainter({required this.tone});

  final EchoHorizonTone tone;

  // Eased 15-stop `linear-gradient(to top, ...)` from UI reference tokens.css
  static const _skyColors = [
    Color(0xFFCBDDE2),
    Color(0xFFBCD6E2),
    Color(0xFFA8CFE4),
    Color(0xFF90C3E0),
    Color(0xFF73B4DA),
    Color(0xFF529ECC),
    Color(0xFF3484BD),
    Color(0xFF1E6BA6),
    Color(0xFF10528C),
    Color(0xFF093C6D),
    Color(0xFF062C50),
    Color(0xFF05203A),
    Color(0xFF041525),
    Color(0xFF040C14),
    Color(0xFF05090D),
  ];
  static const _skyStops = [
    0.00,
    0.06,
    0.13,
    0.21,
    0.29,
    0.37,
    0.45,
    0.53,
    0.61,
    0.69,
    0.76,
    0.83,
    0.90,
    0.95,
    1.00,
  ];

  // Eased 12-stop `--sea-fade` ramp
  static const _seaColors = [
    Color(0xFFC9E4E1),
    Color(0xFFB4DAD6),
    Color(0xFF99CFC9),
    Color(0xFF76BEB8),
    Color(0xFF52ABA6),
    Color(0xFF34908D),
    Color(0xFF1F7272),
    Color(0xFF125457),
    Color(0xFF0A3B3F),
    Color(0xFF06262A),
    Color(0xFF041418),
    Color(0xFF04080B),
  ];
  static const _seaStops = [
    0.00,
    0.09,
    0.19,
    0.29,
    0.39,
    0.49,
    0.59,
    0.69,
    0.78,
    0.86,
    0.93,
    1.00,
  ];

  // Eased 12-stop `--coral-fade` ramp
  static const _coralColors = [
    Color(0xFFF0CFC4),
    Color(0xFFE9BAA9),
    Color(0xFFDFA08B),
    Color(0xFFCB7D66),
    Color(0xFFB25E49),
    Color(0xFF924433),
    Color(0xFF723124),
    Color(0xFF522119),
    Color(0xFF371510),
    Color(0xFF200D0B),
    Color(0xFF0F0708),
    Color(0xFF040608),
  ];
  static const _coralStops = [
    0.00,
    0.09,
    0.19,
    0.29,
    0.39,
    0.49,
    0.59,
    0.69,
    0.78,
    0.86,
    0.93,
    1.00,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Base vertical linear gradient (`to top` -> bottomCenter to topCenter)
    final (colors, stops) = switch (tone) {
      EchoHorizonTone.sky => (_skyColors, _skyStops),
      EchoHorizonTone.sea => (_seaColors, _seaStops),
      EchoHorizonTone.coral => (_coralColors, _coralStops),
    };

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: colors,
          stops: stops,
        ).createShader(rect),
    );

    // 2. Layered atmospheric radial ellipses matching CSS layer order
    // (bottom-most CSS layer drawn first, top-most drawn last)
    switch (tone) {
      case EchoHorizonTone.sky:
        // Upper-right & upper-left deep charcoal vignettes
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.94,
          fy: 0.08,
          rx: 0.75,
          ry: 0.48,
          colors: const [Color(0xB802060A), Color(0x00000000)],
          stops: const [0.0, 0.75],
        );
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.06,
          fy: 0.08,
          rx: 0.75,
          ry: 0.48,
          colors: const [Color(0xB802060A), Color(0x00000000)],
          stops: const [0.0, 0.75],
        );
        // Luminous cerulean glow across the middle horizon
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.54,
          fy: 0.56,
          rx: 1.08,
          ry: 0.52,
          colors: const [
            Color(0x9E3894D0),
            Color(0x5C10528A),
            Color(0x00000000),
          ],
          stops: const [0.0, 0.50, 0.82],
        );
        // Bottom-right sea-glass aqua mist
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.86,
          fy: 0.96,
          rx: 0.84,
          ry: 0.50,
          colors: const [
            Color(0xE6C2E4EA),
            Color(0x758CC8DE),
            Color(0x00000000),
          ],
          stops: const [0.0, 0.46, 0.78],
        );
        // Bottom-left pearl mist
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.14,
          fy: 0.98,
          rx: 0.78,
          ry: 0.46,
          colors: const [
            Color(0xE0DAE0E4),
            Color(0x6BBED4DE),
            Color(0x00000000),
          ],
          stops: const [0.0, 0.48, 0.80],
        );

      case EchoHorizonTone.sea:
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.50,
          fy: 0.54,
          rx: 1.02,
          ry: 0.52,
          colors: const [Color(0x942C928E), Color(0x00000000)],
          stops: const [0.0, 0.80],
        );
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.50,
          fy: 0.98,
          rx: 0.88,
          ry: 0.50,
          colors: const [
            Color(0xE6D0EEEA),
            Color(0x757ECAC4),
            Color(0x00000000),
          ],
          stops: const [0.0, 0.48, 0.80],
        );

      case EchoHorizonTone.coral:
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.50,
          fy: 0.54,
          rx: 1.02,
          ry: 0.52,
          colors: const [Color(0x94A43622), Color(0x00000000)],
          stops: const [0.0, 0.80],
        );
        _paintCssEllipse(
          canvas,
          size,
          fx: 0.50,
          fy: 0.98,
          rx: 0.88,
          ry: 0.50,
          colors: const [
            Color(0xE6F4D6CE),
            Color(0x75E2866E),
            Color(0x00000000),
          ],
          stops: const [0.0, 0.48, 0.80],
        );
    }
  }

  /// Renders CSS `radial-gradient(ellipse rx% ry% at fx% fy%, ...)`.
  void _paintCssEllipse(
    Canvas canvas,
    Size size, {
    required double fx,
    required double fy,
    required double rx,
    required double ry,
    required List<Color> colors,
    required List<double> stops,
  }) {
    final cx = fx * size.width;
    final cy = fy * size.height;
    final radX = math.max(1.0, rx * size.width);
    final radY = math.max(1.0, ry * size.height);

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(1.0, radY / radX);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: colors,
        stops: stops,
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radX));
    canvas.drawCircle(Offset.zero, radX, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HorizonPainter oldDelegate) =>
      oldDelegate.tone != tone;
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter({required this.tile});

  final ui.Image tile;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = ui.ImageShader(
        tile,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _GrainPainter oldDelegate) =>
      oldDelegate.tile != tile;
}
