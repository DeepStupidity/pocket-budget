import 'package:material_ui/material_ui.dart';

/// Supported currencies for Pocket Budget.
///
/// Money is always stored as a whole integer (`int`) in minor units:
/// - [AppCurrency.iqd]: stored in whole Iraqi dinars (no decimals)
/// - [AppCurrency.usd]: stored in whole US cents ($1.00 = 100)
enum AppCurrency {
  iqd(
    code: 'IQD',
    name: 'Iraqi Dinar',
    symbol: 'IQD',
    decimalDigits: 0,
    exampleAmountMinor: 25000,
    maxExpenseMinor: 1000000000,
    maxBudgetMinor: 100000000000,
  ),
  usd(
    code: 'USD',
    name: 'US Dollar',
    symbol: r'$',
    decimalDigits: 2,
    exampleAmountMinor: 1250,
    maxExpenseMinor: 100000000,
    maxBudgetMinor: 10000000000,
  );

  const AppCurrency({
    required this.code,
    required this.name,
    required this.symbol,
    required this.decimalDigits,
    required this.exampleAmountMinor,
    required this.maxExpenseMinor,
    required this.maxBudgetMinor,
  });

  final String code;
  final String name;
  final String symbol;
  final int decimalDigits;
  final int exampleAmountMinor;
  final int maxExpenseMinor;
  final int maxBudgetMinor;

  static AppCurrency? fromCode(String? code) {
    if (code == null) return null;
    for (final currency in AppCurrency.values) {
      if (currency.code == code) {
        return currency;
      }
    }
    return null;
  }
}

/// Immutable app-wide preferences saved locally on the device.
class AppSettings {
  const AppSettings({
    this.currency,
    this.monthlyBudgetMinor,
    this.themeMode = ThemeMode.system,
    this.hideMoney = false,
  });

  /// Chosen once on first launch; null until the user picks IQD or USD.
  final AppCurrency? currency;

  /// Optional monthly budget stored as a whole number (dinars for IQD, cents for USD).
  final int? monthlyBudgetMinor;

  /// Light, Dark, or System appearance.
  final ThemeMode themeMode;

  /// Whether monetary values across the UI are masked for privacy.
  final bool hideMoney;

  bool get hasSelectedCurrency => currency != null;

  AppSettings copyWith({
    AppCurrency? currency,
    int? monthlyBudgetMinor,
    bool clearMonthlyBudget = false,
    ThemeMode? themeMode,
    bool? hideMoney,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      monthlyBudgetMinor: clearMonthlyBudget
          ? null
          : (monthlyBudgetMinor ?? this.monthlyBudgetMinor),
      themeMode: themeMode ?? this.themeMode,
      hideMoney: hideMoney ?? this.hideMoney,
    );
  }
}
