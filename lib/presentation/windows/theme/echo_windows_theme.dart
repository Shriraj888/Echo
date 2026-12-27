import 'package:material_ui/material_ui.dart';

/// Atmospheric horizon mood synchronized with session state and recap tier.
enum EchoHorizonTone { sky, sea, coral }

/// Design tokens and dark [ThemeData] for the Windows desktop UI using Echo's
/// signature deep-abyss, sky-cerulean, aqua, and coral horizon palette paired
/// with the slim-rail bento analytics layout.
abstract final class EchoWindowsColors {
  // Deep horizon canvas & sleek translucent sapphire-glass icon rail
  static const Color canvas = Color(0xFF04080B);
  static const Color railBg = Color(0x9E081B2E); // rgba(8, 27, 46, 0.62)
  static const Color railActiveBg = Color(0x3D62AEF0); // cerulean pill highlight
  static const Color railBorder = Color(0x38D6EEFF);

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

  // Cohesive light-on-dark surface aliases inside the dark smoked bento cards
  static const Color creamInk = Color(0xFFF2F8FC);
  static const Color creamInkMuted = Color(0xB8E2F1FA);
  static const Color creamInkLine = Color(0x26D4ECFC);

  // Cool icy white primary conversion pills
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

  // Micro semantic dots & chart series harmonized to Echo's ocean-horizon palette
  static const Color dotBlue = Color(0xFF62AEF0); // sky cerulean
  static const Color dotRose = Color(0xFFA7B8FF); // cool periwinkle
  static const Color dotSage = Color(0xFFB2EBE4); // luminous sea-glass mint
  static const Color dotMint = Color(0xFF5FC4BC); // semantic aqua
  static const Color dotAmber = Color(0xFF7EC9FF); // icy sky highlight
  static const Color dotPeach = Color(0xFFFF8670); // soft coral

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

  // Luminous frosted sea-glass surfaces (lets Echo's blue horizon glow through)
  static const Color glassBg = Color(0x52123554); // rgba(18, 53, 84, 0.32)
  static const Color glassBgDeep = Color(0x660E2A45); // rgba(14, 42, 69, 0.40)
  static const Color glassBgSoft = Color(0x1FD6EEFF); // rgba(214, 238, 255, 0.12)
  static const Color glassBgHover = Color(0x30D6EEFF); // rgba(214, 238, 255, 0.19)
  static const Color glassBorder = Color(0x38D6EEFF); // rgba(214, 238, 255, 0.22)
  static const Color glassBorderStrong = Color(0x57E8F6FF); // rgba(232, 246, 255, 0.34)
  static const Color glassHighlight = Color(0x47F2FAFF); // rgba(242, 250, 255, 0.28)
  static const Color glassAccentBg = Color(0x6E12487A); // luminous cerulean glass

  // Frosted sapphire-slate card surface matching upper & lower horizon zones
  static const Color mistCardBg = Color(0x66123350);
  static const Color mistCardBorder = Color(0x3BD6EEFF);
  static const Color mistCtaBg = Color(0xFFEEF6FB);
  static const Color mistCtaHover = Color(0xFFFFFFFF);
  static const Color mistSecondaryBg = Color(0x26D6EEFF);
  static const Color mistSecondaryHover = Color(0x3BD6EEFF);

  // Primary bento cards & crisp airy frosted inset rows
  static const Color surfaceBento = Color(0x6B102E4A); // rgba(16, 46, 74, 0.42)
  static const Color surfaceBentoSolid = Color(0xFF123250);
  static const Color surfaceBentoElevated = Color(0x80184369);
  static const Color surfaceRow = Color(0x26E0F2FF); // airy icy frosted row
  static const Color surfaceRowHover = Color(0x38E0F2FF);
  static const Color surfaceInset = Color(0x470C243B); // translucent recessed slot
  static const Color navScrolledBg = railBg;
  static const Color dialogBg = Color(0xE00C2238);

  // Input fill
  static const Color inputBg = Color(0x470A2036);
  static const Color inputHoverBg = Color(0x5C0E2A45);
  static const Color inputFocusBg = Color(0x70123554);

  // Echo signature React Bits <SignalOrb /> blue palette
  static const Color orbPrimaryTint = Color(0xFF2852F5);
  static const Color orbPrimaryLight = Color(0xFF7EC9FF);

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

  // Clean geometric sans display styling preserving the redesigned bento look.
  static const String display = 'Segoe UI Variable';
  static const List<String> displayFallback = [
    'Segoe UI',
    'Inter',
    'Arial',
  ];

  static const String mono = 'Cascadia Code';
  static const List<String> monoFallback = [
    'Cascadia Mono',
    'Consolas',
    'Courier New',
  ];

  static TextStyle displayHero({double size = 44, Color color = EchoWindowsColors.ink}) =>
      TextStyle(
        fontFamily: display,
        fontFamilyFallback: displayFallback,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.06,
        letterSpacing: -1.1,
        color: color,
      );

  static TextStyle displayHeading({double size = 30, Color color = EchoWindowsColors.ink}) =>
      TextStyle(
        fontFamily: display,
        fontFamilyFallback: displayFallback,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.7,
        color: color,
      );

  static TextStyle editorialQuote({double size = 16.5, Color color = EchoWindowsColors.ink90}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.48,
        letterSpacing: -0.15,
        color: color,
      );

  static TextStyle uiTitle({double size = 17, Color color = EchoWindowsColors.ink}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle uiBody({double size = 13.5, Color color = EchoWindowsColors.ink60}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1.46,
        color: color,
      );

  static TextStyle uiLabel({double size = 12, Color color = EchoWindowsColors.ink60}) =>
      TextStyle(
        fontFamily: sans,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.25,
        letterSpacing: 0.1,
        color: color,
      );

  static TextStyle tabularNum({
    double size = 48,
    FontWeight weight = FontWeight.w700,
    Color color = EchoWindowsColors.ink,
  }) =>
      TextStyle(
        fontFamily: display,
        fontFamilyFallback: displayFallback,
        fontSize: size,
        fontWeight: weight,
        height: 1.0,
        letterSpacing: -1.4,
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
        displaySmall: EchoWindowsTypography.tabularNum(size: 40),
        headlineMedium: EchoWindowsTypography.displayHeading(size: 30),
        headlineSmall: EchoWindowsTypography.displayHeading(size: 22),
        titleLarge: EchoWindowsTypography.uiTitle(size: 19),
        titleMedium: EchoWindowsTypography.uiTitle(size: 16),
        titleSmall: EchoWindowsTypography.uiTitle(size: 14),
        bodyLarge: EchoWindowsTypography.uiBody(size: 14.5, color: EchoWindowsColors.ink90),
        bodyMedium: EchoWindowsTypography.uiBody(size: 13.5, color: EchoWindowsColors.ink90),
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
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EchoWindowsColors.ink12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EchoWindowsColors.ink12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EchoWindowsColors.accentLine, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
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
          borderRadius: BorderRadius.circular(10),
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
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: EchoWindowsColors.glassBorderStrong),
        ),
      ),
    );
  }
}
