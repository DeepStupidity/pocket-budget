import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/category_breakdown.dart';
import '../models/expense_category.dart';
import '../state/expense_controller.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/animated_money_text.dart';
import '../widgets/month_switcher.dart';

/// Interactive category spending donut chart and sorted breakdown screen.
class ChartScreen extends StatefulWidget {
  const ChartScreen({
    super.key,
    required this.settingsController,
    required this.expenseController,
    required this.onAddExpense,
  });

  final SettingsController settingsController;
  final ExpenseController expenseController;
  final VoidCallback onAddExpense;

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  ExpenseCategory? _selectedCategory;
  DateTime? _selectedCalendarDate;
  late DateTime _lastSelectedMonth;

  @override
  void initState() {
    super.initState();
    _lastSelectedMonth = _normalizeMonth(widget.expenseController.selectedMonth);
    widget.expenseController.addListener(_handleExpenseChanged);
    widget.settingsController.addListener(_handleSettingsChanged);
  }

  @override
  void didUpdateWidget(covariant ChartScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expenseController != widget.expenseController) {
      oldWidget.expenseController.removeListener(_handleExpenseChanged);
      widget.expenseController.addListener(_handleExpenseChanged);
      _lastSelectedMonth = _normalizeMonth(
        widget.expenseController.selectedMonth,
      );
      _selectedCategory = null;
      _selectedCalendarDate = null;
    }
    if (oldWidget.settingsController != widget.settingsController) {
      oldWidget.settingsController.removeListener(_handleSettingsChanged);
      widget.settingsController.addListener(_handleSettingsChanged);
    }
  }

  static DateTime _normalizeMonth(DateTime date) =>
      DateTime(date.year, date.month);

  void _handleExpenseChanged() {
    final nextMonth = _normalizeMonth(widget.expenseController.selectedMonth);
    final monthChanged = nextMonth.year != _lastSelectedMonth.year ||
        nextMonth.month != _lastSelectedMonth.month;
    _lastSelectedMonth = nextMonth;

    if (monthChanged) {
      _selectedCategory = null;
      if (_selectedCalendarDate != null &&
          (_selectedCalendarDate!.year != nextMonth.year ||
              _selectedCalendarDate!.month != nextMonth.month)) {
        _selectedCalendarDate = null;
      }
    } else if (_selectedCategory != null) {
      final stillPresent = widget.expenseController.selectedMonthCategoryBreakdown
          .any((item) => item.category == _selectedCategory);
      if (!stillPresent) {
        _selectedCategory = null;
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _handleSettingsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleCategory(ExpenseCategory category) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategory = _selectedCategory == category ? null : category;
    });
  }

  void _clearSelection() {
    if (_selectedCategory == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategory = null;
    });
  }

  void _handleCalendarDateSelected(DateTime pickedDate) {
    final dateOnly = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
    );
    final now = widget.expenseController.currentDate;
    final currentMonth = DateTime(now.year, now.month);
    final pickedMonth = DateTime(dateOnly.year, dateOnly.month);
    setState(() {
      _selectedCalendarDate =
          pickedMonth.isAfter(currentMonth) ? null : dateOnly;
    });
    widget.expenseController.selectMonth(pickedDate);
  }

  @override
  void dispose() {
    widget.expenseController.removeListener(_handleExpenseChanged);
    widget.settingsController.removeListener(_handleSettingsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currency = widget.settingsController.currency!;
    final hideMoney = widget.settingsController.hideMoney;
    final selectedMonth = widget.expenseController.selectedMonth;
    final breakdown = widget.expenseController.selectedMonthCategoryBreakdown;
    final totalMinor = widget.expenseController.selectedMonthTotalMinor;
    final totalCount = breakdown.fold<int>(0, (sum, item) => sum + item.count);
    final activeCategory =
        _selectedCategory != null &&
                breakdown.any((item) => item.category == _selectedCategory)
            ? _selectedCategory
            : null;
    final CategoryBreakdownItem? selectedItem = activeCategory == null
        ? null
        : breakdown.cast<CategoryBreakdownItem?>().firstWhere(
              (item) => item?.category == activeCategory,
              orElse: () => null,
            );

    final isTabletShell = MediaQuery.sizeOf(context).width >= 600;
    final bottomClearance = isTabletShell
        ? math.max(28.0, MediaQuery.paddingOf(context).bottom + 24.0)
        : math.max(120.0, MediaQuery.paddingOf(context).bottom + 102.0);

    final monthSwitcher = Center(
      child: MonthSwitcher(
        key: const Key('chart_month_switcher'),
        selectedMonth: selectedMonth,
        canGoNext: widget.expenseController.canGoNextMonth,
        onPrevious: widget.expenseController.goToPreviousMonth,
        onNext: widget.expenseController.goToNextMonth,
        onHero: false,
        currentDate: widget.expenseController.currentDate,
        selectedDate: _selectedCalendarDate,
        onMonthSelected: _handleCalendarDateSelected,
      ),
    );

    final sectionHeader = Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Text(
        'CATEGORY BREAKDOWN',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 510.0;
        final isCompact = constraints.maxWidth < 640.0;
        final outerH = isCompact ? 12.0 : 20.0;
        final colGap = isCompact ? 12.0 : 20.0;

        if (breakdown.isEmpty) {
          final emptyCard = _EmptyChartCard(
            selectedMonth: selectedMonth,
            onAddExpense: widget.onAddExpense,
          );

          if (isTablet) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(outerH, 8, outerH, bottomClearance),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      monthSwitcher,
                      const SizedBox(height: 16),
                      emptyCard,
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView(
            padding: EdgeInsets.fromLTRB(20, 8, 20, bottomClearance),
            children: [
              monthSwitcher,
              const SizedBox(height: 16),
              emptyCard,
            ],
          );
        }

        final donutCard = _DonutChartCard(
          breakdown: breakdown,
          selectedItem: selectedItem,
          totalMinor: totalMinor,
          totalCount: totalCount,
          currency: currency,
          hideMoney: hideMoney,
          onToggleCategory: _toggleCategory,
          onClearSelection: _clearSelection,
        );

        Widget buildBreakdownRow(CategoryBreakdownItem item) {
          return _CategoryBreakdownCard(
            item: item,
            currency: currency,
            hideMoney: hideMoney,
            isSelected: activeCategory == item.category,
            onTap: () => _toggleCategory(item.category),
          );
        }

        if (isTablet) {
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onTap: _clearSelection,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: outerH),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            top: 8,
                            bottom: bottomClearance,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              monthSwitcher,
                              const SizedBox(height: 14),
                              donutCard,
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: colGap),
                      Expanded(
                        flex: 6,
                        child: ListView.separated(
                          padding: EdgeInsets.only(
                            top: 8,
                            bottom: bottomClearance,
                          ),
                          itemCount: breakdown.length + 1,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            if (index == 0) return sectionHeader;
                            return buildBreakdownRow(breakdown[index - 1]);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTap: _clearSelection,
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(20, 8, 20, bottomClearance),
            itemCount: breakdown.length + 3,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == 0) return monthSwitcher;
              if (index == 1) {
                return Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                  child: donutCard,
                );
              }
              if (index == 2) return sectionHeader;
              return buildBreakdownRow(breakdown[index - 3]);
            },
          ),
        );
      },
    );
  }
}

