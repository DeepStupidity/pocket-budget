import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Smoothly fades and slides a card into view with an optional stagger index.
///
/// Respects the platform's "Remove animations" accessibility setting by
/// rendering immediately in its final settled position.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.stepDelay = const Duration(milliseconds: 65),
    this.duration = const Duration(milliseconds: 320),
    this.slideOffsetY = 20,
  });

  final Widget child;
  final int index;
  final Duration stepDelay;
  final Duration duration;
  final double slideOffsetY;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _opacityCurve;
  late final CurvedAnimation _slideCurve;
  late final CurvedAnimation _scaleCurve;
  late Animation<Offset> _slide;
  late final Animation<double> _scale;
  Timer? _delayTimer;
  bool _initialized = false;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _opacityCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOut),
    );
    _slideCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _scaleCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slide = _buildSlideAnimation();
    _scale = Tween<double>(begin: 0.965, end: 1.0).animate(_scaleCurve);
  }

  Animation<Offset> _buildSlideAnimation() {
    final dyFraction = widget.slideOffsetY <= 0
        ? 0.0
        : (widget.slideOffsetY / 200.0).clamp(0.02, 0.20);
    return Tween<Offset>(
      begin: Offset(0, dyFraction),
      end: Offset.zero,
    ).animate(_slideCurve);
  }

  @override
  void didUpdateWidget(covariant StaggeredEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.slideOffsetY != oldWidget.slideOffsetY) {
      _slide = _buildSlideAnimation();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (!_initialized) {
      _initialized = true;
      _disableAnimations = disableAnimations;
      _startEntrance();
      return;
    }

    if (disableAnimations != _disableAnimations) {
      _disableAnimations = disableAnimations;
      if (_disableAnimations) {
        _delayTimer?.cancel();
        _delayTimer = null;
        _controller.value = 1.0;
      }
    }
  }

  void _startEntrance() {
    if (_disableAnimations) {
      _controller.value = 1.0;
      return;
    }

    final clampedIndex = widget.index.clamp(0, 6);
    final delay = widget.stepDelay * clampedIndex;
    if (delay <= Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted && !_disableAnimations) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _opacityCurve.dispose();
    _slideCurve.dispose();
    _scaleCurve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_disableAnimations) {
      return widget.child;
    }

    return FadeTransition(
      opacity: _opacityCurve,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          child: widget.child,
        ),
      ),
    );
  }
}
