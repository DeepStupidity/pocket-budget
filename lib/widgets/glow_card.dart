import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Rounded Material 3 hero/interactive card with soft gradient depth, subtle
/// static ambient radial glow, and tactile press-scale when interactive.
class GlowCard extends StatefulWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.tapKey,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.backgroundColor,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1,
    this.glowColor,
    this.glowOpacity = 0.22,
    this.showAmbientAsset = false,
    this.showGlassSheen = false,
    this.enableGlowPulse = false,
    this.glowPulseCycles = 2,
    this.pulseDuration = const Duration(milliseconds: 3400),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Key? tapKey;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final Color? glowColor;
  final double glowOpacity;
  final bool showAmbientAsset;
  final bool showGlassSheen;

  /// Retained for backward compatibility; [GlowCard] renders a lightweight
  /// static glow without running a continuous ticker.
  final bool enableGlowPulse;

  /// Retained for backward compatibility.
  final int? glowPulseCycles;

  /// Retained for backward compatibility.
  final Duration pulseDuration;

  /// True on live device/emulator builds (`WidgetsFlutterBinding`), false in
  /// `flutter test` (`TestWidgetsFlutterBinding`).
  static bool get isLiveAppBinding =>
      WidgetsBinding.instance is WidgetsFlutterBinding;

  @override
  State<GlowCard> createState() => _GlowCardState();
}

class _GlowCardState extends State<GlowCard> {
  static const String _ambientAssetPath = 'assets/images/ambient_glow.jpg';

  bool _isPressed = false;

  @override
  void didUpdateWidget(covariant GlowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && _isPressed) {
      _isPressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final radius = BorderRadius.circular(widget.borderRadius);
    final effectiveBackground = widget.backgroundColor ??
        (widget.showAmbientAsset ? tokens.heroBackground : theme.cardColor);
    final effectiveGradient = widget.gradient ??
        (widget.showAmbientAsset ? tokens.heroGradient : null);
    final effectiveBorderColor = widget.borderColor ?? tokens.cardBorder;
    final effectiveGlowColor = widget.glowColor ?? tokens.glowAccent;
    final effectiveGlowOpacity = widget.glowOpacity.clamp(0.0, 1.0);

    final shadows = effectiveGlowOpacity > 0
        ? <BoxShadow>[
            BoxShadow(
              color: effectiveGlowColor.withValues(alpha: effectiveGlowOpacity),
              blurRadius: 24,
              spreadRadius: -4,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: tokens.cardShadow,
              blurRadius: 12,
              spreadRadius: -2,
              offset: const Offset(0, 4),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: tokens.cardShadow,
              blurRadius: 12,
              spreadRadius: -2,
              offset: const Offset(0, 4),
            ),
          ];

    final Widget paddedChild = Padding(
      padding: widget.padding,
      child: widget.child,
    );

    final Widget interactiveChild = widget.onTap != null
        ? Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: widget.tapKey,
              borderRadius: radius,
              onTap: widget.onTap,
              onHighlightChanged: (highlighted) {
                if (mounted && _isPressed != highlighted) {
                  setState(() => _isPressed = highlighted);
                }
              },
              child: paddedChild,
            ),
          )
        : paddedChild;

    final Widget clippedContent = ClipRRect(
      borderRadius: radius,
      child: widget.showAmbientAsset || widget.showGlassSheen
          ? Stack(
              fit: StackFit.passthrough,
              children: [
                if (widget.showAmbientAsset)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Image.asset(
                        _ambientAssetPath,
                        fit: BoxFit.cover,
                        cacheWidth: 640,
                        opacity: const AlwaysStoppedAnimation<double>(0.44),
                        filterQuality: FilterQuality.low,
                      ),
                    ),
                  ),
                if (widget.showAmbientAsset)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0.78, -0.78),
                            radius: 1.35,
                            colors: [
                              effectiveGlowColor.withValues(alpha: 0.24),
                              effectiveBackground.withValues(alpha: 0.14),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.52, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.showGlassSheen)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.11),
                              Colors.white.withValues(alpha: 0.02),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.35, 0.72],
                          ),
                        ),
                      ),
                    ),
                  ),
                interactiveChild,
              ],
            )
          : interactiveChild,
    );

    final Widget card = RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveGradient == null ? effectiveBackground : null,
          gradient: effectiveGradient,
          borderRadius: radius,
          border: widget.borderWidth > 0
              ? Border.all(
                  color: effectiveBorderColor,
                  width: widget.borderWidth,
                )
              : null,
          boxShadow: shadows,
        ),
        child: clippedContent,
      ),
    );

    if (widget.onTap == null) {
      return card;
    }

    return AnimatedScale(
      scale: _isPressed && !disableAnimations ? 0.98 : 1.0,
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 160),
      curve: Curves.easeOutBack,
      child: card,
    );
  }
}
