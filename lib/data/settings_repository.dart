import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Abstraction for reading and saving app settings so business logic can be
/// unit-tested with an in-memory fake.
abstract class SettingsRepository {
  Future<AppSettings> loadSettings();
  Future<void> saveCurrency(AppCurrency currency);
  Future<void> saveMonthlyBudget(int? monthlyBudgetMinor);
  Future<void> saveThemeMode(ThemeMode themeMode);
  Future<void> saveHideMoney(bool hideMoney);
  Future<void> restoreCurrencyAndBudget({
    required AppCurrency? currency,
    required int? monthlyBudgetMinor,
  });
}

/// Offline settings storage backed by [SharedPreferences].
class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  static const _currencyKey = 'currency_code';
  static const _monthlyBudgetKey = 'monthly_budget_minor';
  static const _themeModeKey = 'theme_mode';
  static const _hideMoneyKey = 'hide_money';

  final SharedPreferences _prefs;

  @override
  Future<AppSettings> loadSettings() async {
    final currency = AppCurrency.fromCode(_prefs.getString(_currencyKey));
    final budget = _prefs.getInt(_monthlyBudgetKey);
    final themeMode = _parseThemeMode(_prefs.getString(_themeModeKey));
    final hideMoney = _prefs.getBool(_hideMoneyKey) ?? false;

    return AppSettings(
      currency: currency,
      monthlyBudgetMinor: budget,
      themeMode: themeMode,
      hideMoney: hideMoney,
    );
  }

  @override
  Future<void> saveCurrency(AppCurrency currency) async {
    await _prefs.setString(_currencyKey, currency.code);
  }

  @override
  Future<void> saveMonthlyBudget(int? monthlyBudgetMinor) async {
    if (monthlyBudgetMinor == null) {
      await _prefs.remove(_monthlyBudgetKey);
    } else {
      await _prefs.setInt(_monthlyBudgetKey, monthlyBudgetMinor);
    }
  }

  @override
  Future<void> saveThemeMode(ThemeMode themeMode) async {
    await _prefs.setString(_themeModeKey, themeMode.name);
  }

  @override
  Future<void> saveHideMoney(bool hideMoney) async {
    await _prefs.setBool(_hideMoneyKey, hideMoney);
  }

  @override
  Future<void> restoreCurrencyAndBudget({
    required AppCurrency? currency,
    required int? monthlyBudgetMinor,
  }) async {
    if (currency == null) {
      await _prefs.remove(_currencyKey);
    } else {
      await _prefs.setString(_currencyKey, currency.code);
    }
    if (monthlyBudgetMinor == null) {
      await _prefs.remove(_monthlyBudgetKey);
    } else {
      await _prefs.setInt(_monthlyBudgetKey, monthlyBudgetMinor);
    }
  }

  ThemeMode _parseThemeMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
