import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/data/settings_repository.dart';
import 'package:pocket_budget/models/app_settings.dart';

/// In-memory [SettingsRepository] used in unit and widget tests.
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({
    AppSettings initial = const AppSettings(),
    bool? hideMoney,
  }) : _settings = hideMoney != null
           ? initial.copyWith(hideMoney: hideMoney)
           : initial;

  AppSettings _settings;

  bool get hideMoney => _settings.hideMoney;

  @override
  Future<AppSettings> loadSettings() async => _settings;

  @override
  Future<void> saveCurrency(AppCurrency currency) async {
    _settings = _settings.copyWith(currency: currency);
  }

  @override
  Future<void> saveMonthlyBudget(int? monthlyBudgetMinor) async {
    _settings = _settings.copyWith(
      monthlyBudgetMinor: monthlyBudgetMinor,
      clearMonthlyBudget: monthlyBudgetMinor == null,
    );
  }

  @override
  Future<void> saveThemeMode(ThemeMode themeMode) async {
    _settings = _settings.copyWith(themeMode: themeMode);
  }

  @override
  Future<void> saveHideMoney(bool hideMoney) async {
    _settings = _settings.copyWith(hideMoney: hideMoney);
  }

  @override
  Future<void> restoreCurrencyAndBudget({
    required AppCurrency? currency,
    required int? monthlyBudgetMinor,
  }) async {
    _settings = AppSettings(
      currency: currency,
      monthlyBudgetMinor: monthlyBudgetMinor,
      themeMode: _settings.themeMode,
      hideMoney: _settings.hideMoney,
    );
  }
}
