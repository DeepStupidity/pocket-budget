import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/expense_repository.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/animated_money_text.dart';
import '../widgets/brand_emblem.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/glow_card.dart';
import '../widgets/staggered_entrance.dart';
import 'expense_form_sheet.dart';

/// Main Material 3 shell with swipeable [PageView] tabs synced in real time
/// with a floating rounded stretching-pill [FloatingNavBar].
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.settingsController,
    this.expenseController,
    this.clock,
  });

  final SettingsController settingsController;
  final ExpenseController? expenseController;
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

  late final PageController _pageController;
  ExpenseController? _fallbackExpenseController;
  int _currentIndex = 0;
  double _pagePosition = 0.0;
  bool _isAnimatingToTab = false;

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
    if ((nextPage - _pagePosition).abs() > 0.001) {
      setState(() => _pagePosition = nextPage);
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
    if (index == _currentIndex && (_pagePosition - index).abs() < 0.01) {
      return;
    }
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    setState(() => _currentIndex = index);
    if (disableAnimations) {
      _pageController.jumpToPage(index);
      setState(() => _pagePosition = index.toDouble());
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
            return Text('Deleted ${expense.category.label} ($formattedAmount)');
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
        final now = _now();
        final saved = result.expense;
        if (saved.date.year != now.year || saved.date.month != now.month) {
          _showFeedbackSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Saved to ${DateFormatter.monthYear(saved.date)}'),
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
    _fallbackExpenseController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.settingsController,
        _effectiveExpenseController,
      ]),
      builder: (context, _) {
        final currency = widget.settingsController.currency!;
        final hideMoney = widget.settingsController.hideMoney;

        return Scaffold(
          extendBody: true,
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
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _ShellHeader(
                        title: _titles[_currentIndex],
                        subtitle: _subtitles[_currentIndex],
                        currency: currency,
                        hideMoney: hideMoney,
                        onToggleHideMoney: () {
                          HapticFeedback.selectionClick();
                          widget.settingsController.toggleHideMoney();
                        },
                      ),
                      Expanded(
                        child: PageView(
                          key: const Key('home_shell_page_view'),
                          controller: _pageController,
                          physics: const BouncingScrollPhysics(),
                          onPageChanged: _handlePageChanged,
                          children: [
                            _HomeTab(
                              currency: currency,
                              hideMoney: hideMoney,
                              expenseController: _effectiveExpenseController,
                              now: _now(),
                              onAddExpense: () => _openExpenseForm(),
                              onEditExpense: (expense) =>
                                  _openExpenseForm(initialExpense: expense),
                              onDismissExpense: _handleSwipeDismiss,
                            ),
                            const _ChartPlaceholderTab(),
                            _SettingsTab(
                              settingsController: widget.settingsController,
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
          floatingActionButton: _currentIndex == 0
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
          bottomNavigationBar: FloatingNavBar(
            items: _navItems,
            selectedIndex: _currentIndex,
            pagePosition: _pagePosition,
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
    required this.onToggleHideMoney,
  });

  final String title;
  final String subtitle;
  final AppCurrency currency;
  final bool hideMoney;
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
          const BrandEmblem(
            key: Key('home_header_emblem'),
            size: 40,
            glowOpacity: 0.22,
          ),
          const SizedBox(width: 10),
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

class _HomeTab extends StatelessWidget {
  const _HomeTab({
    required this.currency,
    required this.hideMoney,
    required this.expenseController,
    required this.now,
    required this.onAddExpense,
    required this.onEditExpense,
    required this.onDismissExpense,
  });

  final AppCurrency currency;
  final bool hideMoney;
  final ExpenseController expenseController;
  final DateTime now;
  final VoidCallback onAddExpense;
  final ValueChanged<Expense> onEditExpense;
  final ValueChanged<Expense> onDismissExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final monthLabel = DateFormatter.monthYear(now).toUpperCase();
    final currentExpenses = expenseController.currentMonthExpenses;
    final totalMinor = expenseController.currentMonthTotalMinor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 168),
      children: [
        _TabletCentered(
          child: StaggeredEntrance(
            index: 0,
            child: GlowCard(
              showAmbientAsset: true,
              showGlassSheen: true,
              gradient: tokens.heroGradient,
              backgroundColor: tokens.heroBackground,
              borderColor: tokens.glowAccent.withValues(alpha: 0.34),
              glowColor: tokens.glowAccent,
              glowOpacity: 0.24,
              enableGlowPulse: true,
              // Continuous velvety slow glow on live phones; finite single
              // cycle in widget tests so pumpAndSettle never hangs.
              glowPulseCycles: GlowCard.isLiveAppBinding ? null : 1,
              pulseDuration: const Duration(milliseconds: 3600),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: tokens.glowAccent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: tokens.glowAccent.withValues(alpha: 0.8),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$monthLabel • TOTAL',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.heroMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AnimatedMoneyText(
                      amountMinor: totalMinor,
                      currency: currency,
                      hideMoney: hideMoney,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: tokens.heroForeground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 1,
                    color: tokens.heroForeground.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeroMetaPill(
                        icon: Icons.payments_outlined,
                        label: '${currency.name} (${currency.code})',
                        tokens: tokens,
                      ),
                      _HeroMetaPill(
                        icon: Icons.lock_outline_rounded,
                        label: 'On-device only',
                        tokens: tokens,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (currentExpenses.isEmpty)
          _TabletCentered(
            child: StaggeredEntrance(
              index: 1,
              child: _DepthCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.primaryContainer,
                            tokens.subtleSurface,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Icon(
                        Icons.receipt_long_rounded,
                        size: 30,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No expenses this month',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Log your first expense offline. Tap any entry anytime to edit or swipe to remove.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      key: const Key('empty_add_expense_button'),
                      onPressed: onAddExpense,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'Add expense',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          _TabletCentered(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        'THIS MONTH',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.subtleSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tokens.cardBorder),
                      ),
                      child: Text(
                        '${currentExpenses.length} ${currentExpenses.length == 1 ? 'entry' : 'entries'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (var i = 0; i < currentExpenses.length; i++)
            _TabletCentered(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExpenseListItem(
                  expense: currentExpenses[i],
                  currency: currency,
                  hideMoney: hideMoney,
                  onTap: () => onEditExpense(currentExpenses[i]),
                  onDismissed: () => onDismissExpense(currentExpenses[i]),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _ExpenseListItem extends StatelessWidget {
  const _ExpenseListItem({
    required this.expense,
    required this.currency,
    required this.hideMoney,
    required this.onTap,
    required this.onDismissed,
  });

  final Expense expense;
  final AppCurrency currency;
  final bool hideMoney;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final brightness = theme.brightness;
    final category = expense.category;
    final trimmedNote = expense.note.trim();
    final hasNote = trimmedNote.isNotEmpty;
    final title = hasNote ? trimmedNote : category.label;
    final subtitle = hasNote
        ? '${category.label} • ${DateFormatter.shortDate(expense.date)}'
        : DateFormatter.shortDate(expense.date);

    return Dismissible(
      key: Key('dismiss_expense_${expense.id ?? expense.hashCode}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: tokens.dangerSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tokens.dangerColor.withValues(alpha: 0.35)),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: tokens.dangerColor,
        ),
      ),
      onDismissed: (_) => onDismissed(),
      child: _DepthCard(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('expense_item_${expense.id ?? expense.hashCode}'),
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: category.badgeColor(brightness),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      category.icon,
                      size: 22,
                      color: category.accentColor(brightness),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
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
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        MoneyFormatter.formatDisplay(
                          expense.amountMinor,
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
                  ),
                ],
              ),
            ),
          ),
        ),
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
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tokens.heroForeground.withValues(alpha: 0.9),
                letterSpacing: 0.1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPlaceholderTab extends StatelessWidget {
  const _ChartPlaceholderTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        _TabletCentered(
          child: StaggeredEntrance(
            index: 0,
            child: _DepthCard(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colors.primaryContainer,
                          tokens.subtleSurface,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Icon(
                      Icons.donut_large_rounded,
                      size: 34,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Category Chart',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Interactive spending breakdown by category will be added in Phase 5.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.settingsController});

  final SettingsController settingsController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final currency = settingsController.currency!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        _TabletCentered(
          child: StaggeredEntrance(
            index: 0,
            child: _DepthCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.subtleSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.cardBorder),
                  ),
                  child: Icon(
                    Icons.payments_outlined,
                    color: colors.primary,
                  ),
                ),
                title: Text(
                  'Currency',
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text('${currency.name} (${currency.code})'),
                trailing: Chip(
                  backgroundColor: tokens.subtleSurface,
                  side: BorderSide(color: tokens.cardBorder),
                  label: const Text('Locked'),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        _TabletCentered(
          child: StaggeredEntrance(
            index: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'APPEARANCE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                _DepthCard(
                  padding: const EdgeInsets.all(14),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {settingsController.themeMode},
                    onSelectionChanged: (selection) {
                      HapticFeedback.selectionClick();
                      settingsController.setThemeMode(selection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _TabletCentered(
          child: StaggeredEntrance(
            index: 2,
            child: _DepthCard(
              padding: const EdgeInsets.all(18),
              useSubtleTint: true,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.shield_outlined,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Private • Offline • Simple',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'All preferences and ledger data stay locally on your device.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Subtle top-lit gradient surface card with hairline border & soft elevation.
class _DepthCard extends StatelessWidget {
  const _DepthCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.useSubtleTint = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool useSubtleTint;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketThemeTokens.of(context);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: useSubtleTint ? tokens.subtleSurface : null,
        gradient: useSubtleTint ? null : tokens.cardGradient,
        borderRadius: BorderRadius.circular(20),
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
      child: child,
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
}
