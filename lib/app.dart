import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state/settings_controller.dart';
import 'theme/app_theme.dart';

/// Root widget for Pocket Budget.
class PocketBudgetApp extends StatelessWidget {
  const PocketBudgetApp({
    super.key,
    required this.settingsController,
  });

  final SettingsController settingsController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Pocket Budget',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settingsController.themeMode,
          home: settingsController.hasSelectedCurrency
              ? HomeShell(settingsController: settingsController)
              : OnboardingScreen(
                  onCurrencyConfirmed: settingsController.selectCurrency,
                ),
        );
      },
    );
  }
}
