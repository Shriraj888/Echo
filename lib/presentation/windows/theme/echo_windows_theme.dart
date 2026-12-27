import 'package:material_ui/material_ui.dart';

/// Atmospheric horizon mood synchronized with session state and recap tier.
enum EchoHorizonTone { sky, sea, coral }

/// Design tokens and dark [ThemeData] for the Windows desktop UI, adapted from
/// `E:\Echo\extension\src\styles\theme.css` and `E:\Echo\web\src\styles\tokens.css`.
abstract final class EchoWindowsColors {
  // Deep horizon canvas
  static const Color canvas = Color(0xFF04080B);

  // Light ink hierarchy (dark/cobalt upper zones & smoked glass cards)
  static const Color ink = Color(0xFFF2F8FC);
  static const Color ink95 = Color(0xF5F2F8FC); // ~0.96
  static const Color ink90 = Color(0xE6F2F8FC); // 0.90
  static const Color ink60 = Color(0xB8E2F1FA); // 0.72
  static const Color ink40 = Color(0x80D2E8F6); // 0.50
  static const Color ink20 = Color(0x3DD4ECFC); // 0.24
  static const Color ink12 = Color(0x26D4ECFC); // 0.15
  static const Color ink08 = Color(0x1AD4ECFC); // 0.10
  static const Color ink04 = Color(0x0FD4ECFC); // 0.06

  // Adaptive abyss ink (for controls sitting over the bright misty bottom zone)
  static const Color creamInk = Color(0xFF071926);
  static const Color creamInkMuted = Color(0xB8071926); // 0.72
  static const Color creamInkLine = Color(0x24071926); // 0.14

  // Cool neutrals & conversion pills
  static const Color charcoal = Color(0xFFEEF6FB);
  static const Color btnInk = Color(0xFF061826);
  static const Color stone = Color(0xA3CEE4F2); // 0.64
  static const Color graphite = Color(0xCCE0F0FA); // 0.80

  // Signature sky-cerulean accent
  static const Color accent = Color(0xFF62AEF0);
  static const Color accentSolid = Color(0xFF0075DE);
  static const Color accentInk = Color(0xFF041524);
  static const Color accentSoft = Color(0x2E62AEF0); // 0.18
  static const Color accentLine = Color(0x7084C6FA); // 0.44
  static const Color accentText = Color(0xFFCFE9FF);

  // Semantic aqua (on-task / accept / ready / connected)
  static const Color aqua = Color(0xFF5FC4BC);
  static const Color aquaSoft = Color(0x2E5FC4BC); // 0.18
  static const Color aquaLine = Color(0x5C8EDED6); // 0.36
  static const Color aquaText = Color(0xFFC6F2EC);

  // Semantic coral / vermillion (drifting / reject / closing / error)
  static const Color coral = Color(0xFFF64932);
  static const Color coralSoft = Color(0x38F64932); // 0.22
  static const Color coralLine = Color(0x70FF8670); // 0.44
  static const Color vermillion = Color(0xFFE32D14);
  static const Color coralText = Color(0xFFFFCBC0);

  // Smoked midnight glass surfaces (extension)
  static const Color glassBg = Color(0x6105121E); // rgba(5, 18, 30, 0.38)
  static const Color glassBgDeep = Color(0x80030C16); // rgba(3, 12, 22, 0.50)
  static const Color glassBgSoft = Color(0x12D6EEFF); // rgba(214, 238, 255, 0.07)
  static const Color glassBgHover = Color(0x21D6EEFF); // rgba(214, 238, 255, 0.13)
  static const Color glassBorder = Color(0x29D6EEFF); // rgba(214, 238, 255, 0.16)
  static const Color glassBorderStrong = Color(0x47E0F4FF); // rgba(224, 244, 255, 0.28)
  static const Color glassHighlight = Color(0x24ECF8FF); // rgba(236, 248, 255, 0.14)
  static const Color glassAccentBg = Color(0x7A083056); // rgba(8, 48, 86, 0.48)

