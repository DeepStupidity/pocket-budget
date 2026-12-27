import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Lean, swipe-to-delete Material 3 expense row with flat 1px hairline border
/// (zero per-item [BoxShadow]) and responsive amount scaling.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: tokens.cardGradient,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tokens.cardBorder),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('expense_item_${expense.id ?? expense.hashCode}'),
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final amountMaxWidth =
                    constraints.maxWidth < 320 ? 132.0 : 180.0;

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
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
                        constraints: BoxConstraints(maxWidth: amountMaxWidth),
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
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
