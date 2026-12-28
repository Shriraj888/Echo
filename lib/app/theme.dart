import 'package:material_ui/material_ui.dart';

/// Echo visual tokens mirrored from `Echo/web/src/styles/tokens.css` and
/// refined with borderless tonal layering and sculptural rounded geometry.
abstract final class EchoPalette {
  // Core atmospheric canvas & ink hierarchy
  static const Color canvas = Color(0xFF04080B);
  static const Color ink = Color(0xFFF2F8FC);
  static const Color ink95 = Color(0xF5F2F8FC);
  static const Color ink90 = Color(0xE6F2F8FC);
  static const Color ink60 = Color(0xB8E2F1FA);
  static const Color ink40 = Color(0x80D2E8F6);
  static const Color ink20 = Color(0x3DD4ECFC);
  static const Color ink12 = Color(0x1ED4ECFC);
  static const Color ink08 = Color(0x14D4ECFC);
  static const Color ink04 = Color(0x0AD4ECFC);

  // Adaptive abyss ink (for Echo's luminous misty focal card & mist surfaces)
  static const Color abyssInk = Color(0xFF071926);
  static const Color abyssInkMuted = Color(0xAB071926);
  static const Color abyssInkSubtle = Color(0x78071926);
  static const Color abyssInkLine = Color(0x1A071926);

  // Signature sky-cerulean accent
  static const Color accent = Color(0xFF62AEF0);
  static const Color accentSolid = Color(0xFF0075DE);
  static const Color accentInk = Color(0xFF041524);
  static const Color accentSoft = Color(0x2862AEF0);
  static const Color accentLine = Color(0x5284C6FA);
  static const Color accentText = Color(0xFFCFE9FF);

  // Sea-glass aqua (accept / on-task / clean sweep / break)
  static const Color aqua = Color(0xFF5FC4BC);
  static const Color aquaSoft = Color(0x285FC4BC);
  static const Color aquaLine = Color(0x478EDED6);
  static const Color aquaText = Color(0xFFC6F2EC);

  // Dusk coral (reject / drift / error / destructive)
  static const Color coral = Color(0xFFF64932);
  static const Color coralSolid = Color(0xFFE32D14);
  static const Color coralSoft = Color(0x30F64932);
  static const Color coralLine = Color(0x52FF8670);
  static const Color coralText = Color(0xFFFFCBC0);

  // Primary luminous neutral button & mist focal card surface
  static const Color charcoal = Color(0xFFEEF6FB);
  static const Color btnInk = Color(0xFF061826);
  static const Color mistCard = Color(0xFFE8F2F8);
  static const Color mistCardSub = Color(0xD6CEE2EE);

  // Borderless tonal glass surfaces (layered by opacity, not heavy outlines)
  static const Color glassBg = Color(0x6E071826);
  static const Color glassBgDeep = Color(0x9404101B);
  static const Color glassBgElevated = Color(0x1BD6EEFF);
  static const Color glassBgSoft = Color(0x12D6EEFF);
  static const Color glassBgHover = Color(0x1ED6EEFF);
  static const Color glassBorder = Color(0x14D6EEFF);
  static const Color glassBorderStrong = Color(0x28E0F4FF);
  static const Color glassHighlight = Color(0x1FECF8FF);

  // Legacy alias kept for clean references
  static const Color mistBg = Color(0xEBECF6FA);
  static const Color mistBorder = Color(0x1A071926);

  // Sculptural radii (softer squircles, zero boxy edges)
  static const double radiusSm = 10;
  static const double radiusBtn = 14;
  static const double radiusCard = 24;
  static const double radiusPanel = 28;
  static const double radiusPill = 9999;

  // Bundled offline typefaces (zero fallback to Roboto / Segoe UI)
  static const String displayFamily = 'PlusJakartaSans';
  static const String serifFamily = 'InstrumentSerif';
  static const String monoFallback = 'monospace';
}

