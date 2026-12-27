import 'package:material_ui/material_ui.dart';

/// Echo visual tokens mirrored faithfully from `Echo/web/src/styles/tokens.css`
/// and `Echo/extension/src/styles/theme.css`.
abstract final class EchoPalette {
  // Core atmospheric canvas & ink hierarchy
  static const Color canvas = Color(0xFF04080B);
  static const Color ink = Color(0xFFF2F8FC);
  static const Color ink95 = Color(0xF5F2F8FC);
  static const Color ink90 = Color(0xE6F2F8FC);
  static const Color ink60 = Color(0xB8E2F1FA);
  static const Color ink40 = Color(0x80D2E8F6);
  static const Color ink20 = Color(0x3DD4ECFC);
  static const Color ink12 = Color(0x26D4ECFC);
  static const Color ink08 = Color(0x1AD4ECFC);
  static const Color ink04 = Color(0x0FD4ECFC);

  // Adaptive abyss ink (for surfaces over the misty bottom or high-contrast buttons)
  static const Color abyssInk = Color(0xFF071926);
  static const Color abyssInkMuted = Color(0xBD071926);
  static const Color abyssInkSubtle = Color(0x8F071926);
  static const Color abyssInkLine = Color(0x24071926);

  // Signature sky-cerulean accent
  static const Color accent = Color(0xFF62AEF0);
  static const Color accentSolid = Color(0xFF0075DE);
  static const Color accentInk = Color(0xFF041524);
  static const Color accentSoft = Color(0x2E62AEF0);
  static const Color accentLine = Color(0x7084C6FA);
  static const Color accentText = Color(0xFFCFE9FF);

  // Sea-glass aqua (accept / on-task / clean sweep / break)
  static const Color aqua = Color(0xFF5FC4BC);
  static const Color aquaSoft = Color(0x2E5FC4BC);
  static const Color aquaLine = Color(0x5C8EDED6);
  static const Color aquaText = Color(0xFFC6F2EC);

  // Dusk coral (reject / drift / error / destructive)
  static const Color coral = Color(0xFFF64932);
  static const Color coralSolid = Color(0xFFE32D14);
  static const Color coralSoft = Color(0x38F64932);
  static const Color coralLine = Color(0x70FF8670);
  static const Color coralText = Color(0xFFFFCBC0);

  // Primary luminous neutral button surface
  static const Color charcoal = Color(0xFFEEF6FB);
  static const Color btnInk = Color(0xFF061826);

  // Adaptive smoked midnight-glass surfaces
  static const Color glassBg = Color(0x8005121E);
  static const Color glassBgDeep = Color(0xA6030C16);
  static const Color glassBgSoft = Color(0x14D6EEFF);
  static const Color glassBgHover = Color(0x21D6EEFF);
  static const Color glassBorder = Color(0x2BD6EEFF);
  static const Color glassBorderStrong = Color(0x47E0F4FF);
  static const Color glassHighlight = Color(0x24ECF8FF);

  // Light mist frosted surface (matches `.card-cream-adaptive`)
  static const Color mistBg = Color(0xA6ECF6FA);
  static const Color mistBorder = Color(0x29071926);

  // Radii
  static const double radiusSm = 8;
  static const double radiusBtn = 12;
  static const double radiusCard = 18;
  static const double radiusPanel = 24;
  static const double radiusPill = 9999;

  // Typography helpers
  static const String serifFallback = 'Georgia';
  static const String monoFallback = 'monospace';
}

