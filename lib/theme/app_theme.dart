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

  static const PocketThemeTokens light = PocketThemeTokens(
    heroBackground: Color(0xFF0F2421),
    heroForeground: Color(0xFFF4FAF8),
    heroMuted: Color(0xFFA7C4BE),
    glowAccent: Color(0xFF14B8A6),
    cardBorder: Color(0xFFE2EAE7),
    subtleSurface: Color(0xFFEFF5F3),
    warningColor: Color(0xFFD97706),
    warningSurface: Color(0xFFFEF3C7),
    dangerColor: Color(0xFFDC2626),
    dangerSurface: Color(0xFFFEE2E2),
  );

  static const PocketThemeTokens dark = PocketThemeTokens(
    heroBackground: Color(0xFF131C1A),
    heroForeground: Color(0xFFF1F5F4),
    heroMuted: Color(0xFF93A6A1),
    glowAccent: Color(0xFF2DD4BF),
    cardBorder: Color(0xFF22302C),
    subtleSurface: Color(0xFF192623),
    warningColor: Color(0xFFFBBF24),
    warningSurface: Color(0xFF33250B),
    dangerColor: Color(0xFFF87171),
    dangerSurface: Color(0xFF351416),
  );

  /// Safely resolves [PocketThemeTokens] from [context], falling back to
  /// [light] or [dark] based on current brightness in isolated widget tests.
  static PocketThemeTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<PocketThemeTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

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
      surface: isDark ? const Color(0xFF0B1110) : const Color(0xFFF8FAF9),
      onSurface: isDark ? const Color(0xFFF1F5F4) : const Color(0xFF0F1A18),
      onSurfaceVariant:
          isDark ? const Color(0xFF93A6A1) : const Color(0xFF526460),
      surfaceContainerLowest: cardColor,
      surfaceContainerHighest: tokens.subtleSurface,
      outlineVariant: tokens.cardBorder,
      error: tokens.dangerColor,
      errorContainer: tokens.dangerSurface,
      onErrorContainer: tokens.dangerColor,
    );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme;

    final textTheme = baseTextTheme.copyWith(
      headlineLarge: tabularFigures(baseTextTheme.headlineLarge).copyWith(
        letterSpacing: -0.5,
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
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.cardBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: cardColor,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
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
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
