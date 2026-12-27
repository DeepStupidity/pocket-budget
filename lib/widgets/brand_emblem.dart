import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared Pocket Budget emerald-glass emblem with Hero support so the mark
/// flies smoothly from the splash screen into the Home or Onboarding header.
class BrandEmblem extends StatelessWidget {
  const BrandEmblem({
    super.key,
    required this.size,
    this.glowOpacity = 0.24,
    this.enableHero = true,
  });

  static const String heroTag = 'pocket_budget_brand_emblem';
  static const String assetPath = 'assets/images/app_emblem.jpg';

  final double size;
  final double glowOpacity;
  final bool enableHero;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final outerRadius = (size * 0.29).clamp(10.0, 32.0);
    final innerRadius = (size * 0.26).clamp(8.0, 28.0);
    final rimPadding = size >= 72 ? 3.5 : 1.5;

    final Widget badge = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(rimPadding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(outerRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.glowAccent.withValues(alpha: 0.45),
            tokens.heroBackground.withValues(alpha: 0.85),
          ],
        ),
        boxShadow: glowOpacity > 0
            ? [
                BoxShadow(
                  color: tokens.glowAccent.withValues(alpha: glowOpacity),
                  blurRadius: size * 0.34,
                  spreadRadius: size >= 72 ? 1 : -2,
                  offset: Offset(0, size * 0.08),
                ),
              ]
            : const <BoxShadow>[],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(innerRadius),
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
        ),
      ),
    );

    if (!enableHero || disableAnimations) {
      return badge;
    }

    return Hero(
      tag: heroTag,
      createRectTween: (begin, end) =>
          MaterialRectCenterArcTween(begin: begin, end: end),
      flightShuttleBuilder: (
        flightContext,
        animation,
        flightDirection,
        fromHeroContext,
        toHeroContext,
      ) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return AnimatedBuilder(
          animation: curved,
          builder: (context, child) {
            final radius = BorderRadius.circular(
              28 - (16 * curved.value),
            );
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: tokens.glowAccent.withValues(
                      alpha: 0.34 * (1 - curved.value * 0.45),
                    ),
                    blurRadius: 24,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        );
      },
      child: badge,
    );
  }
}
