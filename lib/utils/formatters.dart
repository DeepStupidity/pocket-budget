import 'package:intl/intl.dart';

import '../models/app_settings.dart';

/// Formats and parses whole-number money values without using floating-point math.
class MoneyFormatter {
  MoneyFormatter._();

  static const String maskedPlaceholder = '••••';

  static final NumberFormat _wholeNumberFormat = NumberFormat.decimalPattern(
    'en_US',
  );
  static final RegExp _iqdPattern = RegExp(r'^\d+$');
  static final RegExp _usdPattern = RegExp(r'^\d+(?:\.\d{0,2})?$');
  static final RegExp _nonZeroDigitPattern = RegExp(r'[1-9]');

  static String _cleanInput(String rawInput, AppCurrency currency) {
    var cleaned = rawInput.trim().replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return '';

    if (currency == AppCurrency.usd && cleaned.startsWith(r'$')) {
      cleaned = cleaned.substring(1);
    } else if (currency == AppCurrency.iqd &&
        cleaned.toUpperCase().endsWith('IQD')) {
      cleaned = cleaned.substring(0, cleaned.length - 3).trim();
    }

    return cleaned;
  }

  static bool _matchesCurrencyPattern(String cleaned, AppCurrency currency) {
    if (cleaned.isEmpty) return false;
    switch (currency) {
      case AppCurrency.iqd:
        return _iqdPattern.hasMatch(cleaned);
      case AppCurrency.usd:
        return _usdPattern.hasMatch(cleaned);
    }
  }

  /// Formats a stored whole-number amount, returning [maskedPlaceholder] when
  /// [hideMoney] is enabled.
  static String formatDisplay(
    int amountMinor,
    AppCurrency currency, {
    bool hideMoney = false,
  }) =>
      hideMoney ? maskedPlaceholder : format(amountMinor, currency);

  /// Formats a stored whole-number amount for display.
  ///
  /// - IQD (`25000`) -> `25,000 IQD`
  /// - USD (`1250`)  -> `$12.50`
  static String format(int amountMinor, AppCurrency currency) {
    final isNegative = amountMinor < 0;
    final absAmount = amountMinor.abs();
    final sign = isNegative ? '-' : '';

    switch (currency) {
      case AppCurrency.iqd:
        return '$sign${_wholeNumberFormat.format(absAmount)} IQD';
      case AppCurrency.usd:
        final dollars = absAmount ~/ 100;
        final cents = (absAmount % 100).toString().padLeft(2, '0');
        return '$sign\$${_wholeNumberFormat.format(dollars)}.$cents';
    }
  }

  /// Formats a stored whole-number amount for pre-filling a text field.
  ///
  /// - IQD (`25000`) -> `25000`
  /// - USD (`1250`)  -> `12.50`
  static String formatForInput(int amountMinor, AppCurrency currency) {
    final absAmount = amountMinor.abs();
    switch (currency) {
      case AppCurrency.iqd:
        return '$absAmount';
      case AppCurrency.usd:
        final dollars = absAmount ~/ 100;
        final cents = (absAmount % 100).toString().padLeft(2, '0');
        return '$dollars.$cents';
    }
  }

  /// Parses user-entered text into a positive whole-number amount in minor units.
  ///
  /// Returns `null` if the input is empty, invalid, negative, zero, overflows
  /// 64-bit signed integers, or has invalid decimal places for the selected
  /// currency.
  static int? parseToMinor(String rawInput, AppCurrency currency) {
    final cleaned = _cleanInput(rawInput, currency);
    if (!_matchesCurrencyPattern(cleaned, currency)) return null;

    switch (currency) {
      case AppCurrency.iqd:
        final dinars = int.tryParse(cleaned);
        if (dinars == null || dinars <= 0) return null;
        return dinars;

      case AppCurrency.usd:
        final parts = cleaned.split('.');
        final dollars = int.tryParse(parts[0]);
        if (dollars == null) return null;
        final centsPart = parts.length == 2 ? parts[1].padRight(2, '0') : '00';
        final cents = int.tryParse(centsPart);
        if (cents == null) return null;
        if (dollars > (0x7FFFFFFFFFFFFFFF - cents) ~/ 100) return null;
        final totalCents = dollars * 100 + cents;
        if (totalCents <= 0) return null;
        return totalCents;
    }
  }

