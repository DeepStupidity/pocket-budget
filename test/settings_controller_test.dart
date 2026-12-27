import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/data/settings_repository.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

    test('hideMoney defaults to false, toggles, and persists across reloads', () async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);
      await controller.load();

      expect(controller.hideMoney, isFalse);

      var notifications = 0;
      controller.addListener(() => notifications++);

      // Setting the same value is a no-op.
      await controller.setHideMoney(false);
      expect(notifications, 0);

      await controller.toggleHideMoney();
      expect(controller.hideMoney, isTrue);
      expect(notifications, 1);

      final reloaded = SettingsController(repository: repo);
      await reloaded.load();
      expect(reloaded.hideMoney, isTrue);

      await reloaded.setHideMoney(false);
      expect(reloaded.hideMoney, isFalse);

      final reloadedAgain = SettingsController(repository: repo);
      await reloadedAgain.load();
      expect(reloadedAgain.hideMoney, isFalse);
    });

    test('persists hide_money in SharedPreferencesSettingsRepository across reloads', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'hide_money': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesSettingsRepository(prefs);

      final controller = SettingsController(repository: repo);
      await controller.load();
      expect(controller.hideMoney, isTrue);

      await controller.toggleHideMoney();
      expect(controller.hideMoney, isFalse);
      expect(prefs.getBool('hide_money'), isFalse);

      await controller.setHideMoney(true);
      expect(prefs.getBool('hide_money'), isTrue);

      final reloaded = SettingsController(
        repository: SharedPreferencesSettingsRepository(prefs),
      );
      await reloaded.load();
      expect(reloaded.hideMoney, isTrue);
    });
  });
}
