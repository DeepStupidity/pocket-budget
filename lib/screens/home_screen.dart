import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/animated_money_text.dart';
import '../widgets/budget_banner.dart';
import '../widgets/expense_tile.dart';
import '../widgets/glow_card.dart';
import '../widgets/month_switcher.dart';

/// Primary Home tab displaying the monthly Hero balance card with
/// [MonthSwitcher] and a lazily rendered [SliverList.builder] of expenses.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.currency,
    required this.hideMoney,
    required this.expenseController,
    required this.onAddExpense,
    required this.onEditExpense,
    required this.onDismissExpense,
    this.monthlyBudgetMinor,
    this.onEditBudget,
  });

  final AppCurrency currency;
  final bool hideMoney;
  final ExpenseController expenseController;
  final VoidCallback onAddExpense;
  final ValueChanged<Expense> onEditExpense;
  final ValueChanged<Expense> onDismissExpense;
  final int? monthlyBudgetMinor;
  final VoidCallback? onEditBudget;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _listFadeController;
  late final Animation<double> _listFadeAnimation;
  late DateTime _lastSelectedMonth;
  DateTime? _selectedCalendarDate;

  @override
  void initState() {
    super.initState();
    _lastSelectedMonth = widget.expenseController.selectedMonth;
    _listFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _listFadeAnimation = CurvedAnimation(
      parent: _listFadeController,
      curve: Curves.easeOutCubic,
    );
    widget.expenseController.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expenseController != widget.expenseController) {
      oldWidget.expenseController.removeListener(_handleControllerChanged);
      widget.expenseController.addListener(_handleControllerChanged);
      _lastSelectedMonth = widget.expenseController.selectedMonth;
      _listFadeController.value = 1.0;
    }
  }

  void _handleControllerChanged() {
    final nextMonth = widget.expenseController.selectedMonth;
    final monthChanged = nextMonth.year != _lastSelectedMonth.year ||
        nextMonth.month != _lastSelectedMonth.month;
    _lastSelectedMonth = nextMonth;

    if (monthChanged) {
      if (_selectedCalendarDate != null &&
          (_selectedCalendarDate!.year != nextMonth.year ||
              _selectedCalendarDate!.month != nextMonth.month)) {
        _selectedCalendarDate = null;
      }
      if (mounted) {
        final disableAnimations =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        if (disableAnimations) {
          _listFadeController.value = 1.0;
        } else {
          _listFadeController.forward(from: 0.0);
        }
      }
    }

    if (mounted) {
      setState(() {});
    }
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
    widget.expenseController.removeListener(_handleControllerChanged);
    _listFadeController.dispose();
    super.dispose();
  }

  static String _formatExpenseCount(int count) {
    return count == 1 ? '1 expense' : '$count expenses';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final selectedMonth = widget.expenseController.selectedMonth;
    final isCurrentMonth = widget.expenseController.isSelectedMonthCurrent;
    final canGoNext = widget.expenseController.canGoNextMonth;
    final expenses = widget.expenseController.selectedMonthExpenses;
    final totalMinor = widget.expenseController.selectedMonthTotalMinor;
    final count = widget.expenseController.selectedMonthCount;
    final budgetSummary = widget.expenseController.selectedMonthBudgetSummary(
      widget.monthlyBudgetMinor,
    );
    final isTabletShell = MediaQuery.sizeOf(context).width >= 600;
    final bottomClearance = isTabletShell
        ? math.max(28.0, MediaQuery.paddingOf(context).bottom + 24.0)
        : math.max(184.0, MediaQuery.paddingOf(context).bottom + 102.0);

    final sectionTitle = isCurrentMonth
        ? 'THIS MONTH'
        : DateFormatter.monthYear(selectedMonth).toUpperCase();

    Widget buildHeroCard({double horizontalPadding = 20}) {
      return GlowCard(
        showAmbientAsset: true,
        showGlassSheen: true,
        gradient: tokens.heroGradient,
        backgroundColor: tokens.heroBackground,
        borderColor: tokens.glowAccent.withValues(alpha: 0.34),
        glowColor: tokens.glowAccent,
        glowOpacity: 0.24,
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MonthSwitcher(
              selectedMonth: selectedMonth,
              canGoNext: canGoNext,
              onPrevious: widget.expenseController.goToPreviousMonth,
              onNext: widget.expenseController.goToNextMonth,
              onHero: true,
              currentDate: widget.expenseController.currentDate,
              selectedDate: _selectedCalendarDate,
              onMonthSelected: _handleCalendarDateSelected,
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedMoneyText(
                amountMinor: totalMinor,
                currency: widget.currency,
                hideMoney: widget.hideMoney,
                maxLines: 1,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: tokens.heroForeground,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 1,
              color: tokens.heroForeground.withValues(alpha: 0.12),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeroMetaPill(
                    icon: Icons.payments_outlined,
                    label: '${widget.currency.name} (${widget.currency.code})',
                    tokens: tokens,
                  ),
                  const SizedBox(width: 8),
                  _HeroMetaPill(
                    icon: Icons.receipt_long_outlined,
                    label: _formatExpenseCount(count),
                    tokens: tokens,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final budgetBanner = BudgetBanner(
      summary: budgetSummary,
      currency: widget.currency,
      hideMoney: widget.hideMoney,
      onTap: widget.onEditBudget ?? () {},
    );

    final emptySwitcher = AnimatedSwitcher(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => disableAnimations
          ? child
          : FadeTransition(opacity: animation, child: child),
      child: _EmptyMonthCard(
        key: ValueKey<DateTime>(
          DateTime(selectedMonth.year, selectedMonth.month),
        ),
        selectedMonth: selectedMonth,
        isCurrentMonth: isCurrentMonth,
        onAddExpense: widget.onAddExpense,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTwoColumn = constraints.maxWidth >= 510.0;

        if (isTwoColumn) {
          final isCompact = constraints.maxWidth < 640.0;
          final outerH = isCompact ? 12.0 : 20.0;
          final colGap = isCompact ? 12.0 : 20.0;
          final heroHPadding = isCompact ? 14.0 : 20.0;

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: outerH),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 44,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          top: 8,
                          bottom: bottomClearance,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            buildHeroCard(horizontalPadding: heroHPadding),
                            const SizedBox(height: 12),
                            budgetBanner,
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: colGap),
                    Expanded(
                      flex: 56,
                      child: expenses.isEmpty
                          ? SingleChildScrollView(
                              padding: EdgeInsets.only(
                                top: 8,
                                bottom: bottomClearance,
                              ),
                              child: emptySwitcher,
                            )
                          : CustomScrollView(
                              slivers: [
                                SliverPadding(
                                  padding: EdgeInsets.only(
                                    top: 8,
                                    bottom: bottomClearance,
                                  ),
                                  sliver: SliverFadeTransition(
                                    opacity: _listFadeAnimation,
                                    sliver: SliverMainAxisGroup(
                                      slivers: [
                                        SliverToBoxAdapter(
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 10,
                                            ),
                                            child: Text(
                                              sectionTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                        ),
                                        SliverList.builder(
                                          itemCount: expenses.length,
                                          itemBuilder: (context, index) {
                                            final expense = expenses[index];
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 10,
                                              ),
                                              child: ExpenseTile(
                                                expense: expense,
                                                currency: widget.currency,
                                                hideMoney: widget.hideMoney,
                                                onTap: () => widget
                                                    .onEditExpense(expense),
                                                onDismissed: () => widget
                                                    .onDismissExpense(expense),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              sliver: SliverToBoxAdapter(
                child: _TabletCentered(
                  child: buildHeroCard(),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              sliver: SliverToBoxAdapter(
                child: _TabletCentered(
                  child: budgetBanner,
                ),
              ),
            ),
            if (expenses.isEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, bottomClearance),
                sliver: SliverToBoxAdapter(
                  child: _TabletCentered(
                    child: emptySwitcher,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, bottomClearance),
                sliver: SliverFadeTransition(
                  opacity: _listFadeAnimation,
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: _TabletCentered(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              sectionTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverList.builder(
                        itemCount: expenses.length,
                        itemBuilder: (context, index) {
                          final expense = expenses[index];
                          return _TabletCentered(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ExpenseTile(
                                expense: expense,
                                currency: widget.currency,
                                hideMoney: widget.hideMoney,
                                onTap: () => widget.onEditExpense(expense),
                                onDismissed: () =>
                                    widget.onDismissExpense(expense),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _EmptyMonthCard extends StatelessWidget {
  const _EmptyMonthCard({
    super.key,
    required this.selectedMonth,
    required this.isCurrentMonth,
    required this.onAddExpense,
  });

  final DateTime selectedMonth;
  final bool isCurrentMonth;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);

    final title = isCurrentMonth
        ? 'No expenses this month'
        : 'No expenses in ${DateFormatter.monthYear(selectedMonth)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: tokens.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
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
                    'assets/images/empty_expenses.jpg',
                    key: const Key('empty_expenses_artwork'),
                    cacheWidth: 480,
                    filterQuality: FilterQuality.low,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Log your first expense offline. Tap any entry anytime to edit or swipe to remove.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('empty_add_expense_button'),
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
      ),
    );
  }
}

class _HeroMetaPill extends StatelessWidget {
  const _HeroMetaPill({
    required this.icon,
    required this.label,
    required this.tokens,
  });

  final IconData icon;
  final String label;
  final PocketThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.heroForeground.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: tokens.heroForeground.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tokens.glowAccent),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: tokens.heroForeground.withValues(alpha: 0.9),
              letterSpacing: 0.1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabletCentered extends StatelessWidget {
  const _TabletCentered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: child,
      ),
    );
  }
}
