import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_editor_sheet.dart';
import '../widgets/staggered_entrance.dart';

/// Settings tab displaying Monthly Budget setup, locked Currency, Appearance,
/// and offline privacy assurance in a centered tablet-adaptable layout.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsController,
    this.onEditMonthlyBudget,
  });

  final SettingsController settingsController;
  final VoidCallback? onEditMonthlyBudget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final bottomClearance = math.max(
      120.0,
      MediaQuery.paddingOf(context).bottom + 102.0,
    );

    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final currency = settingsController.currency!;
        final monthlyBudgetMinor = settingsController.monthlyBudgetMinor;
        final hideMoney = settingsController.hideMoney;
        final hasBudget =
            monthlyBudgetMinor != null && monthlyBudgetMinor > 0;

        final budgetLabel = hasBudget
            ? MoneyFormatter.formatDisplay(
                monthlyBudgetMinor,
                currency,
                hideMoney: hideMoney,
              )
            : 'Not set';

        return ListView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottomClearance),
          children: [
            _TabletCentered(
              child: StaggeredEntrance(
                index: 0,
                child: _SettingsCard(
                  padding: EdgeInsets.zero,
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      key: const Key('settings_monthly_budget_card'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      onTap: onEditMonthlyBudget ??
                          () => showBudgetEditor(
                                context,
                                currency: currency,
                                settingsController: settingsController,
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
                          Icons.account_balance_wallet_outlined,
                          color: colors.primary,
                        ),
                      ),
                      title: Text(
                        'Monthly budget',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        budgetLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hasBudget
                            ? AppTheme.tabularFigures(
                                theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            : theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.subtleSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: tokens.cardBorder),
                        ),
                        child: Text(
                          hasBudget ? 'Edit' : 'Set',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _TabletCentered(
              child: StaggeredEntrance(
                index: 1,
                child: _SettingsCard(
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
                index: 2,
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
                    _SettingsCard(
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
                index: 3,
                child: _SettingsCard(
                  padding: const EdgeInsets.all(18),
                  useSubtleTint: true,
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color:
                              colors.primaryContainer.withValues(alpha: 0.6),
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
      },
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

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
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
