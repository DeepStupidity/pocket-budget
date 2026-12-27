import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Rounded Material 3 hero/interactive card with subtle ambient radial glow,
/// smooth border/color morphing, and optional tactile press-scale feedback.
class GlowCard extends StatefulWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.tapKey,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1,
    this.glowColor,
    this.glowOpacity = 0.20,
    this.showAmbientAsset = false,
    this.enableGlowPulse = false,
    this.glowPulseCycles = 2,
    this.pulseDuration = const Duration(milliseconds: 1200),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Key? tapKey;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final Color? glowColor;
  final double glowOpacity;
  final bool showAmbientAsset;
  final bool enableGlowPulse;
  final int? glowPulseCycles;
  final Duration pulseDuration;

  @override
  State<GlowCard> createState() => _GlowCardState();
}

class _GlowCardState extends State<GlowCard>
    with SingleTickerProviderStateMixin {
  static const String _ambientAssetPath = 'assets/images/ambient_glow.jpg';

  late final AnimationController _pulseController;
  bool _initialized = false;
  bool _disableAnimations = false;
  bool _isPressed = false;
  int _completedPulseCycles = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: widget.pulseDuration,
    )..addStatusListener(_handlePulseStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_initialized || disableAnimations != _disableAnimations) {
      _initialized = true;
      _disableAnimations = disableAnimations;
      if (_disableAnimations && _isPressed) {
        _isPressed = false;
      }
      _syncPulseAnimation(restart: true);
    }
  }

  @override
  void didUpdateWidget(covariant GlowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && _isPressed) {
      _isPressed = false;
    }
    if (widget.pulseDuration != oldWidget.pulseDuration) {
      _pulseController.duration = widget.pulseDuration;
    }
    if (widget.enableGlowPulse != oldWidget.enableGlowPulse ||
        widget.glowPulseCycles != oldWidget.glowPulseCycles ||
        (widget.pulseDuration != oldWidget.pulseDuration &&
            widget.enableGlowPulse &&
            !_disableAnimations)) {
      _syncPulseAnimation(restart: true);
    }
  }

  void _handlePulseStatus(AnimationStatus status) {
    if (!mounted || !widget.enableGlowPulse || _disableAnimations) {
      return;
    }
    final targetCycles = widget.glowPulseCycles;
    if (targetCycles == null) {
      return;
    }
    if (status == AnimationStatus.completed) {
      _pulseController.reverse();
    } else if (status == AnimationStatus.dismissed) {
      _completedPulseCycles += 1;
      if (_completedPulseCycles < targetCycles) {
        _pulseController.forward();
      }
    }
  }

  void _syncPulseAnimation({required bool restart}) {
    final targetCycles = widget.glowPulseCycles;
    final shouldPulse = widget.enableGlowPulse &&
        !_disableAnimations &&
        (targetCycles == null || targetCycles > 0);

    if (!shouldPulse) {
      _pulseController.stop();
      _pulseController.value = 0.0;
      _completedPulseCycles = 0;
      return;
    }

    if (restart) {
      _pulseController.stop();
      _completedPulseCycles = 0;
      if (targetCycles == null) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations = _disableAnimations;

    final radius = BorderRadius.circular(widget.borderRadius);
    final effectiveBackground = widget.backgroundColor ??
        (widget.showAmbientAsset ? tokens.heroBackground : theme.cardColor);
    final effectiveBorderColor = widget.borderColor ?? tokens.cardBorder;
    final effectiveGlowColor = widget.glowColor ?? tokens.glowAccent;

    final morphDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 200);
    final pressDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 110);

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
      child: widget.showAmbientAsset
          ? Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.42,
                      child: Image.asset(
                        _ambientAssetPath,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.75, -0.75),
                          radius: 1.35,
                          colors: [
                            effectiveGlowColor.withValues(alpha: 0.24),
                            effectiveBackground.withValues(alpha: 0.15),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.55, 1.0],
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

    return AnimatedScale(
      scale: _isPressed && !disableAnimations ? 0.985 : 1.0,
      duration: pressDuration,
      curve: Curves.easeOutCubic,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, cardChild) {
          final pulseT = !widget.enableGlowPulse || disableAnimations
              ? 0.0
              : Curves.easeInOut.transform(_pulseController.value);
          final effectiveGlowOpacity =
              widget.enableGlowPulse && !disableAnimations
                  ? (widget.glowOpacity * (0.7 + 0.55 * pulseT)).clamp(0.0, 1.0)
                  : widget.glowOpacity.clamp(0.0, 1.0);

          final shadows = effectiveGlowOpacity > 0
              ? <BoxShadow>[
                  BoxShadow(
                    color: effectiveGlowColor.withValues(
                      alpha: effectiveGlowOpacity,
                    ),
                    blurRadius: 28,
                    spreadRadius: -4,
                    offset: const Offset(0, 10),
                  ),
                ]
              : const <BoxShadow>[];

          return AnimatedContainer(
            duration: morphDuration,
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: effectiveBackground,
              borderRadius: radius,
              border: widget.borderWidth > 0
                  ? Border.all(
                      color: effectiveBorderColor,
                      width: widget.borderWidth,
                    )
                  : null,
              boxShadow: shadows,
            ),
            child: cardChild,
          );
        },
        child: clippedContent,
      ),
    );
  }
}