  /// Returns whether [amountMinor] is a positive amount within the per-expense
  /// maximum for [currency].
  static bool isWithinExpenseCap(int amountMinor, AppCurrency currency) =>
      amountMinor > 0 && amountMinor <= currency.maxExpenseMinor;

  /// User-facing validation error when an amount exceeds [AppCurrency.maxExpenseMinor].
  static String maxExpenseError(AppCurrency currency) =>
      'Maximum amount is ${format(currency.maxExpenseMinor, currency)}';

  /// User-facing validation error when an amount is empty, zero, or malformed.
  static String invalidExpenseError(AppCurrency currency) {
    switch (currency) {
      case AppCurrency.iqd:
        return 'Enter a valid whole-dinar amount';
      case AppCurrency.usd:
        return 'Enter a valid amount (e.g. 12.50)';
    }
  }

  /// Validates user-entered expense input against syntax and the per-expense
  /// maximum cap for [currency].
  static String? validateExpenseInput(String rawInput, AppCurrency currency) =>
      _validateAmountInput(
        rawInput,
        currency,
        maxMinor: currency.maxExpenseMinor,
        maxErrorBuilder: maxExpenseError,
      );

  /// Parses [rawInput] into minor units iff [validateExpenseInput] succeeds.
  static int? parseValidExpenseMinor(String rawInput, AppCurrency currency) {
    if (validateExpenseInput(rawInput, currency) != null) {
      return null;
    }
    return parseToMinor(rawInput, currency);
  }

  /// Returns whether [amountMinor] is a positive amount within the monthly
  /// budget maximum for [currency].
  static bool isWithinBudgetCap(int amountMinor, AppCurrency currency) =>
      amountMinor > 0 && amountMinor <= currency.maxBudgetMinor;

  /// User-facing validation error when a budget exceeds
  /// [AppCurrency.maxBudgetMinor].
  static String maxBudgetError(AppCurrency currency) =>
      'Maximum budget is ${format(currency.maxBudgetMinor, currency)}';

  /// Validates user-entered monthly budget input against syntax and the
  /// monthly budget maximum cap for [currency].
  static String? validateBudgetInput(String rawInput, AppCurrency currency) =>
      _validateAmountInput(
        rawInput,
        currency,
        maxMinor: currency.maxBudgetMinor,
        maxErrorBuilder: maxBudgetError,
      );

  /// Parses [rawInput] into minor units iff [validateBudgetInput] succeeds.
  static int? parseValidBudgetMinor(String rawInput, AppCurrency currency) {
    if (validateBudgetInput(rawInput, currency) != null) {
      return null;
    }
    return parseToMinor(rawInput, currency);
  }

  static String? _validateAmountInput(
    String rawInput,
    AppCurrency currency, {
    required int maxMinor,
    required String Function(AppCurrency) maxErrorBuilder,
  }) {
    final cleaned = _cleanInput(rawInput, currency);
    if (!_matchesCurrencyPattern(cleaned, currency)) {
      return invalidExpenseError(currency);
    }

    final parsed = parseToMinor(rawInput, currency);
    if (parsed == null) {
      return _nonZeroDigitPattern.hasMatch(cleaned)
          ? maxErrorBuilder(currency)
          : invalidExpenseError(currency);
    }
    if (parsed > maxMinor) {
      return maxErrorBuilder(currency);
    }
    return null;
  }
}

/// Formats dates consistently across the app.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _shortDate = DateFormat('MMM d, y');
  static final DateFormat _monthYear = DateFormat('MMMM y');

  static String shortDate(DateTime date) => _shortDate.format(date);
  static String monthYear(DateTime date) => _monthYear.format(date);
}
