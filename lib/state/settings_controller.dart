import 'package:material_ui/material_ui.dart';

import '../data/settings_repository.dart';
import '../models/app_settings.dart';

/// Manages app settings state (currency, monthly budget, and light/dark theme).
class SettingsController extends ChangeNotifier {
  SettingsController({required this._repository});

  final SettingsRepository _repository;

  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;

  AppSettings get settings => _settings;
  bool get isLoaded => _isLoaded;
  bool get hasSelectedCurrency => _settings.hasSelectedCurrency;
  AppCurrency? get currency => _settings.currency;
  int? get monthlyBudgetMinor => _settings.monthlyBudgetMinor;
  ThemeMode get themeMode => _settings.themeMode;
  bool get hideMoney => _settings.hideMoney;

  Future<void> load() async {
    _settings = await _repository.loadSettings();
    _isLoaded = true;
    notifyListeners();
  }

  /// Sets the app's currency once per install.
  ///
  /// If a currency has already been selected, this is a no-op because Pocket
  /// Budget uses one fixed currency per install with no conversion.
  Future<void> selectCurrency(AppCurrency currency) async {
    if (_settings.currency != null) return;
    await _repository.saveCurrency(currency);
    _settings = _settings.copyWith(currency: currency);
    notifyListeners();
  }

  Future<void> setMonthlyBudget(int? monthlyBudgetMinor) async {
    final normalized =
        (monthlyBudgetMinor != null && monthlyBudgetMinor > 0)
        ? monthlyBudgetMinor
        : null;
    await _repository.saveMonthlyBudget(normalized);
    _settings = _settings.copyWith(
      monthlyBudgetMinor: normalized,
      clearMonthlyBudget: normalized == null,
    );
    notifyListeners();
  }

  Future<void> clearMonthlyBudget() => setMonthlyBudget(null);

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_settings.themeMode == mode) return;
    await _repository.saveThemeMode(mode);
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
  }

  Future<void> setHideMoney(bool hideMoney) async {
    if (_settings.hideMoney == hideMoney) return;
    await _repository.saveHideMoney(hideMoney);
    _settings = _settings.copyWith(hideMoney: hideMoney);
    notifyListeners();
  }

  Future<void> toggleHideMoney() => setHideMoney(!_settings.hideMoney);
}
