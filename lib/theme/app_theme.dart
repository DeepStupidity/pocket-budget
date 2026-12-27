import 'package:material_ui/material_ui.dart';

/// Custom Quiet Luxury Emerald & Porcelain design tokens exposed as a
/// [ThemeExtension] for Pocket Budget.
@immutable
class PocketThemeTokens extends ThemeExtension<PocketThemeTokens> {
  const PocketThemeTokens({
    required this.heroBackground,
    required this.heroForeground,
    required this.heroMuted,
    required this.glowAccent,
    required this.cardBorder,
    required this.subtleSurface,
    required this.warningColor,
    required this.warningSurface,
    required this.dangerColor,
    required this.dangerSurface,
    required this.canvasGradientStart,
    required this.canvasGradientEnd,
    required this.cardGradientTop,
    required this.cardGradientBottom,
    required this.heroGradientStart,
    required this.heroGradientMiddle,
    required this.heroGradientEnd,
    required this.navBarBackground,
    required this.navBarShadow,
    required this.cardShadow,
  });

  final Color heroBackground;
  final Color heroForeground;
  final Color heroMuted;
  final Color glowAccent;
  final Color cardBorder;
  final Color subtleSurface;
  final Color warningColor;
  final Color warningSurface;
  final Color dangerColor;
  final Color dangerSurface;
  final Color canvasGradientStart;
  final Color canvasGradientEnd;
  final Color cardGradientTop;
  final Color cardGradientBottom;
  final Color heroGradientStart;
  final Color heroGradientMiddle;
  final Color heroGradientEnd;
  final Color navBarBackground;
  final Color navBarShadow;
  final Color cardShadow;

  static const PocketThemeTokens light = PocketThemeTokens(
    heroBackground: Color(0xFF0A2420),
    heroForeground: Color(0xFFF6FCFA),
    heroMuted: Color(0xFFA7CBC3),
    glowAccent: Color(0xFF14B8A6),
    cardBorder: Color(0xFFDDE7E3),
    subtleSurface: Color(0xFFECF4F1),
    warningColor: Color(0xFFD97706),
    warningSurface: Color(0xFFFEF3C7),
    dangerColor: Color(0xFFDC2626),
    dangerSurface: Color(0xFFFEE2E2),
    canvasGradientStart: Color(0xFFFAFDFC),
    canvasGradientEnd: Color(0xFFEAF2EF),
    cardGradientTop: Color(0xFFFFFFFF),
    cardGradientBottom: Color(0xFFF5FAF8),
    heroGradientStart: Color(0xFF081C19),
    heroGradientMiddle: Color(0xFF0E342E),
    heroGradientEnd: Color(0xFF0A221E),
    navBarBackground: Color(0xF5FFFFFF),
    navBarShadow: Color(0x180A2420),
    cardShadow: Color(0x0D0F2421),
  );

  static const PocketThemeTokens dark = PocketThemeTokens(
    heroBackground: Color(0xFF0F221F),
    heroForeground: Color(0xFFF4FAF8),
    heroMuted: Color(0xFF96B5AE),
    glowAccent: Color(0xFF2DD4BF),
    cardBorder: Color(0xFF233530),
    subtleSurface: Color(0xFF172522),
    warningColor: Color(0xFFFBBF24),
    warningSurface: Color(0xFF33250B),
    dangerColor: Color(0xFFF87171),
    dangerSurface: Color(0xFF351416),
    canvasGradientStart: Color(0xFF070D0C),
    canvasGradientEnd: Color(0xFF0E1917),
    cardGradientTop: Color(0xFF172421),
    cardGradientBottom: Color(0xFF101A18),
    heroGradientStart: Color(0xFF0C2420),
    heroGradientMiddle: Color(0xFF153B34),
    heroGradientEnd: Color(0xFF0A1C19),
    navBarBackground: Color(0xF0131F1D),
    navBarShadow: Color(0x66000000),
    cardShadow: Color(0x38000000),
  );

