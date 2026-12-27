import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'compact_calendar_picker.dart';

/// Material 3 pill control for switching between the current month and earlier
/// months (`<  December 2026  >`), with directional slide + fade transitions
/// and a tappable center label that opens [CompactCalendarPicker].
class MonthSwitcher extends StatefulWidget {
  const MonthSwitcher({
    super.key,
    required this.selectedMonth,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    this.onHero = false,
    this.currentDate,
    this.selectedDate,
    this.onMonthSelected,
  });

  final DateTime selectedMonth;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// When `true`, adapts contrast for the dark emerald Hero [GlowCard];
  /// otherwise uses standard surface/border tokens for light and dark cards.
  final bool onHero;

  /// Optional current date anchor passed to [showCompactCalendarPicker].
  final DateTime? currentDate;

  /// Optional highlighted day passed to [showCompactCalendarPicker].
  final DateTime? selectedDate;

  /// Called when the user selects a date or month from [CompactCalendarPicker].
  final ValueChanged<DateTime>? onMonthSelected;

  @override
  State<MonthSwitcher> createState() => _MonthSwitcherState();
}

class _MonthSwitcherState extends State<MonthSwitcher> {
  int _direction = 1;

  static DateTime _normalizeMonth(DateTime date) =>
      DateTime(date.year, date.month);

  Future<void> _handleOpenPicker() async {
    HapticFeedback.selectionClick();
    final onMonthSelected = widget.onMonthSelected;
    if (onMonthSelected == null) return;
    final picked = await showCompactCalendarPicker(
      context,
      selectedMonth: _normalizeMonth(widget.selectedMonth),
      currentDate: widget.currentDate ?? DateTime.now(),
      selectedDate: widget.selectedDate,
    );
    if (picked != null && mounted) {
      onMonthSelected(picked);
    }
  }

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
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const Key('month_picker_trigger'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: _handleOpenPicker,
                  child: Semantics(
                    button: true,
                    label:
                        'Select month or date, currently ${DateFormatter.monthYear(normalizedMonth)}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRect(
                              child: AnimatedSwitcher(
                                duration: disableAnimations
                                    ? Duration.zero
                                    : const Duration(milliseconds: 240),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                layoutBuilder:
                                    (currentChild, previousChildren) => Stack(
                                  alignment: Alignment.center,
                                  children: <Widget>[
                                    ...previousChildren,
                                    ?currentChild,
                                  ],
                                ),
                                transitionBuilder: (child, animation) {
                                  if (disableAnimations) return child;
                                  final isIncoming = child.key ==
                                      ValueKey<DateTime>(normalizedMonth);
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
                                child: Text(
                                  DateFormatter.monthYear(normalizedMonth),
                                  key: ValueKey<DateTime>(normalizedMonth),
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                  style: labelStyle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: foregroundColor.withValues(alpha: 0.85),
                            ),
                          ],
                        ),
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
