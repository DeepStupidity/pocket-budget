import 'package:material_ui/material_ui.dart';

import 'models/app_settings.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'state/settings_controller.dart';
import 'theme/app_theme.dart';

/// Root widget for Pocket Budget.
///
/// Uses real [Navigator] route replacement with a custom fade transition so
/// [Hero] flies the brand emblem smoothly from [SplashScreen] into the
/// [OnboardingScreen] or [HomeShell] header.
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
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void didUpdateWidget(covariant PocketBudgetApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.showSplash && oldWidget.showSplash) {
      final nav = _navigatorKey.currentState;
      if (nav != null) {
        nav.pushAndRemoveUntil(
          _buildMorphRoute(
            disableAnimations: true,
            builder: (_) => _buildDestination(),
          ),
          (_) => false,
        );
      }
    }
  }

  Widget _buildDestination() {
    if (!widget.settingsController.hasSelectedCurrency) {
      return _OnboardingRouteHost(
        settingsController: widget.settingsController,
      );
    }
    return HomeShell(settingsController: widget.settingsController);
  }

  PageRoute<void> _buildMorphRoute({
    required bool disableAnimations,
    required WidgetBuilder builder,
  }) {
    return PageRouteBuilder<void>(
      transitionDuration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 380),
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (disableAnimations) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Pocket Budget',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.settingsController.themeMode,
          home: widget.showSplash
              ? _SplashRouteHost(
                  duration: widget.splashDuration,
                  onNavigateNext: (splashContext) {
                    final disableAnimations =
                        MediaQuery.maybeDisableAnimationsOf(splashContext) ??
                            false;
                    Navigator.of(splashContext).pushReplacement(
                      _buildMorphRoute(
                        disableAnimations: disableAnimations,
                        builder: (_) => _buildDestination(),
                      ),
                    );
                  },
                )
              : _buildDestination(),
        );
      },
    );
  }
}

class _SplashRouteHost extends StatelessWidget {
  const _SplashRouteHost({
    required this.duration,
    required this.onNavigateNext,
  });

  final Duration duration;
  final void Function(BuildContext context) onNavigateNext;

  @override
  Widget build(BuildContext context) {
    return SplashScreen(
      key: const ValueKey('splash_screen'),
      duration: duration,
      skipDelay: duration <= Duration.zero,
      onFinished: () => onNavigateNext(context),
    );
  }
}

class _OnboardingRouteHost extends StatefulWidget {
  const _OnboardingRouteHost({required this.settingsController});

  final SettingsController settingsController;

  @override
  State<_OnboardingRouteHost> createState() => _OnboardingRouteHostState();
}

class _OnboardingRouteHostState extends State<_OnboardingRouteHost> {
  bool _navigated = false;

  Future<void> _handleConfirmed(AppCurrency currency) async {
    await widget.settingsController.selectCurrency(currency);
    if (!mounted || _navigated) return;
    _navigated = true;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 360),
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) =>
            HomeShell(settingsController: widget.settingsController),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (disableAnimations) return child;
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScreen(
      key: const ValueKey('onboarding_screen'),
      onCurrencyConfirmed: _handleConfirmed,
    );
  }
}
