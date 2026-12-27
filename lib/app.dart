import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'state/settings_controller.dart';
import 'theme/app_theme.dart';

/// Root widget for Pocket Budget.
class PocketBudgetApp extends StatefulWidget {
  const PocketBudgetApp({
    super.key,
    required this.settingsController,
    this.showSplash = true,
    this.splashDuration = const Duration(milliseconds: 1100),
  });

  final SettingsController settingsController;
  final bool showSplash;
  final Duration splashDuration;

  @override
  State<PocketBudgetApp> createState() => _PocketBudgetAppState();
}

class _PocketBudgetAppState extends State<PocketBudgetApp> {
  late bool _showingSplash;

  @override
  void initState() {
    super.initState();
    _showingSplash = widget.showSplash;
  }

  @override
  void didUpdateWidget(covariant PocketBudgetApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.showSplash && _showingSplash) {
      _showingSplash = false;
    } else if (widget.showSplash && !oldWidget.showSplash) {
      _showingSplash = true;
    }
  }

  void _handleSplashFinished() {
    if (!mounted || !_showingSplash) return;
    setState(() => _showingSplash = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Pocket Budget',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.settingsController.themeMode,
          home: Builder(
            builder: (context) {
              final disableAnimations =
                  MediaQuery.maybeDisableAnimationsOf(context) ?? false;

              final Widget activeScreen;
              if (_showingSplash) {
                activeScreen = SplashScreen(
                  key: const ValueKey('splash_screen'),
                  duration: widget.splashDuration,
                  skipDelay: widget.splashDuration <= Duration.zero,
                  onFinished: _handleSplashFinished,
                );
              } else if (!widget.settingsController.hasSelectedCurrency) {
                activeScreen = OnboardingScreen(
                  key: const ValueKey('onboarding_screen'),
                  onCurrencyConfirmed: widget.settingsController.selectCurrency,
                );
              } else {
                activeScreen = HomeShell(
                  key: const ValueKey('home_shell'),
                  settingsController: widget.settingsController,
                );
              }

              return AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: activeScreen,
              );
            },
          ),
        );
      },
    );
  }
}