/// Editorial & numeric text styles aligned with Echo's Inter + Source Serif 4 pairing.
abstract final class EchoText {
  static TextStyle serif(
    BuildContext context, {
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.2,
    double letterSpacing = -0.5,
    Color color = EchoPalette.ink,
  }) {
    return TextStyle(
      fontFamily: EchoPalette.serifFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle tabular(TextStyle base) {
    return base.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

/// Echo's atmospheric midnight-cerulean-to-mist theme for Windows & Android.
abstract final class EchoTheme {
  static ThemeData dark() => _buildDark();

  /// Light fallback mirrors Echo's misty cerulean daylight ramp.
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
      bodyColor: EchoPalette.ink95,
      displayColor: EchoPalette.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: EchoPalette.canvas,
      textTheme: baseText.copyWith(
        displaySmall: baseText.displaySmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -1.4,
          color: EchoPalette.ink,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.9,
          color: EchoPalette.ink,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          color: EchoPalette.ink,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: EchoPalette.ink,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: EchoPalette.ink,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: EchoPalette.ink90,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: EchoPalette.ink90,
          height: 1.5,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: EchoPalette.ink90,
          height: 1.48,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          color: EchoPalette.ink60,
          height: 1.45,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          color: EchoPalette.ink90,
        ),
        labelMedium: baseText.labelMedium?.copyWith(
          fontWeight: FontWeight.w500,
          color: EchoPalette.ink60,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          color: EchoPalette.ink40,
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
          side: const BorderSide(color: EchoPalette.glassBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xEC081624),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusCard),
          side: const BorderSide(color: EchoPalette.glassBorderStrong),
        ),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: EchoPalette.ink,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 14,
          height: 1.5,
          color: EchoPalette.ink60,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 68,
        backgroundColor: const Color(0xC9040D16),
        surfaceTintColor: Colors.transparent,
        indicatorColor: EchoPalette.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          side: const BorderSide(color: EchoPalette.accentLine, width: 0.8),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? EchoPalette.accentText : EchoPalette.ink60,
            size: 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? EchoPalette.ink : EchoPalette.ink60,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: const Color(0x9E040C14),
        indicatorColor: EchoPalette.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
          side: const BorderSide(color: EchoPalette.accentLine, width: 0.8),
        ),
        selectedIconTheme: const IconThemeData(
          color: EchoPalette.accentText,
          size: 22,
        ),
        unselectedIconTheme: const IconThemeData(
          color: EchoPalette.ink60,
          size: 21,
        ),
        selectedLabelTextStyle: const TextStyle(
          color: EchoPalette.ink,
          fontWeight: FontWeight.w600,
          fontSize: 14,
          letterSpacing: -0.1,
        ),
        unselectedLabelTextStyle: const TextStyle(
          color: EchoPalette.ink60,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        useIndicator: true,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x66030C16),
        hintStyle: const TextStyle(color: EchoPalette.ink40),
        labelStyle: const TextStyle(color: EchoPalette.ink60),
        floatingLabelStyle: const TextStyle(color: EchoPalette.accentText),
        counterStyle: const TextStyle(color: EchoPalette.ink40, fontSize: 11.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
          borderSide: const BorderSide(color: EchoPalette.ink12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
          borderSide: const BorderSide(color: EchoPalette.ink12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
          borderSide: const BorderSide(
            color: EchoPalette.accentLine,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
          borderSide: const BorderSide(color: EchoPalette.coralLine),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          backgroundColor: EchoPalette.charcoal,
          foregroundColor: EchoPalette.btnInk,
          disabledBackgroundColor: EchoPalette.ink12,
          disabledForegroundColor: EchoPalette.ink40,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          foregroundColor: EchoPalette.ink95,
          backgroundColor: EchoPalette.glassBgSoft,
          side: const BorderSide(color: EchoPalette.glassBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13.5,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EchoPalette.accentText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0x38C4E4FC);
            }
            return const Color(0x5C030C16);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return EchoPalette.ink;
            }
            return EchoPalette.ink60;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const BorderSide(color: EchoPalette.glassBorderStrong);
            }
            return const BorderSide(color: EchoPalette.ink12);
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(EchoPalette.radiusBtn),
            ),
          ),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          textStyle: WidgetStateProperty.resolveWith((states) {
            return TextStyle(
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w500,
              fontSize: 13,
            );
          }),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: EchoPalette.glassBgSoft,
        selectedColor: EchoPalette.accent,
        disabledColor: EchoPalette.ink04,
        side: const BorderSide(color: EchoPalette.ink12),
        labelStyle: const TextStyle(
          color: EchoPalette.ink90,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          color: EchoPalette.accentInk,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EchoPalette.radiusPill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
          return const Color(0x66030C16);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return EchoPalette.accentLine;
          }
          return EchoPalette.ink20;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return EchoPalette.accent;
          return const Color(0x4D030C16);
        }),
        checkColor: WidgetStateProperty.all(EchoPalette.accentInk),
        side: const BorderSide(color: EchoPalette.glassBorderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      dividerTheme: const DividerThemeData(
        color: EchoPalette.ink12,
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
