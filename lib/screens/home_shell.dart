import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/animated_money_text.dart';
import '../widgets/glow_card.dart';

/// Main Material 3 shell with bottom navigation (Home, Chart, Settings).
///
/// Phase 1.5 sets up the Quiet Luxury Emerald & Porcelain theme, navigation,
/// luminous hero card, and persisted currency/theme preferences.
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
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final currency = widget.settingsController.currency!;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final Widget activePage = switch (_currentIndex) {
      0 => _HomePlaceholderTab(
          key: const ValueKey<int>(0),
          currency: currency,
        ),
      1 => const _ChartPlaceholderTab(
          key: ValueKey<int>(1),
        ),
      _ => _SettingsMilestone1Tab(
          key: const ValueKey<int>(2),
          settingsController: widget.settingsController,
        ),
    };

    const titles = <String>['Pocket Budget', 'Spending Chart', 'Settings'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
      ),
      body: AnimatedSwitcher(
        duration:
            disableAnimations ? Duration.zero : const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          if (disableAnimations) {
            return child;
          }
          final slideAnimation = Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation);
          final scaleAnimation = Tween<double>(
            begin: 0.985,
            end: 1.0,
          ).animate(animation);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: slideAnimation,
              child: ScaleTransition(
                scale: scaleAnimation,
                child: child,
              ),
            ),
          );
        },
        child: activePage,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Chart',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _HomePlaceholderTab extends StatelessWidget {
  const _HomePlaceholderTab({
    super.key,
    required this.currency,
  });

  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final monthLabel = DateFormatter.monthYear(DateTime.now());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlowCard(
          showAmbientAsset: true,
          backgroundColor: tokens.heroBackground,
          borderColor: tokens.glowAccent.withValues(alpha: 0.35),
          glowColor: tokens.glowAccent,
          enableGlowPulse: true,
          glowPulseCycles: 2,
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
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$monthLabel Total',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: tokens.heroMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AnimatedMoneyText(
                amountMinor: 0,
                currency: currency,
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: tokens.heroForeground,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Currency set to ${currency.name} (${currency.code})',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.heroMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: tokens.subtleSurface,
                    borderRadius: BorderRadius.circular(14),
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
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Adding, editing, and deleting expenses will arrive in Milestone 2.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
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

class _ChartPlaceholderTab extends StatelessWidget {
  const _ChartPlaceholderTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: tokens.subtleSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.donut_large_rounded,
                    size: 32,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Category Chart',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Spending breakdown by category will be added in Milestone 5.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsMilestone1Tab extends StatelessWidget {
  const _SettingsMilestone1Tab({
    super.key,
    required this.settingsController,
  });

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
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tokens.subtleSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.payments_outlined,
                    color: colors.primary,
                  ),
                ),
                title: const Text('Currency'),
                subtitle: Text('${currency.name} (${currency.code})'),
                trailing: Chip(
                  backgroundColor: tokens.subtleSurface,
                  side: BorderSide(color: tokens.cardBorder),
                  label: const Text('Locked'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Appearance',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<ThemeMode>(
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
                        settingsController.setThemeMode(selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: tokens.subtleSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Private • Offline • Simple',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'All preferences and ledger data stay locally on your device.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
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
