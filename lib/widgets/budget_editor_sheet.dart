import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../state/settings_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Opens the adaptive Monthly Budget editor: a rounded Material 3 modal bottom
/// sheet on phones (`width < 600`) and a centered constrained dialog on tablets
/// (`width >= 600`).
Future<void> showBudgetEditor(
  BuildContext context, {
  required AppCurrency currency,
  required SettingsController settingsController,
}) {
  final isTablet = MediaQuery.sizeOf(context).width >= 600;

  if (isTablet) {
    return showDialog<void>(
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
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: BudgetEditorContent(
                currency: currency,
                settingsController: settingsController,
              ),
            ),
          ),
        );
      },
    );
  }

  return showModalBottomSheet<void>(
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
          child: BudgetEditorContent(
            currency: currency,
            settingsController: settingsController,
          ),
        ),
      );
    },
  );
}

/// Reusable Material 3 form body for setting, updating, or clearing the monthly
/// budget with whole-number validation and Privacy Eye protection.
class BudgetEditorContent extends StatefulWidget {
  const BudgetEditorContent({
    super.key,
    required this.currency,
    required this.settingsController,
  });

  final AppCurrency currency;
  final SettingsController settingsController;

  @override
  State<BudgetEditorContent> createState() => _BudgetEditorContentState();
}

class _BudgetEditorContentState extends State<BudgetEditorContent> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final FocusNode _amountFocusNode;

  late bool _amountRevealed;
  bool _isSubmitting = false;

  int? get _initialBudgetMinor {
    final value = widget.settingsController.monthlyBudgetMinor;
    return (value != null && value > 0) ? value : null;
  }

  bool get _hasActiveBudget => _initialBudgetMinor != null;

  @override
  void initState() {
    super.initState();
    final initial = _initialBudgetMinor;
    _amountRevealed = initial == null || !widget.settingsController.hideMoney;
    _amountController = TextEditingController(
      text: (initial != null && _amountRevealed)
          ? MoneyFormatter.formatForInput(initial, widget.currency)
          : '',
    );
    _amountFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  void _revealAmountField() {
    final initial = _initialBudgetMinor;
    if (_amountRevealed || initial == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _amountRevealed = true;
      _amountController.text = MoneyFormatter.formatForInput(
        initial,
        widget.currency,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _amountFocusNode.requestFocus();
      }
    });
  }

  Future<void> _handleSave() async {
    if (_isSubmitting) return;
    if (_amountRevealed && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final int budgetMinor;
    if (!_amountRevealed && _initialBudgetMinor != null) {
      budgetMinor = _initialBudgetMinor!;
    } else {
      final parsed = MoneyFormatter.parseValidBudgetMinor(
        _amountController.text,
        widget.currency,
      );
      if (parsed == null) return;
      budgetMinor = parsed;
    }

    setState(() => _isSubmitting = true);
    try {
      await widget.settingsController.setMonthlyBudget(budgetMinor);
      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleClear() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.settingsController.clearMonthlyBudget();
      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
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

    return Form(
      key: _formKey,
      child: Column(
        key: const Key('budget_editor_content'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _hasActiveBudget ? 'Edit Monthly Budget' : 'Set Monthly Budget',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Receive instant warnings when spending reaches 80% and 100% of your monthly limit.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          if (!_amountRevealed)
            Semantics(
              button: true,
              label: 'Monthly budget hidden. Tap to reveal and edit.',
              child: InkWell(
                key: const Key('budget_amount_field'),
                borderRadius: BorderRadius.circular(14),
                onTap: _revealAmountField,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Monthly budget (${widget.currency.code})',
                    helperText: 'Tap to reveal and edit budget',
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
              key: const Key('budget_amount_field'),
              controller: _amountController,
              focusNode: _amountFocusNode,
              keyboardType: TextInputType.numberWithOptions(
                decimal: widget.currency == AppCurrency.usd,
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleSave(),
              style: AppTheme.tabularFigures(
                theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              decoration: InputDecoration(
                labelText: 'Monthly budget (${widget.currency.code})',
                hintText: widget.currency == AppCurrency.iqd
                    ? '500000'
                    : '500.00',
                prefixText: widget.currency == AppCurrency.usd ? r'$ ' : null,
                suffixText: widget.currency == AppCurrency.iqd ? 'IQD' : null,
                errorMaxLines: 2,
              ),
              validator: (value) => MoneyFormatter.validateBudgetInput(
                value ?? '',
                widget.currency,
              ),
            ),
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('save_budget_button'),
            onPressed: _isSubmitting ? null : _handleSave,
            child: const Text(
              'Save budget',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (_hasActiveBudget) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('clear_budget_button'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: tokens.dangerColor,
                side: BorderSide(
                  color: tokens.dangerColor.withValues(alpha: 0.45),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSubmitting ? null : _handleClear,
              child: const Text(
                'Remove budget',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