/// Editorial, display, and numeric text styles using `PlusJakartaSans` and
/// `InstrumentSerif`.
abstract final class EchoText {
  /// Crisp editorial serif for headlines and Echo's spoken voice quotes.
  static TextStyle serif(
    BuildContext context, {
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.12,
    double letterSpacing = -0.4,
    Color color = EchoPalette.ink,
    bool italic = false,
  }) {
    return TextStyle(
      fontFamily: EchoPalette.serifFamily,
      fontSize: fontSize * 1.12,
      fontWeight: fontWeight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// Confident geometric display heading (`PlusJakartaSans`).
  static TextStyle display(
    BuildContext context, {
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.16,
    double letterSpacing = -0.9,
    Color color = EchoPalette.ink,
  }) {
    return TextStyle(
      fontFamily: EchoPalette.displayFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// Airy oversized light numeral style matching modern editorial dashboards.
  static TextStyle numeral({
    double fontSize = 48,
    FontWeight fontWeight = FontWeight.w300,
    double height = 1.0,
    double letterSpacing = -2.2,
    Color color = EchoPalette.ink,
  }) {
    return TextStyle(
      fontFamily: EchoPalette.displayFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle tabular(TextStyle base) {
    return base.copyWith(
      fontFamily: base.fontFamily ?? EchoPalette.displayFamily,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

/// Echo's atmospheric midnight-cerulean-to-mist theme for Windows & Android.
abstract final class EchoTheme {
  static ThemeData dark() => _buildDark();
  static ThemeData light() => _buildDark();

  static ThemeData _buildDark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: EchoPalette.accent,
      onPrimary: EchoPalette.accentInk,
      primaryContainer: Color(0xFF0B375E),
      onPrimaryContainer: EchoPalette.accentText,
      secondary: EchoPalette.aqua,
      onSecondary: EchoPalette.abyssInk,
      secondaryContainer: Color(0xFF124646),
      onSecondaryContainer: EchoPalette.aquaText,
      tertiary: EchoPalette.charcoal,
      onTertiary: EchoPalette.btnInk,
      tertiaryContainer: Color(0x1FD6EEFF),
      onTertiaryContainer: EchoPalette.ink,
      error: EchoPalette.coral,
      onError: Colors.white,
      errorContainer: Color(0xFF471811),
      onErrorContainer: EchoPalette.coralText,
      surface: EchoPalette.canvas,
      onSurface: EchoPalette.ink95,
      surfaceContainerLowest: Color(0xFF03070A),
      surfaceContainerLow: Color(0xFF05111C),
      surfaceContainer: Color(0xFF071726),
      surfaceContainerHigh: Color(0xFF0C2236),
      surfaceContainerHighest: Color(0xFF14314A),
      onSurfaceVariant: EchoPalette.ink60,
      outline: EchoPalette.glassBorderStrong,
      outlineVariant: EchoPalette.ink12,
      shadow: Color(0x8800060E),
      scrim: Color(0x99020810),
      inverseSurface: EchoPalette.charcoal,
      onInverseSurface: EchoPalette.btnInk,
      inversePrimary: EchoPalette.accentSolid,
    );

    final baseText = Typography.whiteMountainView.apply(
      fontFamily: EchoPalette.displayFamily,
      bodyColor: EchoPalette.ink95,
      displayColor: EchoPalette.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: EchoPalette.displayFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: EchoPalette.canvas,
      textTheme: baseText.copyWith(
        displaySmall: baseText.displaySmall?.copyWith(
          fontWeight: FontWeight.w400,
          letterSpacing: -1.8,
          color: EchoPalette.ink,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -1.1,
          color: EchoPalette.ink,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.7,
          color: EchoPalette.ink,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          color: EchoPalette.ink,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: EchoPalette.ink,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
          color: EchoPalette.ink90,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: EchoPalette.ink90,
          height: 1.5,
          letterSpacing: -0.1,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: EchoPalette.ink90,
          height: 1.48,
          letterSpacing: -0.05,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          color: EchoPalette.ink60,
          height: 1.45,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
          color: EchoPalette.ink90,
        ),
        labelMedium: baseText.labelMedium?.copyWith(
          fontWeight: FontWeight.w500,
          color: EchoPalette.ink60,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          color: EchoPalette.ink40,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: EchoPalette.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: EchoPalette.glassBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusCard),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xF0081624),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusPanel),
          side: const BorderSide(color: EchoPalette.glassBorderStrong),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: EchoPalette.displayFamily,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: EchoPalette.ink,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: EchoPalette.displayFamily,
          fontSize: 14,
          height: 1.5,
          color: EchoPalette.ink60,
        ),
      ),
      // Sweeping obsidian bottom nav with luminous mist pill indicator
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 68,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        indicatorColor: EchoPalette.charcoal,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? EchoPalette.btnInk : EchoPalette.ink60,
            size: 21,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: EchoPalette.displayFamily,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: -0.1,
            color: selected ? EchoPalette.ink : EchoPalette.ink60,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: const Color(0x88030A11),
        indicatorColor: EchoPalette.charcoal,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
        ),
        selectedIconTheme: const IconThemeData(
          color: EchoPalette.btnInk,
          size: 21,
        ),
        unselectedIconTheme: const IconThemeData(
          color: EchoPalette.ink60,
          size: 21,
        ),
        selectedLabelTextStyle: const TextStyle(
          fontFamily: EchoPalette.displayFamily,
          color: EchoPalette.ink,
          fontWeight: FontWeight.w600,
          fontSize: 14,
          letterSpacing: -0.2,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontFamily: EchoPalette.displayFamily,
          color: EchoPalette.ink60,
          fontWeight: FontWeight.w500,
          fontSize: 14,
          letterSpacing: -0.1,
        ),
        useIndicator: true,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x4D020A12),
        hintStyle: const TextStyle(color: EchoPalette.ink40),
        labelStyle: const TextStyle(color: EchoPalette.ink60),
        floatingLabelStyle: const TextStyle(color: EchoPalette.accentText),
        counterStyle: const TextStyle(color: EchoPalette.ink40, fontSize: 11.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: EchoPalette.accentLine,
            width: 1.2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: EchoPalette.coralLine),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          backgroundColor: EchoPalette.charcoal,
          foregroundColor: EchoPalette.btnInk,
          disabledBackgroundColor: EchoPalette.ink12,
          disabledForegroundColor: EchoPalette.ink40,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          ),
          textStyle: const TextStyle(
            fontFamily: EchoPalette.displayFamily,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          foregroundColor: EchoPalette.ink95,
          backgroundColor: EchoPalette.glassBgSoft,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          ),
          textStyle: const TextStyle(
            fontFamily: EchoPalette.displayFamily,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            letterSpacing: -0.15,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EchoPalette.accentText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          ),
          textStyle: const TextStyle(
            fontFamily: EchoPalette.displayFamily,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return EchoPalette.charcoal;
            }
            return const Color(0x47020A12);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return EchoPalette.btnInk;
            }
            return EchoPalette.ink60;
          }),
          side: WidgetStateProperty.all(BorderSide.none),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
            ),
          ),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          ),
          textStyle: WidgetStateProperty.resolveWith((states) {
            return TextStyle(
              fontFamily: EchoPalette.displayFamily,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              fontSize: 13,
              letterSpacing: -0.15,
            );
          }),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: EchoPalette.glassBgSoft,
        selectedColor: EchoPalette.charcoal,
        disabledColor: EchoPalette.ink04,
        side: BorderSide.none,
        labelStyle: const TextStyle(
          fontFamily: EchoPalette.displayFamily,
          color: EchoPalette.ink90,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: EchoPalette.displayFamily,
          color: EchoPalette.btnInk,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoPalette.ink;
          return EchoPalette.ink60;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return EchoPalette.accentSolid;
          }
          return const Color(0x52020A12);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoPalette.accent;
          return const Color(0x47020A12);
        }),
        checkColor: WidgetStateProperty.all(EchoPalette.accentInk),
        side: const BorderSide(color: EchoPalette.glassBorderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      dividerTheme: const DividerThemeData(
        color: EchoPalette.ink08,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        textColor: EchoPalette.ink95,
        iconColor: EchoPalette.ink60,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
        ),
      ),
    );
  }
}
