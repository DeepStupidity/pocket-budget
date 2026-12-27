import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

enum ExpenseFormAction { saved, deleted }

@immutable
class ExpenseFormResult {
  const ExpenseFormResult({
    required this.action,
    required this.expense,
  });

  final ExpenseFormAction action;
  final Expense expense;
}

/// Opens the adaptive Add/Edit Expense form: a rounded Material 3 modal bottom
/// sheet on phones (`width < 600`) and a centered constrained dialog on tablets
/// (`width >= 600`).
Future<ExpenseFormResult?> showExpenseForm(
  BuildContext context, {
  required AppCurrency currency,
  required ExpenseController expenseController,
  Expense? initialExpense,
  bool hideMoney = false,
  DateTime? currentDate,
}) {
  final isTablet = MediaQuery.sizeOf(context).width >= 600;

  if (isTablet) {
    return showDialog<ExpenseFormResult>(
      context: context,
      builder: (dialogContext) {
        final tokens = PocketThemeTokens.of(dialogContext);
        return Dialog(
          backgroundColor: tokens.cardGradientTop,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ExpenseFormContent(
                currency: currency,
                expenseController: expenseController,
                initialExpense: initialExpense,
                hideMoney: hideMoney,
                currentDate: currentDate,
              ),
            ),
          ),
        );
      },
    );
  }

  return showModalBottomSheet<ExpenseFormResult>(
    context: context,
    backgroundColor: PocketThemeTokens.of(context).cardGradientTop,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: ExpenseFormContent(
            currency: currency,
            expenseController: expenseController,
            initialExpense: initialExpense,
            hideMoney: hideMoney,
            currentDate: currentDate,
          ),
        ),
      );
    },
  );
}

/// Reusable Material 3 form body for adding, editing, or deleting an expense.
class ExpenseFormContent extends StatefulWidget {
  const ExpenseFormContent({
    super.key,
    required this.currency,
    required this.expenseController,
    this.initialExpense,
    this.hideMoney = false,
    this.currentDate,
    this.onCompleted,
  });

  final AppCurrency currency;
  final ExpenseController expenseController;
  final Expense? initialExpense;
  final bool hideMoney;
  final DateTime? currentDate;
  final ValueChanged<ExpenseFormResult>? onCompleted;

  @override
  State<ExpenseFormContent> createState() => _ExpenseFormContentState();
}

