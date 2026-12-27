import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/state/settings_controller.dart';

import 'fakes/fake_settings_repository.dart';

void main() {
  group('SettingsController', () {
    test('starts without currency on first install and locks once chosen', () async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);

      await controller.load();
      expect(controller.isLoaded, isTrue);
      expect(controller.hasSelectedCurrency, isFalse);
      expect(controller.currency, isNull);

      await controller.selectCurrency(AppCurrency.iqd);
      expect(controller.hasSelectedCurrency, isTrue);
      expect(controller.currency, AppCurrency.iqd);

      // Selecting a second currency must be ignored (one currency per install).
      await controller.selectCurrency(AppCurrency.usd);
      expect(controller.currency, AppCurrency.iqd);

      // Reloading from repository preserves the chosen currency.
      final reloaded = SettingsController(repository: repo);
      await reloaded.load();
      expect(reloaded.currency, AppCurrency.iqd);
    });

    test('stores and clears whole-number monthly budget', () async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);
      await controller.load();

      await controller.setMonthlyBudget(500000);
      expect(controller.monthlyBudgetMinor, 500000);

      await controller.setMonthlyBudget(null);
      expect(controller.monthlyBudgetMinor, isNull);
    });

    test('persists theme mode changes', () async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);
      await controller.load();

      expect(controller.themeMode, ThemeMode.system);
      await controller.setThemeMode(ThemeMode.dark);
      expect(controller.themeMode, ThemeMode.dark);

      final reloaded = SettingsController(repository: repo);
      await reloaded.load();
      expect(reloaded.themeMode, ThemeMode.dark);
    });
  });
}
