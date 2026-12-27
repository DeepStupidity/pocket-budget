import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/screens/chart_screen.dart';
import 'package:pocket_budget/screens/expense_form_sheet.dart';
import 'package:pocket_budget/screens/home_screen.dart';
import 'package:pocket_budget/screens/home_shell.dart';
import 'package:pocket_budget/screens/onboarding_screen.dart';
import 'package:pocket_budget/screens/settings_screen.dart';
import 'package:pocket_budget/screens/splash_screen.dart';
import 'package:pocket_budget/state/expense_controller.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:pocket_budget/theme/app_theme.dart';
import 'package:pocket_budget/widgets/budget_banner.dart';
import 'package:pocket_budget/widgets/floating_nav_bar.dart';
import 'package:pocket_budget/widgets/glow_card.dart';

import 'fakes/fake_expense_repository.dart';
import 'fakes/fake_settings_repository.dart';

Future<({
  SettingsController settingsController,
  ExpenseController expenseController,
})> _createControllers({
  required AppCurrency currency,
  required ThemeMode themeMode,
  required DateTime fixedNow,
  int? monthlyBudgetMinor,
  List<Expense> expenses = const <Expense>[],
}) async {
  final settingsController = SettingsController(
    repository: FakeSettingsRepository(
      initial: AppSettings(
        currency: currency,
        themeMode: themeMode,
        monthlyBudgetMinor: monthlyBudgetMinor,
      ),
    ),
  );
  await settingsController.load();

  final expenseController = ExpenseController(
    repository: FakeExpenseRepository(initialExpenses: expenses),
    now: () => fixedNow,
  );
  await expenseController.load();

  return (
    settingsController: settingsController,
    expenseController: expenseController,
  );
}

List<Expense> _largeSampleExpenses(AppCurrency currency, DateTime date) {
  if (currency == AppCurrency.iqd) {
    return <Expense>[
      Expense(
        id: 1,
        amountMinor: 1000000000,
        category: ExpenseCategory.bills,
        date: date,
        note: 'Annual commercial lease installment and utilities',
      ),
      Expense(
        id: 2,
        amountMinor: 250000000,
        category: ExpenseCategory.food,
        date: date.subtract(const Duration(hours: 2)),
        note: 'Catering & team groceries',
      ),
    ];
  }
  return <Expense>[
    Expense(
      id: 1,
      amountMinor: 100000000,
      category: ExpenseCategory.bills,
      date: date,
      note: 'Annual commercial lease installment and utilities',
    ),
    Expense(
      id: 2,
      amountMinor: 25000000,
      category: ExpenseCategory.food,
      date: date.subtract(const Duration(hours: 2)),
      note: 'Catering & team groceries',
    ),
  ];
}

Widget _buildTestApp({
  required Size size,
  required ThemeMode themeMode,
  required Widget home,
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: home,
    ),
  );
}