class _ExpenseFormContentState extends State<ExpenseFormContent> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final FocusNode _amountFocusNode;

  late ExpenseCategory _selectedCategory;
  late DateTime _selectedDate;
  late bool _amountRevealed;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialExpense != null;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get _today => _dateOnly(widget.currentDate ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    final initial = widget.initialExpense;
    _selectedCategory = initial?.category ?? ExpenseCategory.food;
    _selectedDate = _dateOnly(initial?.date ?? _today);
    _amountRevealed = initial == null || !widget.hideMoney;
    _amountController = TextEditingController(
      text: (initial != null && _amountRevealed)
          ? MoneyFormatter.formatForInput(initial.amountMinor, widget.currency)
          : '',
    );
    _noteController = TextEditingController(text: initial?.note ?? '');
    _amountFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  void _revealAmountField() {
    final initial = widget.initialExpense;
    if (_amountRevealed || initial == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _amountRevealed = true;
      _amountController.text = MoneyFormatter.formatForInput(
        initial.amountMinor,
        widget.currency,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _amountFocusNode.requestFocus();
      }
    });
  }

  Future<void> _pickDate() async {
    final firstDate = DateTime(2000);
    final lastDate = _today;
    var initialDate = _selectedDate;
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = _dateOnly(picked);
      });
    }
  }

  Future<void> _handleSave() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final int amountMinor;
    if (!_amountRevealed && _isEditing) {
      amountMinor = widget.initialExpense!.amountMinor;
    } else {
      final parsed = MoneyFormatter.parseValidExpenseMinor(
        _amountController.text,
        widget.currency,
      );
      if (parsed == null) return;
      amountMinor = parsed;
    }

    setState(() => _isSubmitting = true);
    try {
      final note = _noteController.text.trim();
      final ExpenseFormResult result;
      if (_isEditing) {
        final updated = widget.initialExpense!.copyWith(
          amountMinor: amountMinor,
          category: _selectedCategory,
          date: _selectedDate,
          note: note,
        );
        await widget.expenseController.updateExpense(updated);
        result = ExpenseFormResult(
          action: ExpenseFormAction.saved,
          expense: updated,
        );
      } else {
        final saved = await widget.expenseController.addExpense(
          amountMinor: amountMinor,
          category: _selectedCategory,
          date: _selectedDate,
          note: note,
        );
        result = ExpenseFormResult(
          action: ExpenseFormAction.saved,
          expense: saved,
        );
      }
      if (!mounted) return;
      widget.onCompleted?.call(result);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(result);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    final initial = widget.initialExpense;
    final id = initial?.id;
    if (_isSubmitting || initial == null || id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) {
        final theme = Theme.of(confirmContext);
        final tokens = PocketThemeTokens.of(confirmContext);
        return AlertDialog(
          backgroundColor: tokens.cardGradientTop,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Delete expense?'),
          content: const Text(
            'This expense will be removed from your offline ledger.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(confirmContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm_delete_expense_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(88, 40),
                backgroundColor: tokens.dangerColor,
                foregroundColor: theme.colorScheme.onError,
              ),
              onPressed: () => Navigator.of(confirmContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      final deleted = await widget.expenseController.deleteExpense(id);
      if (!mounted) return;
      final result = ExpenseFormResult(
        action: ExpenseFormAction.deleted,
        expense: deleted ?? initial,
      );
      widget.onCompleted?.call(result);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(result);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final brightness = theme.brightness;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Form(
      key: _formKey,
      child: Column(
        key: const Key('expense_form_content'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Expense' : 'Add Expense',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_isEditing && widget.initialExpense?.id != null)
                IconButton(
                  key: const Key('expense_delete_button'),
                  tooltip: 'Delete expense',
                  onPressed: _isSubmitting ? null : _handleDelete,
                  style: IconButton.styleFrom(
                    backgroundColor: tokens.dangerSurface,
                    foregroundColor: tokens.dangerColor,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!_amountRevealed)
            Semantics(
              button: true,
              label: 'Amount hidden. Tap to reveal and edit.',
              child: InkWell(
                key: const Key('expense_amount_field'),
                borderRadius: BorderRadius.circular(14),
                onTap: _revealAmountField,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Amount (${widget.currency.code})',
                    helperText: 'Tap to reveal and edit amount',
                    helperMaxLines: 2,
                    errorMaxLines: 2,
                    suffixIcon: const Icon(Icons.visibility_off_outlined),
                  ),
                  child: Text(
                    MoneyFormatter.maskedPlaceholder,
                    style: AppTheme.tabularFigures(
                      theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            TextFormField(
              key: const Key('expense_amount_field'),
              controller: _amountController,
              focusNode: _amountFocusNode,
              keyboardType: TextInputType.numberWithOptions(
                decimal: widget.currency == AppCurrency.usd,
              ),
              textInputAction: TextInputAction.next,
              style: AppTheme.tabularFigures(
                theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              decoration: InputDecoration(
                labelText: 'Amount (${widget.currency.code})',
                hintText: widget.currency == AppCurrency.iqd ? '25000' : '12.50',
                prefixText: widget.currency == AppCurrency.usd ? r'$ ' : null,
                suffixText: widget.currency == AppCurrency.iqd ? 'IQD' : null,
                errorMaxLines: 2,
              ),
              validator: (value) => MoneyFormatter.validateExpenseInput(
                value ?? '',
                widget.currency,
              ),
            ),
          const SizedBox(height: 18),
          Text(
            'CATEGORY',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in ExpenseCategory.values)
                _CategoryPill(
                  key: Key('expense_category_${category.name}'),
                  category: category,
                  isSelected: _selectedCategory == category,
                  brightness: brightness,
                  disableAnimations: disableAnimations,
                  onTap: () {
                    if (_selectedCategory != category) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = category);
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'DATE',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            key: const Key('expense_date_button'),
            borderRadius: BorderRadius.circular(14),
            onTap: _isSubmitting ? null : _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
              ),
              child: Text(
                DateFormatter.shortDate(_selectedDate),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('expense_note_field'),
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
            minLines: 1,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Coffee, taxi, groceries...',
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('expense_save_button'),
            onPressed: _isSubmitting ? null : _handleSave,
            child: Text(
              _isEditing ? 'Save changes' : 'Save expense',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    super.key,
    required this.category,
    required this.isSelected,
    required this.brightness,
    required this.disableAnimations,
    required this.onTap,
  });

  final ExpenseCategory category;
  final bool isSelected;
  final Brightness brightness;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);
    final isDark = brightness == Brightness.dark;
    final accent = category.accentColor(brightness);
    final badge = category.badgeColor(brightness);
    final selectedFg = Color.lerp(accent, colors.onSurface, isDark ? 0.0 : 0.34)!;

    return Semantics(
      selected: isSelected,
      button: true,
      label: category.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: isSelected ? badge : tokens.cardGradientTop,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? accent : tokens.cardBorder,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  category.icon,
                  size: 16,
                  color: isSelected ? selectedFg : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isSelected ? selectedFg : colors.onSurface,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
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
