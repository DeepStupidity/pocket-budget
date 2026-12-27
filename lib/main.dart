import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/expense_repository.dart';
import 'data/settings_repository.dart';
import 'state/expense_controller.dart';
import 'state/settings_controller.dart';

Future<void> _configureOrientations() async {
  final view = PlatformDispatcher.instance.views.firstOrNull;
  final shortestSide = view == null || view.devicePixelRatio <= 0
      ? 0.0
      : view.physicalSize.shortestSide / view.devicePixelRatio;

  if (shortestSide >= 600) {
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  } else {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _configureOrientations();

  final prefs = await SharedPreferences.getInstance();
  final settingsRepository = SharedPreferencesSettingsRepository(prefs);
  final settingsController = SettingsController(repository: settingsRepository);
  await settingsController.load();

  final expenseRepository = SqliteExpenseRepository();
  final expenseController = ExpenseController(repository: expenseRepository);
  await expenseController.load();

  runApp(
    PocketBudgetApp(
      settingsController: settingsController,
      expenseController: expenseController,
    ),
  );
}
