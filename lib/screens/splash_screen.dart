import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/brand_emblem.dart';

/// Welcoming branded launch screen displaying the Pocket Budget emblem with
/// a gentle breathing emerald glow before flying the emblem into the app header.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1100),
    this.skipDelay = false,
  });

  final VoidCallback onFinished;
  final Duration duration;
  final bool skipDelay;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _ambientAssetPath = 'assets/images/ambient_glow.jpg';

  AnimationController? _controller;
  Animation<double>? _scaleAnimation;
  Animation<double>? _fadeAnimation;
  Animation<double>? _glowAnimation;
  Timer? _timer;
  bool _initialized = false;
  bool _disableAnimations = false;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (!_initialized) {
      _initialized = true;
      _disableAnimations = disableAnimations;
      _startLifecycle();
      return;
    }

    if (disableAnimations != _disableAnimations) {
      _disableAnimations = disableAnimations;
      if (_disableAnimations && _controller != null) {
        final progress = _controller!.value.clamp(0.0, 1.0);
        _controller!.removeStatusListener(_handleControllerStatus);
        _controller!.stop();
        if (!_finished &&
            !widget.skipDelay &&
            widget.duration > Duration.zero &&
            _timer == null) {
          final remainingMicros =
              ((1.0 - progress) * widget.duration.inMicroseconds).round();
          final remaining = Duration(microseconds: remainingMicros);
          if (remaining <= Duration.zero) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _triggerFinished();
              }
            });
          } else {
            _timer = Timer(remaining, _triggerFinished);
          }
        }
      }
    }
  }

  void _handleControllerStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _triggerFinished();
    }
  }

  void _startLifecycle() {
    // Case A: Skip delay or non-positive duration — render settled, finish post-frame.
    if (widget.skipDelay || widget.duration <= Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _triggerFinished();
        }
      });
      return;
    }

    // Case B: Animations disabled — render settled, use a single cancelable Timer.
    if (_disableAnimations) {
      _timer = Timer(widget.duration, _triggerFinished);
      return;
    }

    // Case C: Animations enabled — single finite controller driving visuals & completion.
    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller = controller;

    _scaleAnimation = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
      ),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.0, 0.36, curve: Curves.easeOut),
      ),
    );
    _glowAnimation = TweenSequence<double>([
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.18, end: 0.44).chain(
          CurveTween(curve: Curves.easeInOutSine),
        ),
        weight: 50,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.44, end: 0.28).chain(
          CurveTween(curve: Curves.easeInOutSine),
        ),
        weight: 50,
      ),
    ]).animate(controller);

    controller.addStatusListener(_handleControllerStatus);
    controller.forward();
  }

  void _triggerFinished() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.removeStatusListener(_handleControllerStatus);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final settled =
        disableAnimations || widget.skipDelay || widget.duration <= Duration.zero;

    Widget buildContent({
      required double scale,
      required double opacity,
      required double glowOpacity,
    }) {
      return Scaffold(
        backgroundColor: tokens.heroBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(gradient: tokens.heroGradient),
            ),
            IgnorePointer(
              child: Opacity(
                opacity: 0.34,
                child: Image.asset(
                  _ambientAssetPath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.14),
                    radius: 0.95,
                    colors: [
                      tokens.glowAccent.withValues(alpha: glowOpacity * 0.62),
                      tokens.heroBackground.withValues(alpha: 0.58),
                      tokens.heroBackground,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: scale,
                        child: Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: BrandEmblem(
                            size: 108,
                            glowOpacity: glowOpacity,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Opacity(
                        opacity: opacity.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: scale,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Pocket Budget',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: tokens.heroForeground,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.7,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Private • Offline • Simple',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: tokens.heroMuted,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (settled || _controller == null) {
      return buildContent(scale: 1.0, opacity: 1.0, glowOpacity: 0.24);
    }

    return AnimatedBuilder(
      animation: _controller!,
      builder: (context, _) {
        return buildContent(
          scale: _scaleAnimation?.value ?? 1.0,
          opacity: _fadeAnimation?.value ?? 1.0,
          glowOpacity: _glowAnimation?.value ?? 0.24,
        );
      },
    );
  }
}
