import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/brand_emblem.dart';
import '../widgets/staggered_entrance.dart';

/// First-launch screen where the user picks one currency (IQD or USD).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onCurrencyConfirmed,
    this.onRestoreBackup,
  });

  final Future<void> Function(AppCurrency currency) onCurrencyConfirmed;
  final Future<void> Function()? onRestoreBackup;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  AppCurrency? _selected;
  bool _isSaving = false;
  bool _isRestoring = false;

  bool get _isBusy => _isSaving || _isRestoring;

  Future<void> _confirmSelection() async {
    final chosen = _selected;
    if (chosen == null || _isBusy) return;

    HapticFeedback.lightImpact();
    setState(() => _isSaving = true);
    try {
      await widget.onCurrencyConfirmed(chosen);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleRestoreBackup() async {
    final restore = widget.onRestoreBackup;
    if (restore == null || _isBusy) return;

    HapticFeedback.selectionClick();
    setState(() => _isRestoring = true);
    try {
      await restore();
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.canvasGradient),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.85),
                    radius: 1.05,
                    colors: [
                      tokens.glowAccent.withValues(
                        alpha: theme.brightness == Brightness.dark ? 0.16 : 0.11,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        minWidth: constraints.maxWidth,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 480,
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Spacer(),
                                  const Center(
                                    child: BrandEmblem(
                                      size: 82,
                                      glowOpacity: 0.26,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  StaggeredEntrance(
                                    index: 0,
                                    child: Column(
                                      children: [
                                        Text(
                                          'Pocket Budget',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.headlineMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Simple offline expense tracking.\nNo login, no ads — all data stays on your phone.',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 36),
                                  StaggeredEntrance(
                                    index: 1,
                                    child: Text(
                                      'Choose your currency',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  for (var i = 0;
                                      i < AppCurrency.values.length;
                                      i++) ...[
                                    StaggeredEntrance(
                                      index: i + 2,
                                      child: _CurrencyOptionCard(
                                        currency: AppCurrency.values[i],
                                        isSelected:
                                            _selected == AppCurrency.values[i],
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(
                                            () =>
                                                _selected = AppCurrency.values[i],
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  const SizedBox(height: 4),
                                  StaggeredEntrance(
                                    index: 4,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.info_outline_rounded,
                                          size: 18,
                                          color: colors.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'One currency is set per install with no automatic conversion.',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(flex: 2),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    key: const Key(
                                      'onboarding_continue_button',
                                    ),
                                    onPressed: _selected == null || _isBusy
                                        ? null
                                        : _confirmSelection,
                                    child: _isSaving
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text('Continue'),
                                  ),
                                  if (widget.onRestoreBackup != null) ...[
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      key: const Key(
                                        'onboarding_restore_backup_button',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(48),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                      ),
                                      onPressed: _isBusy
                                          ? null
                                          : _handleRestoreBackup,
                                      icon: const Icon(
                                        Icons.restore_rounded,
                                        size: 20,
                                      ),
                                      label: const Text('Restore from backup'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyOptionCard extends StatelessWidget {
  const _CurrencyOptionCard({
    required this.currency,
    required this.isSelected,
    required this.onTap,
  });

  final AppCurrency currency;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 260);
    final example = MoneyFormatter.format(currency.exampleAmountMinor, currency);

    return AnimatedScale(
      scale: isSelected && !disableAnimations ? 1.018 : 1.0,
      duration: animDuration,
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.primaryContainer.withValues(alpha: 0.65),
                    colors.primaryContainer.withValues(alpha: 0.28),
                  ],
                )
              : tokens.cardGradient,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colors.primary : tokens.cardBorder,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? tokens.glowAccent.withValues(alpha: 0.22)
                  : tokens.cardShadow,
              blurRadius: isSelected ? 22 : 12,
              spreadRadius: -3,
              offset: Offset(0, isSelected ? 8 : 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('currency_option_${currency.code}'),
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          isSelected ? colors.primary : tokens.subtleSurface,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: tokens.glowAccent.withValues(alpha: 0.3),
                                blurRadius: 12,
                              ),
                            ]
                          : const <BoxShadow>[],
                    ),
                    child: Center(
                      child: Text(
                        currency.code == 'USD' ? r'$' : 'IQD',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? colors.onPrimary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${currency.name} (${currency.code})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Example: $example',
                          style: AppTheme.tabularFigures(
                            theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: animDuration,
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey<bool>(isSelected),
                      color: isSelected ? colors.primary : colors.outline,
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
