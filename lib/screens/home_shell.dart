import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/animated_money_text.dart';
import '../widgets/brand_emblem.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/glow_card.dart';
import '../widgets/staggered_entrance.dart';

/// Main Material 3 shell with swipeable [PageView] tabs synced in real time
/// with a floating rounded stretching-pill [FloatingNavBar].
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.settingsController,
  });

  final SettingsController settingsController;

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
  int _currentIndex = 0;
  double _pagePosition = 0.0;
  bool _isAnimatingToTab = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController()..addListener(_handlePageScroll);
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

  @override
  void dispose() {
    _pageController.removeListener(_handlePageScroll);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = PocketThemeTokens.of(context);
    final currency = widget.settingsController.currency!;
    final isDark = theme.brightness == Brightness.dark;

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
                      tokens.glowAccent.withValues(alpha: isDark ? 0.16 : 0.09),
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
                  ),
                  Expanded(
                    child: PageView(
                      key: const Key('home_shell_page_view'),
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: _handlePageChanged,
                      children: [
                        _HomePlaceholderTab(currency: currency),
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
      bottomNavigationBar: FloatingNavBar(
        items: _navItems,
        selectedIndex: _currentIndex,
        pagePosition: _pagePosition,
        onItemSelected: _selectTab,
      ),
    );
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.title,
    required this.subtitle,
    required this.currency,
  });

  final String title;
  final String subtitle;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          const BrandEmblem(
            key: Key('home_header_emblem'),
            size: 40,
            glowOpacity: 0.22,
          ),
          const SizedBox(width: 12),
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
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
                const SizedBox(width: 6),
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
        ],
      ),
    );
  }
}

class _HomePlaceholderTab extends StatelessWidget {
  const _HomePlaceholderTab({required this.currency});

  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final monthLabel = DateFormatter.monthYear(DateTime.now()).toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
      children: [
        StaggeredEntrance(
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
            // Continuous velvety slow glow on live phones; finite single cycle
            // in widget tests so pumpAndSettle never hangs.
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
                    amountMinor: 0,
                    currency: currency,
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
        const SizedBox(height: 18),
        StaggeredEntrance(
          index: 1,
          child: _DepthCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.primaryContainer,
                        tokens.subtleSurface,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 28,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ready for your expenses',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Adding, editing, and deleting expenses will arrive in Phase 2.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          index: 2,
          child: Row(
            children: [
              Expanded(
                child: _DepthCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.track_changes_rounded,
                        size: 22,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Budget Alerts',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '80% & 100% warnings',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DepthCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.donut_large_rounded,
                        size: 22,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Category Chart',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Monthly breakdown',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
      children: [
        StaggeredEntrance(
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

    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
          children: [
            StaggeredEntrance(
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
            const SizedBox(height: 22),
            StaggeredEntrance(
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
            const SizedBox(height: 16),
            StaggeredEntrance(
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
          ],
        );
      },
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
