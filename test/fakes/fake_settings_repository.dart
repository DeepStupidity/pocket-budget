import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/data/settings_repository.dart';
import 'package:pocket_budget/models/app_settings.dart';

/// In-memory [SettingsRepository] used in unit and widget tests.
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({AppSettings initial = const AppSettings()})
    : _settings = initial;

  AppSettings _settings;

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
}
