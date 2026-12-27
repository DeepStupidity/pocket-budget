import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Display mode for [CompactCalendarPicker].
enum CalendarPickerMode { day, month, year }

/// Shows an adaptive rounded Material 3 compact calendar dialog for picking a
/// year, month, or day up to [currentDate] (future months and days disabled).
Future<DateTime?> showCompactCalendarPicker(
  BuildContext context, {
  required DateTime selectedMonth,
  required DateTime currentDate,
  DateTime? selectedDate,
  int minYear = 2000,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (dialogContext) {
      final tokens = PocketThemeTokens.of(dialogContext);
      final colors = Theme.of(dialogContext).colorScheme;
      final radius = BorderRadius.circular(24);

      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 368),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: tokens.cardGradient,
              borderRadius: radius,
              border: Border.all(color: tokens.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: tokens.cardShadow,
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Material(
                type: MaterialType.transparency,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: CompactCalendarPicker(
                    selectedMonth: selectedMonth,
                    currentDate: currentDate,
                    selectedDate: selectedDate,
                    minYear: minYear,
                    onDateSelected: (picked) =>
                        Navigator.of(dialogContext).pop(picked),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Compact Year / Month / Day picker constrained for phone and tablet screens.
class CompactCalendarPicker extends StatefulWidget {
  const CompactCalendarPicker({
    super.key,
    required this.selectedMonth,
    required this.currentDate,
    this.selectedDate,
    this.minYear = 2000,
    required this.onDateSelected,
  });

  final DateTime selectedMonth;
  final DateTime currentDate;
  final DateTime? selectedDate;
  final int minYear;
  final ValueChanged<DateTime> onDateSelected;

  @override
  State<CompactCalendarPicker> createState() => _CompactCalendarPickerState();
}

class _CompactCalendarPickerState extends State<CompactCalendarPicker> {
  static const List<String> _monthAbbreviations = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _weekdayLabels = <String>[
    'S',
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
  ];

  late CalendarPickerMode _mode;
  late int _viewedYear;
  late int _viewedMonth;
  late ScrollController _yearScrollController;

  DateTime get _todayDateOnly => DateTime(
    widget.currentDate.year,
    widget.currentDate.month,
    widget.currentDate.day,
  );

  int get _effectiveMinYear => math.min(widget.minYear, _todayDateOnly.year);

  @override
  void initState() {
    super.initState();
    _mode = CalendarPickerMode.day;
    _initViewedMonth();
    _yearScrollController = ScrollController();
  }

  void _initViewedMonth() {
    final minYear = _effectiveMinYear;
    final today = _todayDateOnly;
    var year = widget.selectedMonth.year;
    var month = widget.selectedMonth.month;

    if (year < minYear) {
      year = minYear;
      month = 1;
    } else if (year > today.year ||
        (year == today.year && month > today.month)) {
      year = today.year;
      month = today.month;
    }

    _viewedYear = year;
    _viewedMonth = month.clamp(1, 12);
  }

  @override
  void didUpdateWidget(covariant CompactCalendarPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldToday = DateTime(
      oldWidget.currentDate.year,
      oldWidget.currentDate.month,
      oldWidget.currentDate.day,
    );
    if (oldToday != _todayDateOnly ||
        oldWidget.minYear != widget.minYear ||
        oldWidget.selectedMonth.year != widget.selectedMonth.year ||
        oldWidget.selectedMonth.month != widget.selectedMonth.month) {
      _clampViewedToBounds();
    }
  }

  void _clampViewedToBounds() {
    final minYear = _effectiveMinYear;
    final today = _todayDateOnly;
    if (_viewedYear < minYear) {
      _viewedYear = minYear;
      _viewedMonth = 1;
    } else if (_viewedYear > today.year) {
      _viewedYear = today.year;
      _viewedMonth = today.month;
    } else if (_viewedYear == today.year && _viewedMonth > today.month) {
      _viewedMonth = today.month;
    }
  }

  @override
  void dispose() {
    _yearScrollController.dispose();
    super.dispose();
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool get _canGoPreviousMonth =>
      _viewedYear > _effectiveMinYear || _viewedMonth > 1;

  bool get _canGoNextMonth {
    final today = _todayDateOnly;
    return _viewedYear < today.year ||
        (_viewedYear == today.year && _viewedMonth < today.month);
  }

  void _stepMonth(int delta) {
    HapticFeedback.selectionClick();
    final candidate = DateTime(_viewedYear, _viewedMonth + delta);
    final today = _todayDateOnly;
    final minMonth = DateTime(_effectiveMinYear, 1);
    final maxMonth = DateTime(today.year, today.month);

    if (candidate.isBefore(minMonth) || candidate.isAfter(maxMonth)) {
      return;
    }

    setState(() {
      _viewedYear = candidate.year;
      _viewedMonth = candidate.month;
    });
  }

  void _stepYear(int delta) {
    HapticFeedback.selectionClick();
    final nextYear = (_viewedYear + delta).clamp(
      _effectiveMinYear,
      _todayDateOnly.year,
    );
    if (nextYear == _viewedYear) return;
    setState(() {
      _viewedYear = nextYear;
      if (_viewedYear == _todayDateOnly.year &&
          _viewedMonth > _todayDateOnly.month) {
        _viewedMonth = _todayDateOnly.month;
      }
    });
  }

  void _setMode(CalendarPickerMode nextMode) {
    if (_mode == nextMode) return;
    HapticFeedback.selectionClick();
    setState(() => _mode = nextMode);
  }

  void _handleJumpToday() {
    HapticFeedback.selectionClick();
    widget.onDateSelected(_todayDateOnly);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 200);

    final jumpLabel =
        _mode == CalendarPickerMode.day ? 'Today' : 'This Month';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Jump to date',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const Key('calendar_jump_today_chip'),
                borderRadius: BorderRadius.circular(999),
                onTap: _handleJumpToday,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.today_rounded,
                        size: 14,
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        jumpLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ModeSwitcherBar(
          mode: _mode,
          disableAnimations: disableAnimations,
          tokens: tokens,
          onSelectMode: _setMode,
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: animDuration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: switch (_mode) {
            CalendarPickerMode.day => _buildDayView(context),
            CalendarPickerMode.month => _buildMonthView(context),
            CalendarPickerMode.year => _buildYearView(context),
          },
        ),
      ],
    );
  }

  Widget _buildDayView(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final today = _todayDateOnly;
    final viewedMonthDate = DateTime(_viewedYear, _viewedMonth);
    final daysInMonth = DateUtils.getDaysInMonth(_viewedYear, _viewedMonth);
    final firstDayOffset = DateTime(_viewedYear, _viewedMonth, 1).weekday % 7;
    final totalCells = ((firstDayOffset + daysInMonth + 6) ~/ 7) * 7;
    final rowCount = totalCells ~/ 7;

    final rawSelected = widget.selectedDate;
    final normalizedSelected = rawSelected == null
        ? null
        : DateTime(rawSelected.year, rawSelected.month, rawSelected.day);

    return Column(
      key: const ValueKey<CalendarPickerMode>(CalendarPickerMode.day),
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperRow(
          prevKey: const Key('calendar_prev_month'),
          nextKey: const Key('calendar_next_month'),
          prevTooltip: 'Previous month',
          nextTooltip: 'Next month',
          canGoPrev: _canGoPreviousMonth,
          canGoNext: _canGoNextMonth,
          onPrev: () => _stepMonth(-1),
          onNext: () => _stepMonth(1),
          label: DateFormatter.monthYear(viewedMonthDate),
          onLabelTap: () => _setMode(CalendarPickerMode.month),
        ),
        const SizedBox(height: 8),
        Row(
          children: _weekdayLabels
              .map(
                (label) => Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < rowCount; row++)
          Padding(
            padding: EdgeInsets.only(bottom: row < rowCount - 1 ? 4 : 0),
            child: Row(
              children: List<Widget>.generate(7, (col) {
                final cellIndex = row * 7 + col;
                final dayNumber = cellIndex - firstDayOffset + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 36));
                }

                final cellDate = DateTime(_viewedYear, _viewedMonth, dayNumber);
                final isFuture = cellDate.isAfter(today);
                final isToday = _isSameDay(cellDate, today);
                final isSelected = normalizedSelected != null &&
                    !isFuture &&
                    _isSameDay(cellDate, normalizedSelected);

                Color? fillColor;
                BoxBorder? border;
                Color textColor;

                if (isSelected) {
                  fillColor = colors.primary;
                  textColor = colors.onPrimary;
                  if (isToday) {
                    border = Border.all(
                      color: tokens.glowAccent,
                      width: 1.5,
                    );
                  }
                } else if (isToday) {
                  fillColor = colors.primary.withValues(alpha: 0.08);
                  border = Border.all(color: colors.primary, width: 1.5);
                  textColor = colors.primary;
                } else if (isFuture) {
                  textColor = colors.onSurfaceVariant.withValues(alpha: 0.35);
                } else {
                  textColor = colors.onSurface;
                }

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Semantics(
                      button: !isFuture,
                      enabled: !isFuture,
                      selected: isSelected,
                      label: DateFormatter.shortDate(cellDate),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: isFuture
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                widget.onDateSelected(cellDate);
                              },
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: fillColor,
                            borderRadius: BorderRadius.circular(10),
                            border: border,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Text(
                                '$dayNumber',
                                style: AppTheme.tabularFigures(
                                  theme.textTheme.bodyMedium,
                                ).copyWith(
                                  color: textColor,
                                  fontWeight: (isSelected || isToday)
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildMonthView(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final today = _todayDateOnly;

    return Column(
      key: const ValueKey<CalendarPickerMode>(CalendarPickerMode.month),
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperRow(
          prevTooltip: 'Previous year',
          nextTooltip: 'Next year',
          canGoPrev: _viewedYear > _effectiveMinYear,
          canGoNext: _viewedYear < today.year,
          onPrev: () => _stepYear(-1),
          onNext: () => _stepYear(1),
          label: '$_viewedYear',
          onLabelTap: () => _setMode(CalendarPickerMode.year),
        ),
        const SizedBox(height: 10),
        for (var row = 0; row < 4; row++)
          Padding(
            padding: EdgeInsets.only(bottom: row < 3 ? 8 : 0),
            child: Row(
              children: List<Widget>.generate(3, (col) {
                final month = row * 3 + col + 1;
                final isFuture = _viewedYear > today.year ||
                    (_viewedYear == today.year && month > today.month);
                final isSelected = month == _viewedMonth && !isFuture;
                final isCurrentMonth =
                    _viewedYear == today.year && month == today.month;

                Color fillColor;
                BorderSide borderSide;
                Color textColor;

                if (isSelected) {
                  fillColor = colors.primary;
                  borderSide = BorderSide(color: colors.primary);
                  textColor = colors.onPrimary;
                } else if (isCurrentMonth) {
                  fillColor = colors.primary.withValues(alpha: 0.08);
                  borderSide = BorderSide(color: colors.primary, width: 1.5);
                  textColor = colors.primary;
                } else if (isFuture) {
                  fillColor = Colors.transparent;
                  borderSide = BorderSide(
                    color: tokens.cardBorder.withValues(alpha: 0.55),
                  );
                  textColor = colors.onSurfaceVariant.withValues(alpha: 0.35);
                } else {
                  fillColor = tokens.subtleSurface;
                  borderSide = BorderSide(color: tokens.cardBorder);
                  textColor = colors.onSurface;
                }

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: col == 0 ? 0 : 4,
                      right: col == 2 ? 0 : 4,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: isFuture
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              widget.onDateSelected(
                                DateTime(_viewedYear, month, 1),
                              );
                            },
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: fillColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.fromBorderSide(borderSide),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              _monthAbbreviations[month - 1],
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: textColor,
                                fontWeight: (isSelected || isCurrentMonth)
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildYearView(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final minYear = _effectiveMinYear;
    final maxYear = _todayDateOnly.year;
    final yearCount = maxYear - minYear + 1;

    return SizedBox(
      key: const ValueKey<CalendarPickerMode>(CalendarPickerMode.year),
      height: 224,
      child: GridView.builder(
        controller: _yearScrollController,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          mainAxisExtent: 44,
        ),
        itemCount: yearCount,
        itemBuilder: (context, index) {
          final year = maxYear - index;
          final isSelected = year == _viewedYear;
          final isCurrentYear = year == maxYear;

          final fillColor = isSelected
              ? colors.primary
              : (isCurrentYear
                    ? colors.primary.withValues(alpha: 0.08)
                    : tokens.subtleSurface);
          final border = isSelected
              ? Border.all(color: colors.primary)
              : (isCurrentYear
                    ? Border.all(color: colors.primary, width: 1.5)
                    : Border.all(color: tokens.cardBorder));
          final textColor = isSelected
              ? colors.onPrimary
              : (isCurrentYear ? colors.primary : colors.onSurface);

          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _viewedYear = year;
                if (_viewedYear == maxYear &&
                    _viewedMonth > _todayDateOnly.month) {
                  _viewedMonth = _todayDateOnly.month;
                }
                _mode = CalendarPickerMode.month;
              });
            },
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.circular(14),
                border: border,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '$year',
                    style: AppTheme.tabularFigures(
                      theme.textTheme.labelLarge,
                    ).copyWith(
                      color: textColor,
                      fontWeight: (isSelected || isCurrentYear)
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ModeSwitcherBar extends StatelessWidget {
  const _ModeSwitcherBar({
    required this.mode,
    required this.disableAnimations,
    required this.tokens,
    required this.onSelectMode,
  });

  final CalendarPickerMode mode;
  final bool disableAnimations;
  final PocketThemeTokens tokens;
  final ValueChanged<CalendarPickerMode> onSelectMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final duration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 180);

    Widget buildSegment({
      required Key key,
      required CalendarPickerMode targetMode,
      required String label,
    }) {
      final selected = mode == targetMode;
      return Expanded(
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(10),
          onTap: () => onSelectMode(targetMode),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? colors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.subtleSurface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        children: [
          buildSegment(
            key: const Key('calendar_mode_day'),
            targetMode: CalendarPickerMode.day,
            label: 'Day',
          ),
          buildSegment(
            key: const Key('calendar_mode_month'),
            targetMode: CalendarPickerMode.month,
            label: 'Month',
          ),
          buildSegment(
            key: const Key('calendar_mode_year'),
            targetMode: CalendarPickerMode.year,
            label: 'Year',
          ),
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    this.prevKey,
    this.nextKey,
    required this.prevTooltip,
    required this.nextTooltip,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
    required this.label,
    required this.onLabelTap,
  });

  final Key? prevKey;
  final Key? nextKey;
  final String prevTooltip;
  final String nextTooltip;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final String label;
  final VoidCallback onLabelTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disabledColor = colors.onSurfaceVariant.withValues(alpha: 0.35);

    return Row(
      children: [
        IconButton(
          key: prevKey,
          tooltip: prevTooltip,
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
          iconSize: 20,
          color: colors.onSurface,
          disabledColor: disabledColor,
          onPressed: canGoPrev ? onPrev : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onLabelTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        style: AppTheme.tabularFigures(
                          theme.textTheme.titleSmall,
                        ).copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          key: nextKey,
          tooltip: nextTooltip,
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
          iconSize: 20,
          color: colors.onSurface,
          disabledColor: disabledColor,
          onPressed: canGoNext ? onNext : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