  // Adaptive frosted mist card (sits over bright misty bottom)
  static const Color mistCardBg = Color(0x5CE8F4F8); // rgba(232, 244, 248, 0.36)
  static const Color mistCardBorder = Color(0x24071926);
  static const Color mistCtaBg = Color(0xE0051826); // rgba(5, 24, 38, 0.88)
  static const Color mistCtaHover = Color(0xF2082438);
  static const Color mistSecondaryBg = Color(0x1F071926); // rgba(7, 25, 38, 0.12)
  static const Color mistSecondaryHover = Color(0x33071926);

  // Adaptive smoked glass surfaces letting the horizon linear gradient breathe through
  static const Color surfaceBento = Color(0x8F05121E); // rgba(5, 18, 30, 0.56)
  static const Color surfaceBentoSolid = Color(0xFF111317);
  static const Color surfaceBentoElevated = Color(0xA60D1C2C);
  static const Color surfaceInset = Color(0x6B030C16); // rgba(3, 12, 22, 0.42)
  static const Color navScrolledBg = Color(0x8005121E); // rgba(5, 18, 30, 0.50)
  static const Color dialogBg = Color(0xE6081624); // rgba(8, 22, 36, 0.90)

  // Input fill
  static const Color inputBg = Color(0x57030C16); // rgba(3, 12, 22, 0.34)
  static const Color inputHoverBg = Color(0x70030C16);
  static const Color inputFocusBg = Color(0x85030C16);

  // React Bits <SignalOrb /> default palette for idle, listening, thinking, speaking
  static const Color orbPrimaryTint = Color(0xFF2852F5);
  static const Color orbPrimaryLight = Color(0xFF7EC9FF);

  // Orb color palettes
  static const (Color, Color) orbDefault = (orbPrimaryTint, orbPrimaryLight);
  static const (Color, Color) orbListening = (orbPrimaryTint, orbPrimaryLight);
  static const (Color, Color) orbThinking = (orbPrimaryTint, orbPrimaryLight);
  static const (Color, Color) orbSpeaking = (orbPrimaryTint, orbPrimaryLight);
  static const (Color, Color) orbAccept = (Color(0xFF2D8F8B), Color(0xFFB2EBE4));
  static const (Color, Color) orbReject = (Color(0xFFC94A34), Color(0xFFFFB8AA));
  static const (Color, Color) orbSubdued = (Color(0xFF4E6373), Color(0xFFB8CAD6));
}

abstract final class EchoWindowsTypography {
  static const String sans = 'Segoe UI';
  static const List<String> sansFallback = [
    'Segoe UI Variable',
    'Inter',
    'Arial',
  ];

  static const String serif = 'Georgia';
  static const List<String> serifFallback = [
    'Source Serif 4',
    'Palatino Linotype',
    'Times New Roman',
  ];

  static const String mono = 'Cascadia Code';
  static const List<String> monoFallback = [
    'Cascadia Mono',
    'Consolas',
    'Courier New',
  ];

  static TextStyle displayHero({double size = 44, Color color = EchoWindowsColors.ink}) =>
      TextStyle(
        fontFamily: serif,
        fontFamilyFallback: serifFallback,
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.05,
        letterSpacing: -0.9,
        color: color,
      );

  static TextStyle displayHeading({double size = 32, Color color = EchoWindowsColors.ink}) =>
      TextStyle(
        fontFamily: serif,
        fontFamilyFallback: serifFallback,
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.1,
        letterSpacing: -0.6,
        color: color,
      );

  static TextStyle editorialQuote({double size = 17, Color color = EchoWindowsColors.ink90}) =>
      TextStyle(
        fontFamily: serif,
        fontFamilyFallback: serifFallback,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1.5,
        letterSpacing: -0.1,
        color: color,
      );

