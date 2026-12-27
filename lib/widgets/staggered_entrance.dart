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
  late final Animation<double> _opacity;
  late final Animation<double> _slide;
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
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOut),
    );
    _slide = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _scale = Tween<double>(begin: 0.965, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_disableAnimations) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final dy = widget.slideOffsetY * (1.0 - _slide.value);
        return Opacity(
          opacity: _opacity.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(
              scale: _scale.value,
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
