import 'package:intl/intl.dart';

import '../models/app_settings.dart';

/// Formats and parses whole-number money values without using floating-point math.
class MoneyFormatter {
  MoneyFormatter._();

  static const String maskedPlaceholder = '••••';

  static final NumberFormat _wholeNumberFormat = NumberFormat.decimalPattern(
    'en_US',
  );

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
  /// Returns `null` if the input is empty, invalid, negative, zero, or has
  /// invalid decimal places for the selected currency.
  static int? parseToMinor(String rawInput, AppCurrency currency) {
    var cleaned = rawInput.trim().replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;

    if (currency == AppCurrency.usd && cleaned.startsWith(r'$')) {
      cleaned = cleaned.substring(1);
    } else if (currency == AppCurrency.iqd &&
        cleaned.toUpperCase().endsWith('IQD')) {
      cleaned = cleaned.substring(0, cleaned.length - 3).trim();
    }

    if (cleaned.isEmpty) return null;

    switch (currency) {
      case AppCurrency.iqd:
        if (!RegExp(r'^\d+$').hasMatch(cleaned)) {
          return null;
        }
        final dinars = int.tryParse(cleaned);
        if (dinars == null || dinars <= 0) return null;
        return dinars;

      case AppCurrency.usd:
        if (!RegExp(r'^\d+(?:\.\d{0,2})?$').hasMatch(cleaned)) {
          return null;
        }
        final parts = cleaned.split('.');
        final dollars = int.tryParse(parts[0]);
        if (dollars == null) return null;
        final centsPart = parts.length == 2 ? parts[1].padRight(2, '0') : '00';
        final cents = int.tryParse(centsPart);
        if (cents == null) return null;
        final totalCents = dollars * 100 + cents;
        if (totalCents <= 0) return null;
        return totalCents;
    }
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