  static TextStyle uiTitle({double size = 18, Color color = EchoWindowsColors.ink}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle uiBody({double size = 14, Color color = EchoWindowsColors.ink60}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1.48,
        color: color,
      );

  static TextStyle uiLabel({double size = 12, Color color = EchoWindowsColors.ink60}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.25,
        letterSpacing: 0.15,
        color: color,
      );

  static TextStyle tabularNum({
    double size = 54,
    FontWeight weight = FontWeight.w700,
    Color color = EchoWindowsColors.ink,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: weight,
        height: 1.0,
        letterSpacing: -1.8,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle monoText({double size = 12.5, Color color = EchoWindowsColors.ink90}) =>
      TextStyle(
        fontFamily: mono,
        fontFamilyFallback: monoFallback,
        fontSize: size,
        height: 1.4,
        color: color,
      );
}

abstract final class EchoWindowsMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration springDuration = Duration(milliseconds: 280);
  static const Duration horizonCrossFade = Duration(milliseconds: 560);
  static const Duration horizonRise = Duration(milliseconds: 1800);

  static const Curve easeOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeSpring = Cubic(0.34, 1.32, 0.64, 1.0);

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

abstract final class EchoWindowsTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: EchoWindowsColors.accent,
      onPrimary: EchoWindowsColors.accentInk,
      primaryContainer: EchoWindowsColors.glassAccentBg,
      onPrimaryContainer: EchoWindowsColors.accentText,
      secondary: EchoWindowsColors.aqua,
      onSecondary: EchoWindowsColors.accentInk,
      secondaryContainer: EchoWindowsColors.aquaSoft,
      onSecondaryContainer: EchoWindowsColors.aquaText,
      error: EchoWindowsColors.coral,
      onError: Colors.white,
      errorContainer: EchoWindowsColors.coralSoft,
      onErrorContainer: EchoWindowsColors.coralText,
      surface: EchoWindowsColors.canvas,
      onSurface: EchoWindowsColors.ink95,
      surfaceContainerHighest: EchoWindowsColors.surfaceBentoElevated,
      onSurfaceVariant: EchoWindowsColors.ink60,
      outline: EchoWindowsColors.glassBorderStrong,
      outlineVariant: EchoWindowsColors.glassBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: EchoWindowsColors.canvas,
      fontFamily: EchoWindowsTypography.sans,
      fontFamilyFallback: EchoWindowsTypography.sansFallback,
      textTheme: TextTheme(
        displaySmall: EchoWindowsTypography.tabularNum(size: 42),
        headlineMedium: EchoWindowsTypography.displayHeading(size: 32),
        headlineSmall: EchoWindowsTypography.displayHeading(size: 24),
        titleLarge: EchoWindowsTypography.uiTitle(size: 20),
        titleMedium: EchoWindowsTypography.uiTitle(size: 16),
        titleSmall: EchoWindowsTypography.uiTitle(size: 14),
        bodyLarge: EchoWindowsTypography.uiBody(size: 15, color: EchoWindowsColors.ink90),
        bodyMedium: EchoWindowsTypography.uiBody(size: 14, color: EchoWindowsColors.ink90),
        bodySmall: EchoWindowsTypography.uiBody(size: 12.5, color: EchoWindowsColors.ink60),
        labelLarge: EchoWindowsTypography.uiLabel(size: 13.5, color: EchoWindowsColors.ink95),
        labelMedium: EchoWindowsTypography.uiLabel(size: 12, color: EchoWindowsColors.ink60),
        labelSmall: EchoWindowsTypography.uiLabel(size: 11, color: EchoWindowsColors.stone),
      ),
      dividerTheme: const DividerThemeData(
        color: EchoWindowsColors.ink08,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EchoWindowsColors.inputBg,
        hintStyle: const TextStyle(color: EchoWindowsColors.ink40),
        labelStyle: const TextStyle(color: EchoWindowsColors.ink60),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EchoWindowsColors.ink12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EchoWindowsColors.ink12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EchoWindowsColors.accentLine, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EchoWindowsColors.coralLine),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoWindowsColors.accentInk;
          return EchoWindowsColors.ink60;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoWindowsColors.accent;
          return EchoWindowsColors.ink12;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoWindowsColors.accent;
          return EchoWindowsColors.ink20;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoWindowsColors.accent;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(EchoWindowsColors.accentInk),
        side: const BorderSide(color: EchoWindowsColors.ink40, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: EchoWindowsColors.dialogBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: EchoWindowsColors.glassBorder),
        ),
        textStyle: EchoWindowsTypography.uiLabel(size: 12, color: EchoWindowsColors.ink95),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(const Color(0x3DD6EEFF)),
        radius: const Radius.circular(999),
        thickness: WidgetStateProperty.all(6),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: EchoWindowsColors.dialogBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: EchoWindowsColors.glassBorderStrong),
        ),
      ),
    );
  }
}