  /// Safely resolves [PocketThemeTokens] from [context], falling back to
  /// [light] or [dark] based on current brightness in isolated widget tests.
  static PocketThemeTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<PocketThemeTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  /// Soft multi-stop gradient for the main scaffold background.
  LinearGradient get canvasGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [canvasGradientStart, canvasGradientEnd],
  );

  /// Subtle top-lit gradient for everyday elevated cards.
  LinearGradient get cardGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardGradientTop, cardGradientBottom],
  );

  /// Rich deep emerald-obsidian gradient for the hero balance card.
  LinearGradient get heroGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroGradientStart, heroGradientMiddle, heroGradientEnd],
    stops: const [0.0, 0.55, 1.0],
  );

  @override
  PocketThemeTokens copyWith({
    Color? heroBackground,
    Color? heroForeground,
    Color? heroMuted,
    Color? glowAccent,
    Color? cardBorder,
    Color? subtleSurface,
    Color? warningColor,
    Color? warningSurface,
    Color? dangerColor,
    Color? dangerSurface,
    Color? canvasGradientStart,
    Color? canvasGradientEnd,
    Color? cardGradientTop,
    Color? cardGradientBottom,
    Color? heroGradientStart,
    Color? heroGradientMiddle,
    Color? heroGradientEnd,
    Color? navBarBackground,
    Color? navBarShadow,
    Color? cardShadow,
  }) {
    return PocketThemeTokens(
      heroBackground: heroBackground ?? this.heroBackground,
      heroForeground: heroForeground ?? this.heroForeground,
      heroMuted: heroMuted ?? this.heroMuted,
      glowAccent: glowAccent ?? this.glowAccent,
      cardBorder: cardBorder ?? this.cardBorder,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      warningColor: warningColor ?? this.warningColor,
      warningSurface: warningSurface ?? this.warningSurface,
      dangerColor: dangerColor ?? this.dangerColor,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      canvasGradientStart: canvasGradientStart ?? this.canvasGradientStart,
      canvasGradientEnd: canvasGradientEnd ?? this.canvasGradientEnd,
      cardGradientTop: cardGradientTop ?? this.cardGradientTop,
      cardGradientBottom: cardGradientBottom ?? this.cardGradientBottom,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientMiddle: heroGradientMiddle ?? this.heroGradientMiddle,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      navBarBackground: navBarBackground ?? this.navBarBackground,
      navBarShadow: navBarShadow ?? this.navBarShadow,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  PocketThemeTokens lerp(
    covariant ThemeExtension<PocketThemeTokens>? other,
    double t,
  ) {
    if (other is! PocketThemeTokens) return this;
    return PocketThemeTokens(
      heroBackground: Color.lerp(heroBackground, other.heroBackground, t)!,
      heroForeground: Color.lerp(heroForeground, other.heroForeground, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      glowAccent: Color.lerp(glowAccent, other.glowAccent, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      dangerColor: Color.lerp(dangerColor, other.dangerColor, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      canvasGradientStart:
          Color.lerp(canvasGradientStart, other.canvasGradientStart, t)!,
      canvasGradientEnd:
          Color.lerp(canvasGradientEnd, other.canvasGradientEnd, t)!,
      cardGradientTop: Color.lerp(cardGradientTop, other.cardGradientTop, t)!,
      cardGradientBottom:
          Color.lerp(cardGradientBottom, other.cardGradientBottom, t)!,
      heroGradientStart:
          Color.lerp(heroGradientStart, other.heroGradientStart, t)!,
      heroGradientMiddle:
          Color.lerp(heroGradientMiddle, other.heroGradientMiddle, t)!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
      navBarBackground:
          Color.lerp(navBarBackground, other.navBarBackground, t)!,
      navBarShadow: Color.lerp(navBarShadow, other.navBarShadow, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

/// Quiet Luxury Emerald & Porcelain Material 3 themes for Pocket Budget.
class AppTheme {
  AppTheme._();

  static const Color _seedColor = Color(0xFF0F766E);

  static ThemeData get light => _buildTheme(Brightness.light);
  static ThemeData get dark => _buildTheme(Brightness.dark);

  /// Applies [FontFeature.tabularFigures] so monetary numbers align cleanly
  /// without horizontal jitter during animations.
  static TextStyle tabularFigures(TextStyle? style) {
    return (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final tokens = isDark ? PocketThemeTokens.dark : PocketThemeTokens.light;
    final cardColor =
        isDark ? const Color(0xFF131C1A) : const Color(0xFFFFFFFF);

    final seeded = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );

    final colorScheme = seeded.copyWith(
      brightness: brightness,
      primary: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
      onPrimary: isDark ? const Color(0xFF062420) : const Color(0xFFFFFFFF),
      primaryContainer:
          isDark ? const Color(0xFF0D3D38) : const Color(0xFFCCFBF1),
      onPrimaryContainer:
          isDark ? const Color(0xFF99F6E4) : const Color(0xFF0F766E),
      surface: isDark ? const Color(0xFF09100F) : const Color(0xFFF6FAF8),
      onSurface: isDark ? const Color(0xFFF2F7F6) : const Color(0xFF0C1715),
      onSurfaceVariant:
          isDark ? const Color(0xFF90A8A2) : const Color(0xFF4F6460),
      surfaceContainerLowest: cardColor,
      surfaceContainerHighest: tokens.subtleSurface,
      outlineVariant: tokens.cardBorder,
      error: tokens.dangerColor,
      onError: isDark ? const Color(0xFF3B080A) : const Color(0xFFFFFFFF),
      errorContainer: tokens.dangerSurface,
      onErrorContainer: tokens.dangerColor,
    );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme;

    final textTheme = baseTextTheme.copyWith(
      displaySmall: tabularFigures(baseTextTheme.displaySmall).copyWith(
        fontSize: 40,
        height: 1.08,
        letterSpacing: -1.2,
        fontWeight: FontWeight.w800,
      ),
      headlineLarge: tabularFigures(baseTextTheme.headlineLarge).copyWith(
        fontSize: 34,
        height: 1.12,
        letterSpacing: -0.9,
        fontWeight: FontWeight.w800,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontSize: 26,
        height: 1.18,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontSize: 20,
        letterSpacing: -0.35,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 16,
        letterSpacing: -0.15,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontSize: 11.5,
        letterSpacing: 0.85,
        fontWeight: FontWeight.w700,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.cardBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: tokens.cardBorder),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: tokens.cardBorder),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.primaryContainer;
            }
            return cardColor;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.onPrimaryContainer;
            }
            return colorScheme.onSurface;
          }),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
