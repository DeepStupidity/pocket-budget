import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Material 3 pill control for switching between the current month and earlier
/// months (`<  December 2026  >`), with directional slide + fade transitions.
class MonthSwitcher extends StatefulWidget {
  const MonthSwitcher({
    super.key,
    required this.selectedMonth,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    this.onHero = false,
  });

  final DateTime selectedMonth;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// When `true`, adapts contrast for the dark emerald Hero [GlowCard];
  /// otherwise uses standard surface/border tokens for light and dark cards.
  final bool onHero;

  @override
  State<MonthSwitcher> createState() => _MonthSwitcherState();
}

class _MonthSwitcherState extends State<MonthSwitcher> {
  int _direction = 1;

  static DateTime _normalizeMonth(DateTime date) =>
      DateTime(date.year, date.month);

  @override
  void didUpdateWidget(covariant MonthSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldMonth = _normalizeMonth(oldWidget.selectedMonth);
    final newMonth = _normalizeMonth(widget.selectedMonth);
    if (newMonth.isAfter(oldMonth)) {
      _direction = 1;
    } else if (newMonth.isBefore(oldMonth)) {
      _direction = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final normalizedMonth = _normalizeMonth(widget.selectedMonth);

    final backgroundColor = widget.onHero
        ? tokens.heroForeground.withValues(alpha: 0.10)
        : tokens.subtleSurface;
    final borderColor = widget.onHero
        ? tokens.heroForeground.withValues(alpha: 0.16)
        : tokens.cardBorder;
    final foregroundColor =
        widget.onHero ? tokens.heroForeground : colors.onSurface;
    final disabledColor = widget.onHero
        ? tokens.heroForeground.withValues(alpha: 0.34)
        : colors.onSurfaceVariant.withValues(alpha: 0.38);

    final labelStyle = theme.textTheme.labelLarge?.copyWith(
      color: foregroundColor,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: const Key('month_prev_button'),
              tooltip: 'Go to previous month',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
              iconSize: 20,
              color: foregroundColor,
              onPressed: () {
                HapticFeedback.selectionClick();
                widget.onPrevious();
              },
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        ...previousChildren,
                        ?currentChild,
                      ],
                    ),
                    transitionBuilder: (child, animation) {
                      if (disableAnimations) return child;
                      final isIncoming =
                          child.key == ValueKey<DateTime>(normalizedMonth);
                      final beginOffset = isIncoming
                          ? Offset(_direction * 0.22, 0)
                          : Offset(-_direction * 0.22, 0);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: beginOffset,
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: FittedBox(
                      key: ValueKey<DateTime>(normalizedMonth),
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateFormatter.monthYear(normalizedMonth),
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: labelStyle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              key: const Key('month_next_button'),
              tooltip: 'Go to next month',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
              iconSize: 20,
              color: foregroundColor,
              disabledColor: disabledColor,
              onPressed: widget.canGoNext
                  ? () {
                      HapticFeedback.selectionClick();
                      widget.onNext();
                    }
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
