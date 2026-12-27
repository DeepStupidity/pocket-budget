import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/budget_status.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Morphing monthly budget status banner displayed below the Hero balance card.
///
/// Uses [AnimatedContainer] and [TweenAnimationBuilder] without [GlowCard] so
/// the Hero [GlowCard] remains unique on [HomeScreen].
class BudgetBanner extends StatelessWidget {
  const BudgetBanner({
    super.key,
    required this.summary,
    required this.currency,
    required this.hideMoney,
    required this.onTap,
  });

  final BudgetSummary summary;
  final AppCurrency currency;
  final bool hideMoney;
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
    final borderRadius = BorderRadius.circular(20);

    if (summary.level == BudgetLevel.noBudget) {
      return AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: tokens.cardGradientTop,
          borderRadius: borderRadius,
          border: Border.all(color: tokens.cardBorder),
          boxShadow: [
            BoxShadow(
              color: tokens.cardShadow,
              blurRadius: 14,
              spreadRadius: -3,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final useCompactHeader = constraints.maxWidth < 340;
                  final ctaButton = FilledButton.tonal(
                    key: const Key('set_budget_cta'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onTap,
                    child: const Text(
                      'Set budget',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  );

                  if (useCompactHeader) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 18,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Set a monthly budget',
                                  maxLines: 1,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              fit: FlexFit.loose,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: ctaButton,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Get alerts at 80% and 100% of your limit',
                            maxLines: 1,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: tokens.subtleSurface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: tokens.cardBorder),
                              ),
                              child: Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 18,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Set a monthly budget',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    'Get alerts at 80% and 100% of your limit',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        fit: FlexFit.loose,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: ctaButton,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    final isDark = theme.brightness == Brightness.dark;
    final Color surfaceColor;
    final Color borderColor;
    final Color accentColor;
    final Color foregroundColor;
    final Color trackColor;
    final Color pillBackground;
    final IconData statusIcon;

    switch (summary.level) {
      case BudgetLevel.onTrack:
        surfaceColor = tokens.cardGradientTop;
        borderColor = tokens.cardBorder;
        accentColor = colors.primary;
        foregroundColor = colors.onSurface;
        trackColor = tokens.subtleSurface;
        pillBackground = colors.primaryContainer;
        statusIcon = Icons.track_changes_rounded;
      case BudgetLevel.warning80:
        surfaceColor = tokens.warningSurface;
        borderColor = tokens.warningColor.withValues(alpha: 0.45);
        accentColor = tokens.warningColor;
        foregroundColor =
            isDark ? tokens.warningColor : const Color(0xFF92400E);
        trackColor = tokens.warningColor.withValues(alpha: 0.18);
        pillBackground = tokens.warningColor.withValues(alpha: 0.16);
        statusIcon = Icons.warning_amber_rounded;
      case BudgetLevel.exceeded100:
        surfaceColor = tokens.dangerSurface;
        borderColor = tokens.dangerColor.withValues(alpha: 0.45);
        accentColor = tokens.dangerColor;
        foregroundColor =
            isDark ? tokens.dangerColor : const Color(0xFFB91C1C);
        trackColor = tokens.dangerColor.withValues(alpha: 0.18);
        pillBackground = tokens.dangerColor.withValues(alpha: 0.16);
        statusIcon = Icons.error_outline_rounded;
      case BudgetLevel.noBudget:
        surfaceColor = tokens.cardGradientTop;
        borderColor = tokens.cardBorder;
        accentColor = colors.primary;
        foregroundColor = colors.onSurface;
        trackColor = tokens.subtleSurface;
        pillBackground = colors.primaryContainer;
        statusIcon = Icons.account_balance_wallet_outlined;
    }

    final percentUsed = summary.percentUsed ?? 0;
    final budgetMinor = summary.budgetMinor ?? 0;
    final remainingMinor = summary.remainingMinor ?? 0;
    final overBudgetMinor = summary.overBudgetMinor ?? 0;

    final formattedBudget = MoneyFormatter.formatDisplay(
      budgetMinor,
      currency,
      hideMoney: hideMoney,
    );
    final formattedRemaining = MoneyFormatter.formatDisplay(
      remainingMinor,
      currency,
      hideMoney: hideMoney,
    );
    final formattedSpent = MoneyFormatter.formatDisplay(
      summary.spentMinor,
      currency,
      hideMoney: hideMoney,
    );
    final formattedOver = MoneyFormatter.formatDisplay(
      overBudgetMinor,
      currency,
      hideMoney: hideMoney,
    );

    final String headlineText;
    switch (summary.level) {
      case BudgetLevel.onTrack:
        headlineText = 'Monthly budget';
      case BudgetLevel.warning80:
        headlineText = 'Approaching monthly budget • $percentUsed% used';
      case BudgetLevel.exceeded100:
        headlineText = overBudgetMinor > 0
            ? 'Over budget by $formattedOver • $percentUsed% used'
            : 'Monthly budget reached • $percentUsed% used';
      case BudgetLevel.noBudget:
        headlineText = 'Monthly budget';
    }

    final progressDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 280);

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.cardShadow,
            blurRadius: 14,
            spreadRadius: -3,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('budget_banner_card'),
          borderRadius: borderRadius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: pillBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        statusIcon,
                        size: 18,
                        color: summary.level == BudgetLevel.onTrack
                            ? accentColor
                            : foregroundColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          headlineText,
                          style: AppTheme.tabularFigures(
                            theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: foregroundColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (summary.level == BudgetLevel.onTrack) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        fit: FlexFit.loose,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: pillBackground,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$percentUsed% used',
                              maxLines: 1,
                              style: AppTheme.tabularFigures(
                                theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: summary.progressFraction),
                  duration: progressDuration,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        color: accentColor,
                        backgroundColor: trackColor,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                if (summary.level == BudgetLevel.exceeded100)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$formattedSpent of $formattedBudget budget',
                      maxLines: 1,
                      style: AppTheme.tabularFigures(
                        theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$formattedRemaining left',
                          maxLines: 1,
                          style: AppTheme.tabularFigures(
                            theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'of $formattedBudget budget',
                          maxLines: 1,
                          style: AppTheme.tabularFigures(
                            theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