class _DonutChartCard extends StatelessWidget {
  const _DonutChartCard({
    required this.breakdown,
    required this.selectedItem,
    required this.totalMinor,
    required this.totalCount,
    required this.currency,
    required this.hideMoney,
    required this.onToggleCategory,
    required this.onClearSelection,
  });

  final List<CategoryBreakdownItem> breakdown;
  final CategoryBreakdownItem? selectedItem;
  final int totalMinor;
  final int totalCount;
  final AppCurrency currency;
  final bool hideMoney;
  final ValueChanged<ExpenseCategory> onToggleCategory;
  final VoidCallback onClearSelection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final brightness = theme.brightness;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final selectedCategory = selectedItem?.category;

    return GestureDetector(
      key: const Key('chart_donut_card'),
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: onClearSelection,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        decoration: BoxDecoration(
          gradient: tokens.cardGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: tokens.cardBorder),
          boxShadow: [
            BoxShadow(
              color: tokens.cardShadow,
              blurRadius: 16,
              spreadRadius: -3,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final targetMax = screenHeight < 560 ? 196.0 : 232.0;
            final maxByHeight = constraints.hasBoundedHeight
                ? math.max(120.0, constraints.maxHeight - 40.0)
                : targetMax;
            final chartBoxSize = math.min(
              constraints.maxWidth,
              math.min(targetMax, maxByHeight),
            );

            final maxOuterRadius = math.max(0.0, (chartBoxSize / 2) - 3.0);
            final centerRadius = chartBoxSize * 0.31;
            final availableRing = math.max(0.0, maxOuterRadius - centerRadius);
            final baseRadius = math.min(
              chartBoxSize * 0.135,
              math.max(0.0, availableRing - 6.0),
            );
            final selectedRadius = math.min(baseRadius + 7.0, availableRing);
            final holeDiameter = math.max(48.0, centerRadius * 2 - 14.0);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: SizedBox(
                    width: chartBoxSize,
                    height: chartBoxSize,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RepaintBoundary(
                          child: PieChart(
                            PieChartData(
                              startDegreeOffset: -90,
                              sectionsSpace: breakdown.length > 1 ? 3.0 : 0.0,
                              centerSpaceRadius: centerRadius,
                              borderData: FlBorderData(show: false),
                              pieTouchData: PieTouchData(
                                enabled: true,
                                touchCallback: (
                                  FlTouchEvent event,
                                  PieTouchResponse? response,
                                ) {
                                  if (event is! FlTapUpEvent) return;
                                  final index = response
                                      ?.touchedSection?.touchedSectionIndex;
                                  if (index != null &&
                                      index >= 0 &&
                                      index < breakdown.length) {
                                    onToggleCategory(breakdown[index].category);
                                  } else {
                                    onClearSelection();
                                  }
                                },
                              ),
                              sections: [
                                for (final item in breakdown)
                                  _buildSection(
                                    item: item,
                                    isSelected:
                                        selectedCategory == item.category,
                                    hasSelection: selectedCategory != null,
                                    brightness: brightness,
                                    surfaceColor: colors.surface,
                                    baseRadius: baseRadius,
                                    selectedRadius: selectedRadius,
                                  ),
                              ],
                            ),
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Center(
                              child: SizedBox(
                                width: holeDiameter,
                                height: holeDiameter,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: SizedBox(
                                      width: holeDiameter,
                                      child: AnimatedSwitcher(
                                        duration: disableAnimations
                                            ? Duration.zero
                                            : const Duration(milliseconds: 220),
                                        switchInCurve: Curves.easeOutCubic,
                                        switchOutCurve: Curves.easeInCubic,
                                        child: selectedItem == null
                                            ? _CenterTotalReadout(
                                                key: const ValueKey<String>(
                                                  'chart_center_total',
                                                ),
                                                totalMinor: totalMinor,
                                                totalCount: totalCount,
                                                currency: currency,
                                                hideMoney: hideMoney,
                                              )
                                            : _CenterCategoryReadout(
                                                key: ValueKey<String>(
                                                  'chart_center_selected_${selectedItem!.category.name}',
                                                ),
                                                item: selectedItem!,
                                                currency: currency,
                                                hideMoney: hideMoney,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  selectedItem == null
                      ? 'Tap a slice or category to inspect'
                      : 'Tap again to return to monthly total',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static PieChartSectionData _buildSection({
    required CategoryBreakdownItem item,
    required bool isSelected,
    required bool hasSelection,
    required Brightness brightness,
    required Color surfaceColor,
    required double baseRadius,
    required double selectedRadius,
  }) {
    final accent = item.category.accentColor(brightness);
    final sliceColor =
        !hasSelection || isSelected ? accent : accent.withValues(alpha: 0.34);

    return PieChartSectionData(
      value: item.totalMinor.toDouble(),
      color: sliceColor,
      radius: isSelected ? selectedRadius : baseRadius,
      showTitle: false,
      borderSide: isSelected
          ? BorderSide(color: surfaceColor, width: 2.0)
          : BorderSide.none,
    );
  }
}

class _CenterTotalReadout extends StatelessWidget {
  const _CenterTotalReadout({
    super.key,
    required this.totalMinor,
    required this.totalCount,
    required this.currency,
    required this.hideMoney,
  });

  final int totalMinor;
  final int totalCount;
  final AppCurrency currency;
  final bool hideMoney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Total',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedMoneyText(
            amountMinor: totalMinor,
            currency: currency,
            hideMoney: hideMoney,
            maxLines: 1,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          totalCount == 1 ? '1 expense' : '$totalCount expenses',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _CenterCategoryReadout extends StatelessWidget {
  const _CenterCategoryReadout({
    super.key,
    required this.item,
    required this.currency,
    required this.hideMoney,
  });

  final CategoryBreakdownItem item;
  final AppCurrency currency;
  final bool hideMoney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = item.category.accentColor(theme.brightness);
    final badgeFg = Color.lerp(accent, colors.onSurface, isDark ? 0.0 : 0.34)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.category.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedMoneyText(
            amountMinor: item.totalMinor,
            currency: currency,
            hideMoney: hideMoney,
            maxLines: 1,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${item.percentOfTotal}%',
          maxLines: 1,
          style: AppTheme.tabularFigures(
            theme.textTheme.labelLarge?.copyWith(
              color: badgeFg,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.item,
    required this.currency,
    required this.hideMoney,
    required this.isSelected,
    required this.onTap,
  });

  final CategoryBreakdownItem item;
  final AppCurrency currency;
  final bool hideMoney;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final accent = item.category.accentColor(brightness);
    final badgeBg = item.category.badgeColor(brightness);
    final badgeFg = Color.lerp(accent, colors.onSurface, isDark ? 0.0 : 0.34)!;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final selectedBackground = Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.14 : 0.08),
      tokens.cardGradientTop,
    );

    final borderRadius = BorderRadius.circular(20);

    return AnimatedContainer(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isSelected ? selectedBackground : null,
        gradient: isSelected ? null : tokens.cardGradient,
        borderRadius: borderRadius,
        border: Border.all(
          color: isSelected ? accent : tokens.cardBorder,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('chart_category_row_${item.category.name}'),
          borderRadius: borderRadius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final rightColMaxWidth =
                        constraints.maxWidth < 320 ? 116.0 : 164.0;

                    return Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            item.category.icon,
                            size: 21,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.category.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.count == 1
                                    ? '1 expense'
                                    : '${item.count} expenses',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: rightColMaxWidth),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  MoneyFormatter.formatDisplay(
                                    item.totalMinor,
                                    currency,
                                    hideMoney: hideMoney,
                                  ),
                                  maxLines: 1,
                                  style: AppTheme.tabularFigures(
                                    theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${item.percentOfTotal}%',
                                    maxLines: 1,
                                    style: AppTheme.tabularFigures(
                                      theme.textTheme.labelSmall?.copyWith(
                                        color: badgeFg,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 11),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: item.shareFraction),
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        color: accent,
                        backgroundColor: tokens.subtleSurface,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyChartCard extends StatelessWidget {
  const _EmptyChartCard({
    required this.selectedMonth,
    required this.onAddExpense,
  });

  final DateTime selectedMonth;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);

    return Container(
      key: const Key('chart_empty_state'),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        gradient: tokens.cardGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.cardBorder),
        boxShadow: [
          BoxShadow(
            color: tokens.cardShadow,
            blurRadius: 16,
            spreadRadius: -3,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 500;
          final artwork = ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isWide ? 210 : 240),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/images/empty_chart.jpg',
                    key: const Key('empty_chart_artwork'),
                    cacheWidth: 480,
                    filterQuality: FilterQuality.low,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          );

          final copyAndAction = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                isWide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Text(
                'No spending in ${DateFormatter.monthYear(selectedMonth)}',
                textAlign: isWide ? TextAlign.start : TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Log an expense to see your category spending breakdown.',
                textAlign: isWide ? TextAlign.start : TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('chart_empty_add_expense_button'),
                onPressed: onAddExpense,
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Add expense',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                artwork,
                const SizedBox(width: 24),
                Expanded(child: copyAndAction),
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              artwork,
              const SizedBox(height: 16),
              copyAndAction,
            ],
          );
        },
      ),
    );
  }
}