void main() {
  final fixedNow = DateTime(2026, 4, 15, 12, 0);

  group('Adaptive shell & single/two-column layouts across viewports', () {
    final phoneCases = <({
      String label,
      Size size,
      ThemeMode themeMode,
      AppCurrency currency,
      bool populated,
      double textScale,
    })>[
      for (final viewport in [
        (label: 'phone 390x844', size: const Size(390, 844), textScale: 1.0),
        (label: 'compact phone 320x480', size: const Size(320, 480), textScale: 1.0),
        (label: 'narrow split 500x700', size: const Size(500, 700), textScale: 1.0),
      ])
        for (final themeMode in [ThemeMode.light, ThemeMode.dark])
          for (final populated in [true, false])
            (
              label: viewport.label,
              size: viewport.size,
              themeMode: themeMode,
              currency: themeMode == ThemeMode.light
                  ? AppCurrency.iqd
                  : AppCurrency.usd,
              populated: populated,
              textScale: viewport.textScale,
            ),
    ];

    for (final c in phoneCases) {
      testWidgets(
        '${c.label} renders single-column FloatingNavBar shell (${c.themeMode.name}, ${c.populated ? "populated" : "empty"}) with zero overflow',
        (tester) async {
          tester.view.physicalSize = c.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final budgetMinor = c.populated
              ? (c.currency == AppCurrency.iqd ? 1500000000 : 150000000)
              : null;
          final ctrls = await _createControllers(
            currency: c.currency,
            themeMode: c.themeMode,
            fixedNow: fixedNow,
            monthlyBudgetMinor: budgetMinor,
            expenses: c.populated
                ? _largeSampleExpenses(c.currency, fixedNow)
                : const <Expense>[],
          );

          await tester.pumpWidget(
            _buildTestApp(
              size: c.size,
              themeMode: c.themeMode,
              textScale: c.textScale,
              home: HomeShell(
                settingsController: ctrls.settingsController,
                expenseController: ctrls.expenseController,
                clock: () => fixedNow,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(FloatingNavBar), findsOneWidget);
          expect(
            find.byKey(const Key('home_shell_page_view')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('add_expense_fab')), findsOneWidget);
          expect(
            find.byKey(const Key('adaptive_navigation_rail')),
            findsNothing,
          );
          expect(find.byKey(const Key('home_header_emblem')), findsOneWidget);

          // Single-column Home: GlowCard and BudgetBanner sit above list/empty card.
          final heroRect = tester.getRect(find.byType(GlowCard));
          final bannerRect = tester.getRect(find.byType(BudgetBanner));
          expect(heroRect.bottom, lessThanOrEqualTo(bannerRect.top + 1));

          if (c.populated) {
            final tileFinder = find.byKey(const Key('expense_item_1'));
            await tester.ensureVisible(tileFinder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final tileRect = tester.getRect(tileFinder);
            expect(heroRect.left, lessThan(tileRect.right));
            expect(tileRect.left, lessThan(heroRect.right));
            if (find.byType(BudgetBanner).evaluate().isNotEmpty) {
              expect(
                tester.getRect(find.byType(BudgetBanner)).bottom,
                lessThanOrEqualTo(tileRect.top + 1),
              );
            }
          } else {
            final emptyArt = find.byKey(const Key('empty_expenses_artwork'));
            await tester.ensureVisible(emptyArt);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final artRect = tester.getRect(emptyArt);
            expect(heroRect.left, lessThan(artRect.right));
            expect(artRect.left, lessThan(heroRect.right));
            if (find.byType(BudgetBanner).evaluate().isNotEmpty) {
              expect(
                tester.getRect(find.byType(BudgetBanner)).top,
                lessThan(artRect.top),
              );
            }
          }

          // Switch to Chart tab -> single-column Chart with zero overflow.
          await tester.tap(find.byKey(const Key('nav_tab_1')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(ChartScreen), findsOneWidget);

          if (c.populated) {
            final initialDonutRect = tester.getRect(
              find.byKey(const Key('chart_donut_card')),
            );
            final billsRow = find.byKey(const Key('chart_category_row_bills'));
            await tester.ensureVisible(billsRow);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final billsRect = tester.getRect(billsRow);
            expect(initialDonutRect.left, lessThan(billsRect.right));
            expect(billsRect.left, lessThan(initialDonutRect.right));
            if (find.byKey(const Key('chart_donut_card')).evaluate().isNotEmpty) {
              expect(
                tester.getRect(find.byKey(const Key('chart_donut_card'))).bottom,
                lessThanOrEqualTo(billsRect.top + 1),
              );
            }
          } else {
            expect(
              find.byKey(const Key('empty_chart_artwork')),
              findsOneWidget,
            );
          }

          // Switch to Settings tab -> single-column Settings with zero overflow.
          await tester.tap(find.byKey(const Key('nav_tab_2')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(SettingsScreen), findsOneWidget);

          final budgetCardRect = tester.getRect(
            find.byKey(const Key('settings_monthly_budget_card')),
          );
          final currencyCardRect = tester.getRect(
            find.byKey(const Key('settings_currency_card')),
          );
          expect(
            currencyCardRect.top,
            greaterThanOrEqualTo(budgetCardRect.bottom),
          );
        },
      );
    }

    testWidgets(
      '320x480 at 1.3x text scale renders Settings SegmentedButton without overflow',
      (tester) async {
        const size = Size(320, 480);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final ctrls = await _createControllers(
          currency: AppCurrency.usd,
          themeMode: ThemeMode.light,
          fixedNow: fixedNow,
        );

        await tester.pumpWidget(
          _buildTestApp(
            size: size,
            themeMode: ThemeMode.light,
            textScale: 1.3,
            home: HomeShell(
              settingsController: ctrls.settingsController,
              expenseController: ctrls.expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_tab_2')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_appearance_card')),
          40,
          scrollable: find.descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.ensureVisible(
          find.byKey(const Key('settings_appearance_card')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(ctrls.settingsController.themeMode, ThemeMode.dark);
      },
    );

    final tabletCases = <({
      String label,
      Size size,
      bool expectExtended,
      ThemeMode themeMode,
      AppCurrency currency,
      bool populated,
      double textScale,
    })>[
      for (final viewport in [
        (
          label: 'wide split 600x700',
          size: const Size(600, 700),
          expectExtended: false,
          textScale: 1.0,
        ),
        (
          label: 'wide split 600x700 (1.3x)',
          size: const Size(600, 700),
          expectExtended: false,
          textScale: 1.3,
        ),
        (
          label: 'tablet portrait 840x1024',
          size: const Size(840, 1024),
          expectExtended: false,
          textScale: 1.0,
        ),
        (
          label: 'tablet landscape 1024x768',
          size: const Size(1024, 768),
          expectExtended: true,
          textScale: 1.0,
        ),
      ])
        for (final themeMode in [ThemeMode.light, ThemeMode.dark])
          for (final populated in [true, false])
            (
              label: viewport.label,
              size: viewport.size,
              expectExtended: viewport.expectExtended,
              themeMode: themeMode,
              currency: themeMode == ThemeMode.light
                  ? AppCurrency.iqd
                  : AppCurrency.usd,
              populated: populated,
              textScale: viewport.textScale,
            ),
    ];

    for (final c in tabletCases) {
      testWidgets(
        '${c.label} renders NavigationRail(extended: ${c.expectExtended}) and two-column Home/Chart/Settings (${c.themeMode.name}, ${c.populated ? "populated" : "empty"}) with zero overflow',
        (tester) async {
          tester.view.physicalSize = c.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final budgetMinor = c.populated
              ? (c.currency == AppCurrency.iqd ? 1500000000 : 150000000)
              : null;
          final ctrls = await _createControllers(
            currency: c.currency,
            themeMode: c.themeMode,
            fixedNow: fixedNow,
            monthlyBudgetMinor: budgetMinor,
            expenses: c.populated
                ? _largeSampleExpenses(c.currency, fixedNow)
                : const <Expense>[],
          );

          await tester.pumpWidget(
            _buildTestApp(
              size: c.size,
              themeMode: c.themeMode,
              textScale: c.textScale,
              home: HomeShell(
                settingsController: ctrls.settingsController,
                expenseController: ctrls.expenseController,
                clock: () => fixedNow,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('adaptive_navigation_rail')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('rail_add_expense_button')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('rail_destination_0')), findsOneWidget);
          expect(find.byKey(const Key('rail_destination_1')), findsOneWidget);
          expect(find.byKey(const Key('rail_destination_2')), findsOneWidget);
          expect(find.byKey(const Key('home_header_emblem')), findsOneWidget);
          expect(find.byType(FloatingNavBar), findsNothing);
          expect(find.byKey(const Key('add_expense_fab')), findsNothing);

          final rail = tester.widget<NavigationRail>(
            find.byKey(const Key('adaptive_navigation_rail')),
          );
          expect(rail.extended, c.expectExtended);

          // Two-column Home verification via horizontal coordinates.
          final heroRect = tester.getRect(find.byType(GlowCard));
          final bannerRect = tester.getRect(find.byType(BudgetBanner));
          if (c.populated) {
            final rightTileRect = tester.getRect(
              find.byKey(const Key('expense_item_1')),
            );
            expect(heroRect.right, lessThan(rightTileRect.left));
            expect(bannerRect.right, lessThan(rightTileRect.left));
          } else {
            final rightEmptyRect = tester.getRect(
              find.byKey(const Key('empty_expenses_artwork')),
            );
            expect(heroRect.right, lessThan(rightEmptyRect.left));
            expect(bannerRect.right, lessThan(rightEmptyRect.left));
          }

          // Switch to Chart via NavigationRail.
          await tester.tap(find.byKey(const Key('rail_destination_1')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(ChartScreen), findsOneWidget);

          if (c.populated) {
            final switcherRect = tester.getRect(
              find.byKey(const Key('chart_month_switcher')),
            );
            final donutRect = tester.getRect(
              find.byKey(const Key('chart_donut_card')),
            );
            final billsRowRect = tester.getRect(
              find.byKey(const Key('chart_category_row_bills')),
            );
            expect(switcherRect.right, lessThan(billsRowRect.left));
            expect(donutRect.right, lessThan(billsRowRect.left));
          } else {
            expect(
              find.byKey(const Key('empty_chart_artwork')),
              findsOneWidget,
            );
          }

          // Switch to Settings via NavigationRail and verify two-column Settings.
          await tester.tap(find.byKey(const Key('rail_destination_2')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(SettingsScreen), findsOneWidget);

          final currencyRect = tester.getRect(
            find.byKey(const Key('settings_currency_card')),
          );
          final budgetRect = tester.getRect(
            find.byKey(const Key('settings_monthly_budget_card')),
          );
          final appearanceRect = tester.getRect(
            find.byKey(const Key('settings_appearance_card')),
          );
          final privacyRect = tester.getRect(
            find.byKey(const Key('settings_privacy_card')),
          );

          expect(currencyRect.right, lessThan(appearanceRect.left));
          expect(budgetRect.right, lessThan(privacyRect.left));
          expect(
            tester
                .getTopLeft(find.byKey(const Key('settings_currency_card')))
                .dx,
            lessThan(
              tester
                  .getTopLeft(find.byKey(const Key('settings_appearance_card')))
                  .dx,
            ),
          );
        },
      );
    }
  });

  group('Empty-state Nano Banana artwork & CTAs', () {
    testWidgets(
      'Home and Chart empty states render cached 480w low-filter artwork and working Add expense CTAs',
      (tester) async {
        const size = Size(390, 844);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctrls = await _createControllers(
          currency: AppCurrency.usd,
          themeMode: ThemeMode.light,
          fixedNow: fixedNow,
        );

        await tester.pumpWidget(
          _buildTestApp(
            size: size,
            themeMode: ThemeMode.light,
            home: HomeShell(
              settingsController: ctrls.settingsController,
              expenseController: ctrls.expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Home empty artwork & CTA
        final homeArtFinder = find.byKey(const Key('empty_expenses_artwork'));
        expect(homeArtFinder, findsOneWidget);
        final homeImage = tester.widget<Image>(homeArtFinder);
        expect(homeImage.filterQuality, FilterQuality.low);
        expect(homeImage.image, isA<ResizeImage>());
        final homeResize = homeImage.image as ResizeImage;
        expect(homeResize.width, 480);
        expect(
          (homeResize.imageProvider as AssetImage).assetName,
          'assets/images/empty_expenses.jpg',
        );

        final homeCta = find.byKey(const Key('empty_add_expense_button'));
        expect(homeCta, findsOneWidget);
        expect(
          find.descendant(of: homeCta, matching: find.text('Add expense')),
          findsOneWidget,
        );

        await tester.tap(homeCta);
        await tester.pumpAndSettle();
        expect(find.byType(ExpenseFormContent), findsOneWidget);
        Navigator.of(
          tester.element(find.byType(ExpenseFormContent)),
        ).pop();
        await tester.pumpAndSettle();

        // Chart empty artwork & CTA
        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();

        final chartArtFinder = find.byKey(const Key('empty_chart_artwork'));
        expect(chartArtFinder, findsOneWidget);
        final chartImage = tester.widget<Image>(chartArtFinder);
        expect(chartImage.filterQuality, FilterQuality.low);
        expect(chartImage.image, isA<ResizeImage>());
        final chartResize = chartImage.image as ResizeImage;
        expect(chartResize.width, 480);
        expect(
          (chartResize.imageProvider as AssetImage).assetName,
          'assets/images/empty_chart.jpg',
        );

        final chartCta = find.byKey(const Key('chart_empty_add_expense_button'));
        expect(chartCta, findsOneWidget);
        expect(
          find.descendant(of: chartCta, matching: find.text('Add expense')),
          findsOneWidget,
        );

        await tester.tap(chartCta);
        await tester.pumpAndSettle();
        expect(find.byType(ExpenseFormContent), findsOneWidget);
        Navigator.of(
          tester.element(find.byType(ExpenseFormContent)),
        ).pop();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Viewport resize 390x844 -> 840x1024 -> 390x844 preserves active tab', () {
    for (final tab in [
      (index: 1, screenType: ChartScreen, label: 'Chart'),
      (index: 2, screenType: SettingsScreen, label: 'Settings'),
    ]) {
      testWidgets(
        'preserves ${tab.label} tab (${tab.index}) across phone -> tablet -> phone resize without PageController exceptions',
        (tester) async {
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final ctrls = await _createControllers(
            currency: AppCurrency.usd,
            themeMode: ThemeMode.light,
            fixedNow: fixedNow,
            expenses: _largeSampleExpenses(AppCurrency.usd, fixedNow),
          );

          Future<void> pumpAt(Size size) async {
            tester.view.physicalSize = size;
            await tester.pumpWidget(
              _buildTestApp(
                size: size,
                themeMode: ThemeMode.light,
                home: HomeShell(
                  settingsController: ctrls.settingsController,
                  expenseController: ctrls.expenseController,
                  clock: () => fixedNow,
                ),
              ),
            );
            await tester.pumpAndSettle();
          }

          // 1. Start on phone (390x844) and select target tab.
          await pumpAt(const Size(390, 844));
          await tester.tap(find.byKey(Key('nav_tab_${tab.index}')));
          await tester.pumpAndSettle();
          expect(find.byType(tab.screenType), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 2. Resize to tablet (840x1024) -> NavigationRail keeps selectedIndex.
          await pumpAt(const Size(840, 1024));
          expect(tester.takeException(), isNull);
          final rail = tester.widget<NavigationRail>(
            find.byKey(const Key('adaptive_navigation_rail')),
          );
          expect(rail.selectedIndex, tab.index);
          expect(find.byType(tab.screenType), findsOneWidget);

          // 3. Resize back to phone (390x844) -> FloatingNavBar & PageView stay synced.
          await pumpAt(const Size(390, 844));
          expect(tester.takeException(), isNull);
          final navBar = tester.widget<FloatingNavBar>(
            find.byType(FloatingNavBar),
          );
          expect(navBar.selectedIndex, tab.index);
          final pageView = tester.widget<PageView>(
            find.byKey(const Key('home_shell_page_view')),
          );
          expect(pageView.controller?.page, closeTo(tab.index.toDouble(), 0.01));
          expect(find.byType(tab.screenType), findsOneWidget);

          // Interactive navigation still works cleanly after tablet -> phone rebuild.
          await tester.tap(find.byKey(const Key('nav_tab_0')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(HomeScreen), findsOneWidget);
        },
      );
    }
  });

  group('OnboardingScreen tablet centering', () {
    for (final viewport in [
      (label: 'portrait 840x1024', size: const Size(840, 1024)),
      (label: 'landscape 1024x768', size: const Size(1024, 768)),
    ]) {
      for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          '${viewport.label} (${themeMode.name}) centers OnboardingScreen within maxWidth 480 with zero overflow',
          (tester) async {
            tester.view.physicalSize = viewport.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              _buildTestApp(
                size: viewport.size,
                themeMode: themeMode,
                home: OnboardingScreen(
                  onCurrencyConfirmed: (_) async {},
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);

            final cardFinder = find.byKey(const Key('currency_option_IQD'));
            final buttonFinder = find.byKey(
              const Key('onboarding_continue_button'),
            );
            final cardRect = tester.getRect(cardFinder);
            final buttonRect = tester.getRect(buttonFinder);

            // Inner width <= 480 - 48 = 432dp, horizontally centered on viewport.
            expect(cardRect.width, lessThanOrEqualTo(480.0));
            expect(buttonRect.width, lessThanOrEqualTo(480.0));
            expect(cardRect.center.dx, closeTo(viewport.size.width / 2, 1.0));
            expect(buttonRect.center.dx, closeTo(viewport.size.width / 2, 1.0));

            await tester.tap(cardFinder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Reduced motion (disableAnimations: true) across Phase 6 screens', () {
    testWidgets(
      'HomeShell rail switching, HomeScreen empty state, ChartScreen, SettingsScreen, and BudgetBanner settle cleanly without hangs',
      (tester) async {
        const size = Size(840, 1024);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctrls = await _createControllers(
          currency: AppCurrency.usd,
          themeMode: ThemeMode.light,
          fixedNow: fixedNow,
          monthlyBudgetMinor: 100000,
          expenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 85000,
              category: ExpenseCategory.bills,
              date: DateTime(2026, 3, 10),
              note: 'March rent',
            ),
          ],
        );

        await tester.pumpWidget(
          _buildTestApp(
            size: size,
            themeMode: ThemeMode.light,
            disableAnimations: true,
            home: HomeShell(
              settingsController: ctrls.settingsController,
              expenseController: ctrls.expenseController,
              clock: () => fixedNow,
            ),
          ),
        );

        // Verify HomeShell AnimatedSwitchers use Duration.zero.
        for (final switcher in tester.widgetList<AnimatedSwitcher>(
          find.descendant(
            of: find.byType(HomeShell),
            matching: find.byType(AnimatedSwitcher),
          ),
        )) {
          expect(switcher.duration, Duration.zero);
        }

        // April is empty -> verify HomeScreen empty artwork & BudgetBanner zero durations.
        expect(find.byKey(const Key('empty_expenses_artwork')), findsOneWidget);
        final bannerBox = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(BudgetBanner),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(bannerBox.duration, Duration.zero);

        // Switch month back to March (populated) -> snaps in 1 pump.
        await tester.tap(find.byKey(const Key('month_prev_button')));
        await tester.pump();
        expect(find.byKey(const Key('expense_item_1')), findsOneWidget);
        expect(
          find.text('Approaching monthly budget • 85% used'),
          findsOneWidget,
        );
        final tweenBuilder = tester.widget<TweenAnimationBuilder<double>>(
          find.descendant(
            of: find.byType(BudgetBanner),
            matching: find.byWidgetPredicate(
              (w) => w is TweenAnimationBuilder<double>,
            ),
          ),
        );
        expect(tweenBuilder.duration, Duration.zero);

        // Switch to Chart via rail -> snaps in 1 pump & selection snaps immediately.
        await tester.tap(find.byKey(const Key('rail_destination_1')));
        await tester.pump();
        expect(find.byType(ChartScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('chart_category_row_bills')));
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_bills')),
          findsOneWidget,
        );

        // Switch to empty month on Chart -> artwork appears immediately.
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('chart_month_switcher')),
            matching: find.byKey(const Key('month_next_button')),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('empty_chart_artwork')), findsOneWidget);

        // Switch to Settings via rail -> zero Opacity, theme toggle snaps cleanly.
        await tester.tap(find.byKey(const Key('rail_destination_2')));
        await tester.pump();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byType(Opacity), findsNothing);
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(ctrls.settingsController.themeMode, ThemeMode.dark);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'OnboardingScreen and SplashScreen respect disableAnimations: true with zero hangs',
      (tester) async {
        const size = Size(840, 1024);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // OnboardingScreen with disableAnimations: true.
        await tester.pumpWidget(
          _buildTestApp(
            size: size,
            themeMode: ThemeMode.light,
            disableAnimations: true,
            home: OnboardingScreen(onCurrencyConfirmed: (_) async {}),
          ),
        );
        expect(find.byType(Opacity), findsNothing);
        await tester.tap(find.byKey(const Key('currency_option_USD')));
        await tester.pump();
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const Key('onboarding_continue_button')),
              )
              .onPressed,
          isNotNull,
        );
        expect(tester.takeException(), isNull);

        // SplashScreen with disableAnimations: true settles immediately and finishes via Timer.
        var finished = false;
        await tester.pumpWidget(
          _buildTestApp(
            size: size,
            themeMode: ThemeMode.dark,
            disableAnimations: true,
            home: SplashScreen(
              duration: const Duration(milliseconds: 500),
              onFinished: () => finished = true,
            ),
          ),
        );
        expect(find.byType(Hero), findsNothing);
        expect(find.byType(Opacity), findsNothing);
        expect(finished, isFalse);

        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(finished, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'NavigationRail keeps square 48x48 Add button even with left display cutout safe-area inset',
      (tester) async {
        const size = Size(860, 420);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctrls = await _createControllers(
          currency: AppCurrency.iqd,
          themeMode: ThemeMode.dark,
          fixedNow: fixedNow,
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: size,
              padding: EdgeInsets.only(left: 44, top: 24, bottom: 16),
            ),
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: ThemeMode.dark,
              home: HomeShell(
                settingsController: ctrls.settingsController,
                expenseController: ctrls.expenseController,
                clock: () => fixedNow,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('adaptive_navigation_rail')), findsOneWidget);
        final addSize = tester.getSize(
          find.byKey(const Key('rail_add_expense_button')),
        );
        expect(addSize.width, closeTo(48.0, 1.0));
        expect(addSize.height, closeTo(48.0, 1.0));
      },
    );
  });
}
