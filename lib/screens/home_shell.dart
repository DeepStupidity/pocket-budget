import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backup_file_gateway.dart';
import '../data/expense_repository.dart';
import '../models/app_settings.dart';
import '../models/budget_status.dart';
import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/brand_emblem.dart';
import '../widgets/budget_editor_sheet.dart';
import '../widgets/floating_nav_bar.dart';
import 'chart_screen.dart';
import 'expense_form_sheet.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

/// Main Material 3 shell with swipeable [PageView] tabs synced in real time
/// with a floating rounded stretching-pill [FloatingNavBar].
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.settingsController,
    this.expenseController,
    this.backupFileGateway,
    this.clock,
  });

  final SettingsController settingsController;
  final ExpenseController? expenseController;
  final BackupFileGateway? backupFileGateway;
  final DateTime Function()? clock;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const List<FloatingNavItem> _navItems = <FloatingNavItem>[
    FloatingNavItem(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    FloatingNavItem(
      label: 'Chart',
      icon: Icons.pie_chart_outline_rounded,
      selectedIcon: Icons.pie_chart_rounded,
    ),
    FloatingNavItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  static const List<String> _titles = <String>[
    'Pocket Budget',
    'Spending Chart',
    'Settings',
  ];

  static const List<String> _subtitles = <String>[
    'Private offline ledger',
    'Category insights',
    'Preferences & appearance',
  ];

  late PageController _pageController;
  final ValueNotifier<double> _pagePosition = ValueNotifier<double>(0.0);
  ExpenseController? _fallbackExpenseController;
  int _currentIndex = 0;
  bool _isAnimatingToTab = false;
  bool? _wasTablet;

  ExpenseController get _effectiveExpenseController =>
      widget.expenseController ?? _fallbackExpenseController!;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _pageController = PageController()..addListener(_handlePageScroll);
    if (widget.expenseController == null) {
      _fallbackExpenseController = ExpenseController(
        repository: _InMemoryExpenseRepository(),
        clock: widget.clock,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isTablet = MediaQuery.sizeOf(context).width >= 600;
    final wasTablet = _wasTablet;
    _wasTablet = isTablet;
    if (wasTablet == true && !isTablet) {
      _pageController.removeListener(_handlePageScroll);
      _pageController.dispose();
      _pageController = PageController(initialPage: _currentIndex)
        ..addListener(_handlePageScroll);
      _pagePosition.value = _currentIndex.toDouble();
    }
  }

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expenseController != null && _fallbackExpenseController != null) {
      _fallbackExpenseController!.dispose();
      _fallbackExpenseController = null;
    } else if (widget.expenseController == null &&
        _fallbackExpenseController == null) {
      _fallbackExpenseController = ExpenseController(
        repository: _InMemoryExpenseRepository(),
        clock: widget.clock,
      );
    }
  }

  void _handlePageScroll() {
    if (!_pageController.hasClients) return;
    final nextPage = _pageController.page;
    if (nextPage == null) return;
    if ((nextPage - _pagePosition.value).abs() > 0.001) {
      _pagePosition.value = nextPage;
    }
  }

  void _handlePageChanged(int index) {
    if (index == _currentIndex) return;
    if (!_isAnimatingToTab) {
      HapticFeedback.selectionClick();
    }
    setState(() => _currentIndex = index);
  }

  Future<void> _selectTab(int index) async {
    final isTablet = MediaQuery.sizeOf(context).width >= 600;
    if (isTablet) {
      if (index == _currentIndex) return;
      HapticFeedback.selectionClick();
      setState(() => _currentIndex = index);
      _pagePosition.value = index.toDouble();
      return;
    }

    if (index == _currentIndex && (_pagePosition.value - index).abs() < 0.01) {
      return;
    }
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    setState(() => _currentIndex = index);
    if (!_pageController.hasClients) {
      _pagePosition.value = index.toDouble();
      return;
    }
    if (disableAnimations) {
      _pageController.jumpToPage(index);
      _pagePosition.value = index.toDouble();
      return;
    }

    _isAnimatingToTab = true;
    try {
      await _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _isAnimatingToTab = false;
    }
  }

  void _showFeedbackSnackBar(SnackBar snackBar) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  void _showUndoDeleteSnackBar(Expense expense) {
    final currency = widget.settingsController.currency!;
    _showFeedbackSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: ListenableBuilder(
          listenable: widget.settingsController,
          builder: (context, _) {
            final formattedAmount = MoneyFormatter.formatDisplay(
              expense.amountMinor,
              currency,
              hideMoney: widget.settingsController.hideMoney,
            );
            return Text(
              'Deleted ${expense.category.label} ($formattedAmount)',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            );
          },
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            _effectiveExpenseController.restoreExpense(expense);
          },
        ),
      ),
    );
  }

  Future<void> _openExpenseForm({Expense? initialExpense}) async {
    final currency = widget.settingsController.currency!;
    final beforeExpenses = List<Expense>.from(
      _effectiveExpenseController.expenses,
    );
    final result = await showExpenseForm(
      context,
      currency: currency,
      expenseController: _effectiveExpenseController,
      initialExpense: initialExpense,
      hideMoney: widget.settingsController.hideMoney,
      currentDate: _now(),
    );

    if (!mounted || result == null) return;

    switch (result.action) {
      case ExpenseFormAction.saved:
        final selectedMonth = _effectiveExpenseController.selectedMonth;
        final saved = result.expense;
        final targetMonth = DateTime(saved.date.year, saved.date.month);
        final isCrossMonth = targetMonth.year != selectedMonth.year ||
            targetMonth.month != selectedMonth.month;
        final budgetMinor = widget.settingsController.monthlyBudgetMinor;

        final beforeSpent = beforeExpenses
            .where(
              (e) =>
                  e.date.year == targetMonth.year &&
                  e.date.month == targetMonth.month,
            )
            .fold<int>(0, (sum, e) => sum + e.amountMinor);
        final beforeLevel = BudgetSummary.evaluate(
          spentMinor: beforeSpent,
          budgetMinor: budgetMinor,
        ).level;
        final afterSummary = _effectiveExpenseController.budgetSummaryForMonth(
          targetMonth,
          budgetMinor,
        );
        final crossed = _effectiveExpenseController.crossedThreshold(
          before: beforeLevel,
          after: afterSummary.level,
        );

        if (crossed != null || isCrossMonth) {
          final monthLabel = DateFormatter.monthYear(saved.date);
          _showFeedbackSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: ListenableBuilder(
                listenable: widget.settingsController,
                builder: (context, _) {
                  final hideMoney = widget.settingsController.hideMoney;
                  final String message;
                  if (crossed == null) {
                    message = 'Saved to $monthLabel';
                  } else if (crossed == BudgetLevel.warning80) {
                    final warningText =
                        "Heads up: You've used ${afterSummary.percentUsed}% of your $monthLabel budget.";
                    message = isCrossMonth
                        ? 'Saved to $monthLabel • $warningText'
                        : warningText;
                  } else {
                    final overMinor = afterSummary.overBudgetMinor ?? 0;
                    final overSuffix = (!hideMoney && overMinor > 0)
                        ? ' (${MoneyFormatter.format(overMinor, currency)} over)'
                        : '';
                    final limitText =
                        "Budget limit reached: You've used ${afterSummary.percentUsed}% of your $monthLabel budget.$overSuffix";
                    message = isCrossMonth
                        ? 'Saved to $monthLabel • $limitText'
                        : limitText;
                  }

                  if (crossed == null) {
                    return Text(
                      message,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    );
                  }

                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  final iconColor = crossed == BudgetLevel.exceeded100
                      ? (isDark
                          ? PocketThemeTokens.light.dangerColor
                          : PocketThemeTokens.dark.dangerColor)
                      : (isDark
                          ? PocketThemeTokens.light.warningColor
                          : PocketThemeTokens.dark.warningColor);
                  return Row(
                    children: [
                      Icon(
                        crossed == BudgetLevel.exceeded100
                            ? Icons.error_outline_rounded
                            : Icons.warning_amber_rounded,
                        size: 20,
                        color: iconColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          message,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  );
                },
              ),
              action: isCrossMonth
                  ? SnackBarAction(
                      label: 'View',
                      onPressed: () {
                        _effectiveExpenseController.selectMonth(saved.date);
                      },
                    )
                  : null,
            ),
          );
        }
      case ExpenseFormAction.deleted:
        _showUndoDeleteSnackBar(result.expense);
    }
  }

  Future<void> _handleSwipeDismiss(Expense expense) async {
    final id = expense.id;
    if (id == null) return;
    final deleted = await _effectiveExpenseController.deleteExpense(id);
    if (!mounted) return;
    _showUndoDeleteSnackBar(deleted ?? expense);
  }

  @override
  void dispose() {
    _pageController.removeListener(_handlePageScroll);
    _pageController.dispose();
    _pagePosition.dispose();
    _fallbackExpenseController?.dispose();
    super.dispose();
  }

  Widget _buildActivePage({
    required AppCurrency currency,
    required bool hideMoney,
    bool withTabKey = false,
  }) {
    return switch (_currentIndex) {
      0 => HomeScreen(
          key: withTabKey ? const ValueKey<int>(0) : null,
          currency: currency,
          hideMoney: hideMoney,
          expenseController: _effectiveExpenseController,
          onAddExpense: () => _openExpenseForm(),
          onEditExpense: (expense) => _openExpenseForm(initialExpense: expense),
          onDismissExpense: _handleSwipeDismiss,
          monthlyBudgetMinor: widget.settingsController.monthlyBudgetMinor,
          onEditBudget: () => showBudgetEditor(
            context,
            currency: currency,
            settingsController: widget.settingsController,
          ),
        ),
      1 => ChartScreen(
          key: withTabKey ? const ValueKey<int>(1) : null,
          settingsController: widget.settingsController,
          expenseController: _effectiveExpenseController,
          onAddExpense: () => _openExpenseForm(),
        ),
      _ => SettingsScreen(
          key: withTabKey ? const ValueKey<int>(2) : null,
          settingsController: widget.settingsController,
          expenseController: _effectiveExpenseController,
          backupFileGateway: widget.backupFileGateway,
        ),
    };
  }

  Widget _buildRailLeading(
    BuildContext context, {
    required bool isWideTablet,
    required PocketThemeTokens tokens,
    required ColorScheme colors,
    required bool isDark,
  }) {
    final addShadow = BoxShadow(
      color: tokens.glowAccent.withValues(alpha: isDark ? 0.24 : 0.26),
      blurRadius: 16,
      spreadRadius: -2,
      offset: const Offset(0, 5),
    );

    final Widget addCta = isWideTablet
        ? SizedBox(
            width: 176,
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [addShadow],
              ),
              child: FilledButton.icon(
                key: const Key('rail_add_expense_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => _openExpenseForm(),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  'Add',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          )
        : SizedBox(
            width: 48,
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [addShadow],
              ),
              child: IconButton.filled(
                key: const Key('rail_add_expense_button'),
                tooltip: 'Add expense',
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => _openExpenseForm(),
                icon: const Icon(Icons.add_rounded),
              ),
            ),
          );

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandEmblem(
            key: Key('home_header_emblem'),
            size: 42,
            glowOpacity: 0.22,
          ),
          const SizedBox(height: 14),
          addCta,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isTablet = width >= 600;
    final isWideTablet = width >= 960;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ListenableBuilder(
      listenable: widget.settingsController,
      builder: (context, _) {
        final currency = widget.settingsController.currency!;
        final hideMoney = widget.settingsController.hideMoney;

        final Widget header = _ShellHeader(
          title: _titles[_currentIndex],
          subtitle: _subtitles[_currentIndex],
          currency: currency,
          hideMoney: hideMoney,
          showEmblem: !isTablet,
          onToggleHideMoney: () {
            HapticFeedback.selectionClick();
            widget.settingsController.toggleHideMoney();
          },
        );

        return Scaffold(
          extendBody: !isTablet,
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: tokens.canvasGradient),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Soft top ambient radial wash so the canvas has subtle depth
                // in both Porcelain Light and Obsidian Dark modes.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.65, -0.95),
                        radius: 1.15,
                        colors: [
                          tokens.glowAccent.withValues(
                            alpha: isDark ? 0.16 : 0.09,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                if (isTablet)
                  Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: tokens.cardGradient,
                        ),
                        child: SafeArea(
                          right: false,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isWideTablet ? 280 : 80,
                            ),
                            child: NavigationRail(
                              key: const Key('adaptive_navigation_rail'),
                              scrollable: true,
                              extended: isWideTablet,
                              labelType: isWideTablet
                                  ? NavigationRailLabelType.none
                                  : NavigationRailLabelType.all,
                              minWidth: isWideTablet ? 80 : 72,
                              minExtendedWidth: 208,
                              backgroundColor: Colors.transparent,
                              indicatorColor: colors.primaryContainer,
                              selectedIconTheme: IconThemeData(
                                color: colors.onPrimaryContainer,
                              ),
                              unselectedIconTheme: IconThemeData(
                                color: colors.onSurfaceVariant,
                              ),
                              selectedLabelTextStyle:
                                  theme.textTheme.labelMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                              unselectedLabelTextStyle:
                                  theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                              selectedIndex: _currentIndex,
                              onDestinationSelected: _selectTab,
                              leading: _buildRailLeading(
                                context,
                                isWideTablet: isWideTablet,
                                tokens: tokens,
                                colors: colors,
                                isDark: isDark,
                              ),
                              destinations: [
                                for (var i = 0; i < _navItems.length; i++)
                                  NavigationRailDestination(
                                    icon: Icon(_navItems[i].icon),
                                    selectedIcon:
                                        Icon(_navItems[i].selectedIcon),
                                    label: isWideTablet
                                        ? Text(
                                            _navItems[i].label,
                                            key: Key('rail_destination_$i'),
                                          )
                                        : ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 72,
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                _navItems[i].label,
                                                key: Key('rail_destination_$i'),
                                                maxLines: 1,
                                              ),
                                            ),
                                          ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: tokens.cardBorder,
                      ),
                      Expanded(
                        child: SafeArea(
                          left: false,
                          bottom: false,
                          child: Column(
                            children: [
                              header,
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: disableAnimations
                                      ? Duration.zero
                                      : const Duration(milliseconds: 220),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (child, animation) {
                                    if (disableAnimations) return child;
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                                  child: _buildActivePage(
                                    currency: currency,
                                    hideMoney: hideMoney,
                                    withTabKey: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        header,
                        Expanded(
                          child: PageView(
                            key: const Key('home_shell_page_view'),
                            controller: _pageController,
                            physics: const BouncingScrollPhysics(),
                            onPageChanged: _handlePageChanged,
                            children: [
                              HomeScreen(
                                currency: currency,
                                hideMoney: hideMoney,
                                expenseController: _effectiveExpenseController,
                                onAddExpense: () => _openExpenseForm(),
                                onEditExpense: (expense) =>
                                    _openExpenseForm(initialExpense: expense),
                                onDismissExpense: _handleSwipeDismiss,
                                monthlyBudgetMinor:
                                    widget.settingsController.monthlyBudgetMinor,
                                onEditBudget: () => showBudgetEditor(
                                  context,
                                  currency: currency,
                                  settingsController: widget.settingsController,
                                ),
                              ),
                              ChartScreen(
                                settingsController: widget.settingsController,
                                expenseController: _effectiveExpenseController,
                                onAddExpense: () => _openExpenseForm(),
                              ),
                              SettingsScreen(
                                settingsController: widget.settingsController,
                                expenseController: _effectiveExpenseController,
                                backupFileGateway: widget.backupFileGateway,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: !isTablet && _currentIndex == 0
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.glowAccent.withValues(
                          alpha: isDark ? 0.28 : 0.32,
                        ),
                        blurRadius: 18,
                        spreadRadius: -2,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: FloatingActionButton.extended(
                    key: const Key('add_expense_fab'),
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    onPressed: () => _openExpenseForm(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Add',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                )
              : null,
          bottomNavigationBar: isTablet
              ? null
              : FloatingNavBar(
                  items: _navItems,
                  selectedIndex: _currentIndex,
                  pagePositionListenable: _pagePosition,
                  onItemSelected: _selectTab,
                ),
        );
      },
    );
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.title,
    required this.subtitle,
    required this.currency,
    required this.hideMoney,
    required this.showEmblem,
    required this.onToggleHideMoney,
  });

  final String title;
  final String subtitle;
  final AppCurrency currency;
  final bool hideMoney;
  final bool showEmblem;
  final VoidCallback onToggleHideMoney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          if (showEmblem) ...[
            const BrandEmblem(
              key: Key('home_header_emblem'),
              size: 40,
              glowOpacity: 0.22,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: AnimatedSwitcher(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ...previousChildren,
                  ?currentChild,
                ],
              ),
              transitionBuilder: (child, animation) {
                if (disableAnimations) return child;
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.18),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: Column(
                key: ValueKey<String>(title),
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.45,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: tokens.cardGradient,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: tokens.cardShadow,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: tokens.glowAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    currency.code,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            key: const Key('privacy_eye_button'),
            tooltip: hideMoney ? 'Show amounts' : 'Hide amounts',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            style: IconButton.styleFrom(
              backgroundColor: tokens.subtleSurface,
              side: BorderSide(color: tokens.cardBorder),
            ),
            onPressed: onToggleHideMoney,
            icon: AnimatedSwitcher(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                if (disableAnimations) return child;
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.85,
                      end: 1.0,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: Icon(
                hideMoney
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                key: ValueKey<bool>(hideMoney),
                size: 20,
                color: hideMoney ? colors.primary : colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lightweight in-memory fallback repository when [HomeShell] is constructed
/// without an explicit [ExpenseController] (e.g., isolated Phase 1 widget tests).
class _InMemoryExpenseRepository implements ExpenseRepository {
  final List<Expense> _items = <Expense>[];
  int _nextId = 1;

  @override
  Future<List<Expense>> getAll() async => List<Expense>.from(_items);

  @override
  Future<Expense> insert(Expense expense) async {
    final assignedId = expense.id ?? _nextId++;
    if (assignedId >= _nextId) {
      _nextId = assignedId + 1;
    }
    final saved = expense.copyWith(id: assignedId);
    _items.removeWhere((e) => e.id == assignedId);
    _items.add(saved);
    return saved;
  }

  @override
  Future<void> update(Expense expense) async {
    final index = _items.indexWhere((e) => e.id == expense.id);
    if (index >= 0) {
      _items[index] = expense;
    }
  }

  @override
  Future<void> delete(int id) async {
    _items.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<Expense>> replaceAll(List<Expense> expenses) async {
    final snapshot = List<Expense>.from(_items);
    final previousNextId = _nextId;
    try {
      _items.clear();
      final saved = <Expense>[];
      for (final expense in expenses) {
        saved.add(await insert(expense));
      }
      return saved;
    } catch (_) {
      _items
        ..clear()
        ..addAll(snapshot);
      _nextId = previousNextId;
      rethrow;
    }
  }
}
