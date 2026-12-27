import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/settings_repository.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsRepository = SharedPreferencesSettingsRepository(prefs);
  final settingsController = SettingsController(repository: settingsRepository);
  await settingsController.load();

  runApp(PocketBudgetApp(settingsController: settingsController));
}
