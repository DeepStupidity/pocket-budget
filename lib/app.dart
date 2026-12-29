import 'package:material_ui/material_ui.dart';

import 'data/backup_file_gateway.dart';
import 'data/backup_service.dart';
import 'data/expense_repository.dart';
import 'models/app_settings.dart';
import 'models/expense.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'state/expense_controller.dart';
import 'state/settings_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/backup_dialogs.dart';

/// Root widget for Pocket Budget.
///
/// Uses real [Navigator] route replacement with a custom fade transition so
/// [Hero] flies the brand emblem smoothly from [SplashScreen] into the
/// [OnboardingScreen] or [HomeShell] header.
class PocketBudgetApp extends StatefulWidget {
  const PocketBudgetApp({
    super.key,
    required this.settingsController,
    this.expenseController,
    this.backupFileGateway,
    this.showSplash = true,
    this.splashDuration,
  });

  final SettingsController settingsController;
  final ExpenseController? expenseController;
  final BackupFileGateway? backupFileGateway;
  final bool showSplash;
  final Duration? splashDuration;

  @override
  State<PocketBudgetApp> createState() => _PocketBudgetAppState();
}

class _PocketBudgetAppState extends State<PocketBudgetApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  ExpenseController? _fallbackExpenseController;

  ExpenseController get _effectiveExpenseController =>
      widget.expenseController ?? _fallbackExpenseController!;

  Duration get _effectiveSplashDuration {
    if (widget.splashDuration != null) {
      return widget.splashDuration!;
    }
    return widget.settingsController.hasSelectedCurrency
        ? const Duration(milliseconds: 1200)
        : const Duration(milliseconds: 2500);
  }

  @override
  void initState() {
    super.initState();
    if (widget.expenseController == null) {
      _fallbackExpenseController = ExpenseController(
        repository: _InMemoryExpenseRepository(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant PocketBudgetApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expenseController != null && _fallbackExpenseController != null) {
      _fallbackExpenseController!.dispose();
      _fallbackExpenseController = null;
    } else if (widget.expenseController == null &&
        _fallbackExpenseController == null) {
      _fallbackExpenseController = ExpenseController(
        repository: _InMemoryExpenseRepository(),
      );
    }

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

  @override
  void dispose() {
    _fallbackExpenseController?.dispose();
    super.dispose();
  }

  Widget _buildDestination() {
    if (!widget.settingsController.hasSelectedCurrency) {
      return _OnboardingRouteHost(
        settingsController: widget.settingsController,
        expenseController: _effectiveExpenseController,
        backupFileGateway: widget.backupFileGateway,
      );
    }
    return HomeShell(
      settingsController: widget.settingsController,
      expenseController: _effectiveExpenseController,
      backupFileGateway: widget.backupFileGateway,
    );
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
                  duration: _effectiveSplashDuration,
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
  const _OnboardingRouteHost({
    required this.settingsController,
    required this.expenseController,
    this.backupFileGateway,
  });

  final SettingsController settingsController;
  final ExpenseController expenseController;
  final BackupFileGateway? backupFileGateway;

  @override
  State<_OnboardingRouteHost> createState() => _OnboardingRouteHostState();
}

class _OnboardingRouteHostState extends State<_OnboardingRouteHost> {
  bool _navigated = false;

  Future<void> _navigateToHomeShell() async {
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
        pageBuilder: (context, animation, secondaryAnimation) => HomeShell(
          settingsController: widget.settingsController,
          expenseController: widget.expenseController,
          backupFileGateway: widget.backupFileGateway,
        ),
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

  Future<void> _handleConfirmed(AppCurrency currency) async {
    await widget.settingsController.selectCurrency(currency);
    await _navigateToHomeShell();
  }

  Future<void> _handleRestoreBackup() async {
    final service = BackupService(
      expenseController: widget.expenseController,
      settingsController: widget.settingsController,
      fileGateway: widget.backupFileGateway,
    );
    final restored = await runImportBackupFlow(
      context,
      backupService: service,
      hideMoney: widget.settingsController.hideMoney,
      isFreshInstall: true,
    );
    if (restored) {
      await _navigateToHomeShell();
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScreen(
      key: const ValueKey('onboarding_screen'),
      onCurrencyConfirmed: _handleConfirmed,
      onRestoreBackup: _handleRestoreBackup,
    );
  }
}

class _InMemoryExpenseRepository implements ExpenseRepository {
  final List<Expense> _items = <Expense>[];
  int _nextId = 1;

  @override
  Future<List<Expense>> getAll() async => List<Expense>.from(_items);

  @override
  Future<Expense> insert(Expense expense) async {
    final assignedId = expense.id ?? _nextId++;
    if (assignedId >= _nextId) {
      _nextId = assignedId + 1;
    }
    final saved = expense.copyWith(id: assignedId);
    _items.removeWhere((e) => e.id == assignedId);
    _items.add(saved);
    return saved;
  }

  @override
  Future<void> update(Expense expense) async {
    final index = _items.indexWhere((e) => e.id == expense.id);
    if (index >= 0) {
      _items[index] = expense;
    }
  }

  @override
  Future<void> delete(int id) async {
    _items.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<Expense>> replaceAll(List<Expense> expenses) async {
    final snapshot = List<Expense>.from(_items);
    final previousNextId = _nextId;
    try {
      _items.clear();
      final saved = <Expense>[];
      for (final expense in expenses) {
        saved.add(await insert(expense));
      }
      return saved;
    } catch (_) {
      _items
        ..clear()
        ..addAll(snapshot);
      _nextId = previousNextId;
      rethrow;
    }
  }
}
