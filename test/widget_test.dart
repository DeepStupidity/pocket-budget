import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/app.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/models/budget_status.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/screens/chart_screen.dart';
import 'package:pocket_budget/screens/expense_form_sheet.dart';
import 'package:pocket_budget/screens/home_screen.dart';
import 'package:pocket_budget/screens/home_shell.dart';
import 'package:pocket_budget/screens/settings_screen.dart';
import 'package:pocket_budget/screens/splash_screen.dart';
import 'package:pocket_budget/state/expense_controller.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:pocket_budget/theme/app_theme.dart';
import 'package:pocket_budget/utils/formatters.dart';
import 'package:pocket_budget/widgets/animated_money_text.dart';
import 'package:pocket_budget/widgets/brand_emblem.dart';
import 'package:pocket_budget/widgets/budget_banner.dart';
import 'package:pocket_budget/widgets/budget_editor_sheet.dart';
import 'package:pocket_budget/widgets/compact_calendar_picker.dart';
import 'package:pocket_budget/widgets/floating_nav_bar.dart';
import 'package:pocket_budget/widgets/glow_card.dart';
import 'package:pocket_budget/widgets/month_switcher.dart';
import 'package:pocket_budget/widgets/staggered_entrance.dart';

import 'fakes/fake_expense_repository.dart';
import 'fakes/fake_settings_repository.dart';

void main() {
  testWidgets(
    'splash Hero transitions to onboarding, saves IQD, and flies emblem into HomeShell header',
    (tester) async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);
      await controller.load();

      await tester.pumpWidget(PocketBudgetApp(settingsController: controller));

      // Frame 1 shows SplashScreen with Hero BrandEmblem.
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(BrandEmblem), findsOneWidget);
      expect(find.byType(Hero), findsOneWidget);
      expect(find.text('Pocket Budget'), findsOneWidget);
      expect(find.text('Private • Offline • Simple'), findsOneWidget);
      expect(find.text('Choose your currency'), findsNothing);

      // Advance past splash duration and Hero route transition.
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('Choose your currency'), findsOneWidget);

      final continueButton = find.byKey(
        const Key('onboarding_continue_button'),
      );
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

      await tester.tap(find.byKey(const Key('currency_option_IQD')));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);

      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Home header carries the BrandEmblem Hero destination.
      expect(find.byKey(const Key('home_header_emblem')), findsOneWidget);

      // HomeShell luminous GlowCard displays 0 IQD via AnimatedMoneyText.
      final glowCard = find.byType(GlowCard);
      expect(glowCard, findsOneWidget);
      expect(
        find.descendant(
          of: glowCard,
          matching: find.byType(AnimatedMoneyText),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: glowCard, matching: find.text('0 IQD')),
        findsOneWidget,
      );
      expect(find.text('Choose your currency'), findsNothing);
      expect(controller.currency, AppCurrency.iqd);
    },
  );

  testWidgets(
    'pre-selected USD transitions past splash to HomeShell, swipes tabs with PageView, and toggles dark theme',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeSettingsRepository(
        initial: const AppSettings(currency: AppCurrency.usd),
      );
      final controller = SettingsController(repository: repo);
      await controller.load();

      await tester.pumpWidget(PocketBudgetApp(settingsController: controller));

      expect(find.byType(SplashScreen), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('Choose your currency'), findsNothing);
      expect(find.text(r'$0.00'), findsOneWidget);
      expect(find.byKey(const Key('home_header_emblem')), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsOneWidget);

      // Swipe left on PageView from Home (0) -> Chart (1).
      final pageView = find.byKey(const Key('home_shell_page_view'));
      await tester.fling(pageView, const Offset(-350, 0), 1000);
      await tester.pumpAndSettle();

      expect(find.text('Spending Chart'), findsOneWidget);
      expect(
        tester.widget<FloatingNavBar>(find.byType(FloatingNavBar)).selectedIndex,
        1,
      );

      // Tap Settings tab on FloatingNavBar to animate PageView to Settings (2).
      await tester.tap(find.byKey(const Key('nav_tab_2')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<FloatingNavBar>(find.byType(FloatingNavBar)).selectedIndex,
        2,
      );
      expect(find.text('US Dollar (USD)'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(controller.themeMode, ThemeMode.dark);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      final context = tester.element(find.byType(FloatingNavBar));
      final theme = Theme.of(context);
      final tokens = theme.extension<PocketThemeTokens>();
      expect(theme.brightness, Brightness.dark);
      expect(tokens, PocketThemeTokens.dark);
      expect(tokens?.heroBackground, PocketThemeTokens.dark.heroBackground);
      expect(tokens?.glowAccent, PocketThemeTokens.dark.glowAccent);
    },
  );

  testWidgets('showSplash: false skips splash immediately on first frame', (
    tester,
  ) async {
    final repo = FakeSettingsRepository(
      initial: const AppSettings(currency: AppCurrency.usd),
    );
    final controller = SettingsController(repository: repo);
    await controller.load();

    await tester.pumpWidget(
      PocketBudgetApp(
        settingsController: controller,
        showSplash: false,
      ),
    );

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text(r'$0.00'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text(r'$0.00'), findsOneWidget);
  });

  group('FloatingNavBar & StaggeredEntrance', () {
    testWidgets(
      'FloatingNavBar pill stretches wider mid-transition and settles to one tab slot',
      (tester) async {
        const items = <FloatingNavItem>[
          FloatingNavItem(
            label: 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          FloatingNavItem(
            label: 'Chart',
            icon: Icons.pie_chart_outline_rounded,
            selectedIcon: Icons.pie_chart_rounded,
          ),
          FloatingNavItem(
            label: 'Settings',
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings_rounded,
          ),
        ];

        Future<void> pumpNav(double pagePosition, {bool disableAnimations = false}) {
          return tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: disableAnimations),
                child: Scaffold(
                  bottomNavigationBar: FloatingNavBar(
                    items: items,
                    selectedIndex: pagePosition.round(),
                    pagePosition: pagePosition,
                    onItemSelected: (_) {},
                  ),
                ),
              ),
            ),
          );
        }

        await pumpNav(0.0);
        final restingWidth =
            tester.getSize(find.byKey(const Key('floating_nav_pill'))).width;

        // Halfway between tab 0 and tab 1, the pill stretches wider than one slot.
        await pumpNav(0.5);
        final midWidth =
            tester.getSize(find.byKey(const Key('floating_nav_pill'))).width;
        expect(midWidth, greaterThan(restingWidth * 1.15));

        // When disableAnimations is true, pill snaps cleanly without stretching.
        await pumpNav(0.5, disableAnimations: true);
        final snappedWidth =
            tester.getSize(find.byKey(const Key('floating_nav_pill'))).width;
        expect(snappedWidth, closeTo(restingWidth, 0.5));
      },
    );

    testWidgets(
      'StaggeredEntrance skips animation when disableAnimations is true',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: StaggeredEntrance(
                  index: 2,
                  child: Text('Instant Card'),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Instant Card'), findsOneWidget);
        expect(find.byType(Opacity), findsNothing);
      },
    );
  });

  group('AnimatedMoneyText', () {
    testWidgets(
      'formats whole-number IQD and USD with tabular figures and morphs integers smoothly',
      (tester) async {
        Future<void> pumpMoney({
          required int amountMinor,
          required AppCurrency currency,
          bool disableAnimations = false,
        }) {
          return tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: disableAnimations),
                child: Scaffold(
                  body: Center(
                    child: AnimatedMoneyText(
                      amountMinor: amountMinor,
                      currency: currency,
                      duration: const Duration(milliseconds: 360),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        await pumpMoney(amountMinor: 25000, currency: AppCurrency.iqd);
        expect(find.text('25,000 IQD'), findsOneWidget);
        final iqdText = tester.widget<Text>(find.text('25,000 IQD'));
        expect(
          iqdText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        await pumpMoney(amountMinor: 45000, currency: AppCurrency.iqd);
        await tester.pump(const Duration(milliseconds: 180));
        expect(find.text('25,000 IQD'), findsNothing);
        expect(find.text('45,000 IQD'), findsNothing);
        final midIqd = tester.widget<Text>(find.textContaining(' IQD')).data!;
        expect(RegExp(r'^\d[\d,]* IQD$').hasMatch(midIqd), isTrue);

        await tester.pumpAndSettle();
        expect(find.text('45,000 IQD'), findsOneWidget);

        await pumpMoney(amountMinor: 1250, currency: AppCurrency.usd);
        await tester.pumpAndSettle();
        expect(find.text(r'$12.50'), findsOneWidget);

        await pumpMoney(amountMinor: 3250, currency: AppCurrency.usd);
        await tester.pump(const Duration(milliseconds: 180));
        final midUsd = tester.widget<Text>(find.textContaining(r'$')).data!;
        expect(RegExp(r'^\$\d+\.\d{2}$').hasMatch(midUsd), isTrue);

        await tester.pumpAndSettle();
        expect(find.text(r'$32.50'), findsOneWidget);

        await pumpMoney(
          amountMinor: 5000,
          currency: AppCurrency.usd,
          disableAnimations: true,
        );
        expect(find.text(r'$50.00'), findsOneWidget);
      },
    );
  });

  group('Accessibility & anti-hang checks', () {
    testWidgets(
      'SplashScreen with disableAnimations skips entrance animation and Hero flight',
      (tester) async {
        for (final ({Duration duration, bool skipDelay}) variant in [
          (duration: const Duration(milliseconds: 1100), skipDelay: true),
          (duration: Duration.zero, skipDelay: false),
        ]) {
          var finishCount = 0;

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: SplashScreen(
                  key: ValueKey<String>(
                    '${variant.duration.inMilliseconds}_${variant.skipDelay}',
                  ),
                  duration: variant.duration,
                  skipDelay: variant.skipDelay,
                  onFinished: () => finishCount += 1,
                ),
              ),
            ),
          );

          expect(find.byType(Hero), findsNothing);
          expect(find.byType(Opacity), findsNothing);
          expect(
            find.descendant(
              of: find.byType(SafeArea),
              matching: find.byType(FadeTransition),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byType(SafeArea),
              matching: find.byType(ScaleTransition),
            ),
            findsNothing,
          );
          expect(find.text('Pocket Budget'), findsOneWidget);

          await tester.pump();
          await tester.pumpAndSettle();
          expect(finishCount, 1);
        }
      },
    );

    testWidgets(
      'SplashScreen with disableAnimations and non-zero duration settles frame 1 and fires Timer cleanly',
      (tester) async {
        var finishCount = 0;
        const splashDuration = Duration(milliseconds: 1100);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: SplashScreen(
                duration: splashDuration,
                onFinished: () => finishCount += 1,
              ),
            ),
          ),
        );

        expect(find.byType(Opacity), findsNothing);
        expect(
          find.descendant(
            of: find.byType(SafeArea),
            matching: find.byType(FadeTransition),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(SafeArea),
            matching: find.byType(ScaleTransition),
          ),
          findsNothing,
        );
        expect(find.text('Pocket Budget'), findsOneWidget);
        expect(finishCount, 0);

        await tester.pump(splashDuration);
        await tester.pumpAndSettle();
        expect(finishCount, 1);
      },
    );

    testWidgets(
      'GlowCard uses RepaintBoundary, static soft shadow without continuous ticker or Opacity, and cached ambient image',
      (tester) async {
        Widget buildCard({
          required bool disableAnimations,
          bool showAmbientAsset = false,
        }) {
          return MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(
                body: Center(
                  child: GlowCard(
                    enableGlowPulse: true,
                    glowPulseCycles: null,
                    glowOpacity: 0.20,
                    pulseDuration: const Duration(milliseconds: 1200),
                    showAmbientAsset: showAmbientAsset,
                    child: const SizedBox(width: 120, height: 48),
                  ),
                ),
              ),
            ),
          );
        }

        double readShadowAlpha() {
          final box = tester.widget<DecoratedBox>(
            find
                .descendant(
                  of: find.byType(GlowCard),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final decoration = box.decoration as BoxDecoration;
          return decoration.boxShadow!.first.color.a;
        }

        await tester.pumpWidget(
          buildCard(disableAnimations: false, showAmbientAsset: true),
        );
        expect(
          find.descendant(
            of: find.byType(GlowCard),
            matching: find.byType(RepaintBoundary),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(GlowCard),
            matching: find.byType(AnimatedContainer),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(GlowCard),
            matching: find.byType(AnimatedBuilder),
          ),
          findsNothing,
        );
        expect(find.byType(Opacity), findsNothing);

        final ambientImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(GlowCard),
            matching: find.byType(Image),
          ),
        );
        expect(ambientImage.image, isA<ResizeImage>());
        expect((ambientImage.image as ResizeImage).width, 640);

        final initialAlpha = readShadowAlpha();
        expect(initialAlpha, closeTo(0.20, 0.01));

        await tester.pump(const Duration(milliseconds: 600));
        expect(readShadowAlpha(), closeTo(initialAlpha, 0.001));

        await tester.pumpWidget(buildCard(disableAnimations: true));
        await tester.pumpAndSettle();
        expect(readShadowAlpha(), closeTo(0.20, 0.01));
      },
    );

    testWidgets(
      'GlowCard with showAmbientAsset sizes to its child without expanding to image dimensions',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: Center(
                child: GlowCard(
                  showAmbientAsset: true,
                  showGlassSheen: true,
                  padding: EdgeInsets.all(16),
                  borderWidth: 1,
                  child: SizedBox(width: 120, height: 48),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final size = tester.getSize(find.byType(GlowCard));
        expect(size.width, closeTo(154.0, 2.0));
        expect(size.height, closeTo(82.0, 2.0));
      },
    );

    test('PocketThemeTokens.copyWith and lerp preserve and interpolate tokens', () {
      const light = PocketThemeTokens.light;
      const dark = PocketThemeTokens.dark;

      final copied = light.copyWith(
        heroBackground: dark.heroBackground,
        glowAccent: dark.glowAccent,
        canvasGradientStart: dark.canvasGradientStart,
        navBarBackground: dark.navBarBackground,
      );

      expect(copied.heroBackground, dark.heroBackground);
      expect(copied.glowAccent, dark.glowAccent);
      expect(copied.canvasGradientStart, dark.canvasGradientStart);
      expect(copied.navBarBackground, dark.navBarBackground);
      expect(copied.cardBorder, light.cardBorder);

      expect(light.lerp(null, 0.5), light);
      expect(light.lerp(dark, 0.0).heroBackground, light.heroBackground);
      expect(light.lerp(dark, 1.0).heroBackground, dark.heroBackground);
      expect(
        light.lerp(dark, 0.5).canvasGradientStart,
        Color.lerp(light.canvasGradientStart, dark.canvasGradientStart, 0.5),
      );
    });
  });

  group('Regression tests', () {
    testWidgets(
      'SplashScreen handles mid-splash disableAnimations false -> true without build error or early exit',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: false);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        final repo = FakeSettingsRepository();
        final controller = SettingsController(repository: repo);
        await controller.load();

        await tester.pumpWidget(
          PocketBudgetApp(
            settingsController: controller,
            splashDuration: const Duration(milliseconds: 1100),
          ),
        );

        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SplashScreen), findsOneWidget);

        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pump();
        expect(tester.takeException(), isNull);

        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 150));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SplashScreen), findsNothing);
        expect(find.text('Choose your currency'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeShell renders on compact 320x480 viewport without RenderFlex overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final ({AppCurrency currency, String expectedTotal}) variant in [
          (currency: AppCurrency.iqd, expectedTotal: '0 IQD'),
          (currency: AppCurrency.usd, expectedTotal: r'$0.00'),
        ]) {
          final repo = FakeSettingsRepository(
            initial: AppSettings(currency: variant.currency),
          );
          final controller = SettingsController(repository: repo);
          await controller.load();

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: HomeShell(
                key: ValueKey<AppCurrency>(variant.currency),
                settingsController: controller,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text(variant.expectedTotal), findsOneWidget);
        }
      },
    );

    testWidgets(
      '320x480 narrow phone with large IQD amounts, long notes, and 1.3x text scale has zero RenderFlex overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day, 12, 0);

        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.iqd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 1500000,
                category: ExpenseCategory.food,
                date: today,
                note: 'Monthly groceries and household supplies',
              ),
              Expense(
                id: 2,
                amountMinor: 25000000,
                category: ExpenseCategory.bills,
                date: today,
                note: 'Monthly groceries and household supplies',
              ),
              Expense(
                id: 3,
                amountMinor: 999999999,
                category: ExpenseCategory.shopping,
                date: today,
                note: 'Monthly groceries and household supplies',
              ),
            ],
          ),
        );
        await expenseController.load();

        await tester.pumpWidget(
          PocketBudgetApp(
            showSplash: false,
            settingsController: settingsController,
            expenseController: expenseController,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('THIS MONTH'), findsOneWidget);
        expect(find.text('3 expenses'), findsOneWidget);

        final listScrollable = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        for (final expectedAmount in <String>[
          '999,999,999 IQD',
          '25,000,000 IQD',
          '1,500,000 IQD',
        ]) {
          await tester.scrollUntilVisible(
            find.text(expectedAmount),
            120,
            scrollable: listScrollable,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(expectedAmount), findsOneWidget);
        }

        // Re-verify with 1.3x text scaling on PocketBudgetApp and explicit MediaQueryData.
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byType(HomeShell)),
          ).scale(10),
          closeTo(13.0, 0.01),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 480),
                textScaler: TextScaler.linear(1.3),
              ),
              child: HomeShell(
                settingsController: settingsController,
                expenseController: expenseController,
                clock: () => today,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('THIS MONTH'), findsOneWidget);
        expect(find.text('3 expenses'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('1,500,000 IQD'),
          120,
          scrollable: listScrollable,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('1,500,000 IQD'), findsOneWidget);
      },
    );
  });

  group('Phase 2: Splash timing', () {
    testWidgets(
      'defaults to 2500ms on first install when currency is unselected',
      (tester) async {
        final settingsRepo = FakeSettingsRepository();
        final settingsController = SettingsController(repository: settingsRepo);
        await settingsController.load();

        await tester.pumpWidget(
          PocketBudgetApp(settingsController: settingsController),
        );

        expect(find.byType(SplashScreen), findsOneWidget);

        // Still on splash at 2000ms (< 2500ms).
        await tester.pump(const Duration(milliseconds: 2000));
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Choose your currency'), findsNothing);

        // Transitions after 2500ms.
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pumpAndSettle();
        expect(find.byType(SplashScreen), findsNothing);
        expect(find.text('Choose your currency'), findsOneWidget);
      },
    );

    testWidgets(
      'defaults to 1200ms on subsequent launches when currency is selected',
      (tester) async {
        final settingsRepo = FakeSettingsRepository(
          initial: const AppSettings(currency: AppCurrency.usd),
        );
        final settingsController = SettingsController(repository: settingsRepo);
        await settingsController.load();

        await tester.pumpWidget(
          PocketBudgetApp(settingsController: settingsController),
        );

        expect(find.byType(SplashScreen), findsOneWidget);

        // Still on splash at 1000ms (< 1200ms).
        await tester.pump(const Duration(milliseconds: 1000));
        expect(find.byType(SplashScreen), findsOneWidget);

        // Transitions by 1200ms+.
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();
        expect(find.byType(SplashScreen), findsNothing);
        expect(find.byType(HomeShell), findsOneWidget);
      },
    );

    testWidgets(
      'explicit splashDuration override in PocketBudgetApp overrides defaults',
      (tester) async {
        final settingsRepo = FakeSettingsRepository();
        final settingsController = SettingsController(repository: settingsRepo);
        await settingsController.load();

        await tester.pumpWidget(
          PocketBudgetApp(
            settingsController: settingsController,
            splashDuration: const Duration(milliseconds: 150),
          ),
        );

        expect(find.byType(SplashScreen), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(find.byType(SplashScreen), findsNothing);
        expect(find.text('Choose your currency'), findsOneWidget);
      },
    );
  });

  group('Phase 2: Privacy Eye & masking', () {
    testWidgets(
      'pre-first-frame hideMoney: true prevents any money flash on frame 1',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsRepo = FakeSettingsRepository(
          initial: const AppSettings(
            currency: AppCurrency.usd,
            hideMoney: true,
          ),
        );
        final settingsController = SettingsController(repository: settingsRepo);
        await settingsController.load();

        final expenseRepo = FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 1250,
              category: ExpenseCategory.food,
              date: fixedNow,
              note: 'Lunch',
            ),
          ],
        );
        final expenseController = ExpenseController(
          repository: expenseRepo,
          clock: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );

        // On frame 1, no dollar figure is rendered anywhere in the widget tree.
        expect(find.textContaining(r'$'), findsNothing);
        expect(find.textContaining('12.50'), findsNothing);
        expect(find.text(MoneyFormatter.maskedPlaceholder), findsNWidgets(2));
        expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.textContaining(r'$'), findsNothing);
      },
    );

    testWidgets(
      'tapping privacy eye toggles icon, hero total, list amounts, and undo snackbar',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 1250,
                category: ExpenseCategory.food,
                date: fixedNow,
                note: 'Lunch',
              ),
            ],
          ),
          clock: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
        expect(find.text(r'$12.50'), findsNWidgets(2));

        // Mask amounts via Privacy Eye.
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pumpAndSettle();

        expect(settingsController.hideMoney, isTrue);
        expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
        expect(find.textContaining(r'$'), findsNothing);
        expect(find.text(MoneyFormatter.maskedPlaceholder), findsNWidgets(2));

        // Swipe to delete while hidden -> Undo snackbar is also masked.
        await tester.drag(
          find.byKey(const Key('dismiss_expense_1')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();

        expect(find.text('Deleted Food (••••)'), findsOneWidget);
        expect(find.textContaining('12.50'), findsNothing);

        // Toggling Privacy Eye while snackbar is visible updates snackbar live.
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pumpAndSettle();
        expect(find.text(r'Deleted Food ($12.50)'), findsOneWidget);

        // Undo restores the expense.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(expenseController.expenses, hasLength(1));
        expect(find.text('Lunch'), findsOneWidget);
      },
    );

    testWidgets(
      'editing an expense while hideMoney is true hides existing amount until tapped and keeps typing visible',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              hideMoney: true,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 4275,
                category: ExpenseCategory.shopping,
                date: fixedNow,
                note: 'Groceries',
              ),
            ],
          ),
          clock: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open edit form -> existing amount stays masked until tapped.
        await tester.tap(find.byKey(const Key('expense_item_1')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('expense_form_content')), findsOneWidget);
        expect(find.textContaining('42.75'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('expense_amount_field')),
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );

        // Save after editing only note -> preserves original 4275 cents.
        await tester.enterText(
          find.byKey(const Key('expense_note_field')),
          'Groceries updated',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(expenseController.expenses.single.amountMinor, 4275);
        expect(expenseController.expenses.single.note, 'Groceries updated');

        // Re-open edit form, tap masked amount field -> reveals pre-filled TextFormField.
        await tester.tap(find.byKey(const Key('expense_item_1')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('expense_amount_field')));
        await tester.pumpAndSettle();

        expect(find.text('42.75'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '50.25',
        );
        await tester.pump();
        expect(find.text('50.25'), findsOneWidget);

        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();
        expect(expenseController.expenses.single.amountMinor, 5025);

        // Adding a new expense while hideMoney is true shows typing immediately.
        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('expense_amount_field')),
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsNothing,
        );
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '15.00',
        );
        await tester.pump();
        expect(find.text('15.00'), findsOneWidget);

        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();
        expect(expenseController.currentMonthTotalMinor, 6525);
      },
    );
  });

  group('Phase 2: Form validation, date picker, earlier-month feedback, and CRUD + Undo', () {
    testWidgets(
      'validates IQD integer-only and USD up to 2 decimal cents, rejecting <= 0',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);

        // IQD validation
        final iqdSettings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.iqd),
          ),
        );
        await iqdSettings.load();
        final iqdExpenses = ExpenseController(
          repository: FakeExpenseRepository(),
          clock: () => fixedNow,
        );
        await iqdExpenses.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: iqdSettings,
              expenseController: iqdExpenses,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();

        for (final invalid in <String>['10.5', '0', '-500']) {
          await tester.enterText(
            find.byKey(const Key('expense_amount_field')),
            invalid,
          );
          await tester.tap(find.byKey(const Key('expense_save_button')));
          await tester.pumpAndSettle();
          expect(find.text('Enter a valid whole-dinar amount'), findsOneWidget);
          expect(iqdExpenses.expenses, isEmpty);
        }

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '25000',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();
        expect(iqdExpenses.expenses.single.amountMinor, 25000);
        expect(find.text('25,000 IQD'), findsNWidgets(2));

        // USD validation
        final usdSettings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await usdSettings.load();
        final usdExpenses = ExpenseController(
          repository: FakeExpenseRepository(),
          clock: () => fixedNow,
        );
        await usdExpenses.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: usdSettings,
              expenseController: usdExpenses,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();

        for (final invalid in <String>['12.345', '0.00', '0']) {
          await tester.enterText(
            find.byKey(const Key('expense_amount_field')),
            invalid,
          );
          await tester.tap(find.byKey(const Key('expense_save_button')));
          await tester.pumpAndSettle();
          expect(
            find.text('Enter a valid amount (e.g. 12.50)'),
            findsOneWidget,
          );
          expect(usdExpenses.expenses, isEmpty);
        }

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '19.99',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();
        expect(usdExpenses.expenses.single.amountMinor, 1999);
        expect(find.text(r'$19.99'), findsNWidgets(2));
      },
    );

    testWidgets(
      'date picker disallows future dates and earlier-month saves show Saved to Month Year message',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(),
          clock: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();

        expect(find.text('Apr 15, 2026'), findsOneWidget);

        await tester.tap(find.byKey(const Key('expense_date_button')));
        await tester.pumpAndSettle();

        final picker = tester.widget<CalendarDatePicker>(
          find.byType(CalendarDatePicker),
        );
        expect(picker.lastDate, DateTime(2026, 4, 15));

        // Tapping a future date (Apr 16) cannot select it.
        await tester.tap(find.text('16'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('Apr 15, 2026'), findsOneWidget);

        // Select an earlier month date (March 10, 2026).
        await tester.tap(find.byKey(const Key('expense_date_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.text('Mar 10, 2026'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '30.00',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('Saved to March 2026'), findsOneWidget);
        expect(expenseController.expenses, hasLength(1));
        expect(expenseController.expenses.single.date, DateTime(2026, 3, 10));
        expect(expenseController.currentMonthExpenses, isEmpty);
        expect(find.text(r'$0.00'), findsOneWidget);
        expect(find.text('No expenses this month'), findsOneWidget);
      },
    );

    testWidgets(
      'full add -> edit -> delete confirmation -> undo -> swipe delete -> undo updates hero total and list live',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(),
          clock: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Add via empty-state CTA.
        await tester.tap(find.byKey(const Key('empty_add_expense_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '12.50',
        );
        await tester.tap(find.byKey(const Key('expense_category_transport')));
        await tester.enterText(
          find.byKey(const Key('expense_note_field')),
          'Airport taxi',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('Airport taxi'), findsOneWidget);
        expect(find.text(r'$12.50'), findsNWidgets(2));
        expect(expenseController.currentMonthTotalMinor, 1250);

        // Edit via list item tap.
        final savedId = expenseController.expenses.single.id!;
        await tester.tap(find.byKey(Key('expense_item_$savedId')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '20.00',
        );
        await tester.tap(find.byKey(const Key('expense_category_bills')));
        await tester.enterText(
          find.byKey(const Key('expense_note_field')),
          'Fiber bill',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('Fiber bill'), findsOneWidget);
        expect(find.text(r'$20.00'), findsNWidgets(2));
        expect(expenseController.currentMonthTotalMinor, 2000);

        // Delete via edit form confirmation dialog.
        await tester.tap(find.byKey(Key('expense_item_$savedId')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('expense_delete_button')));
        await tester.pumpAndSettle();

        expect(find.text('Delete expense?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('confirm_delete_expense_button')));
        await tester.pumpAndSettle();

        expect(expenseController.expenses, isEmpty);
        expect(find.text(r'$0.00'), findsOneWidget);
        expect(find.text('No expenses this month'), findsOneWidget);
        expect(find.text(r'Deleted Bills ($20.00)'), findsOneWidget);

        // Undo delete restores item and hero total.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(expenseController.currentMonthTotalMinor, 2000);
        expect(find.text('Fiber bill'), findsOneWidget);

        // Delete via swipe Dismissible -> Undo restores again.
        await tester.drag(
          find.byKey(Key('dismiss_expense_$savedId')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();

        expect(expenseController.expenses, isEmpty);
        expect(find.text(r'Deleted Bills ($20.00)'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(expenseController.currentMonthTotalMinor, 2000);
        expect(find.text('Fiber bill'), findsOneWidget);
      },
    );
  });

  group('Phase 2: Phone & tablet adaptive layouts', () {
    for (final ({Size size, bool expectTablet}) viewport in [
      (size: const Size(390, 844), expectTablet: false),
      (size: const Size(320, 480), expectTablet: false),
      (size: const Size(840, 1024), expectTablet: true),
      (size: const Size(1024, 768), expectTablet: true),
    ]) {
      testWidgets(
        'renders cleanly on ${viewport.size.width.toInt()}x${viewport.size.height.toInt()} with adaptive form and non-overlapping FAB',
        (tester) async {
          tester.view.physicalSize = viewport.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final fixedNow = DateTime(2026, 4, 15, 12, 0);
          final settingsController = SettingsController(
            repository: FakeSettingsRepository(
              initial: const AppSettings(currency: AppCurrency.usd),
            ),
          );
          await settingsController.load();

          final expenseController = ExpenseController(
            repository: FakeExpenseRepository(
              initialExpenses: <Expense>[
                Expense(
                  id: 1,
                  amountMinor: 1500,
                  category: ExpenseCategory.food,
                  date: fixedNow,
                  note: 'Coffee and sandwich',
                ),
              ],
            ),
            clock: () => fixedNow,
          );
          await expenseController.load();

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: HomeShell(
                settingsController: settingsController,
                expenseController: expenseController,
                clock: () => fixedNow,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);

          if (viewport.expectTablet) {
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
            expect(find.byType(FloatingNavBar), findsNothing);
            expect(find.byKey(const Key('add_expense_fab')), findsNothing);

            final rail = tester.widget<NavigationRail>(
              find.byKey(const Key('adaptive_navigation_rail')),
            );
            expect(rail.extended, viewport.size.width >= 960);

            final heroWidth = tester.getSize(find.byType(GlowCard)).width;
            expect(heroWidth, lessThanOrEqualTo(720.0));

            await tester.tap(find.byKey(const Key('rail_add_expense_button')));
            await tester.pumpAndSettle();
          } else {
            expect(find.byType(FloatingNavBar), findsOneWidget);
            expect(
              find.byKey(const Key('adaptive_navigation_rail')),
              findsNothing,
            );

            // FAB sits strictly above FloatingNavBar with zero overlap.
            final fabRect = tester.getRect(
              find.byKey(const Key('add_expense_fab')),
            );
            final navRect = tester.getRect(find.byType(FloatingNavBar));
            expect(fabRect.bottom, lessThanOrEqualTo(navRect.top));

            // Open Add Expense form and verify adaptive container.
            await tester.tap(find.byKey(const Key('add_expense_fab')));
            await tester.pumpAndSettle();
          }

          expect(tester.takeException(), isNull);
          expect(find.byKey(const Key('expense_form_content')), findsOneWidget);

          if (viewport.expectTablet) {
            expect(find.byType(Dialog), findsOneWidget);
            expect(find.byType(BottomSheet), findsNothing);
            final formWidth = tester
                .getSize(find.byKey(const Key('expense_form_content')))
                .width;
            expect(formWidth, lessThanOrEqualTo(520.0));
          } else {
            expect(find.byType(BottomSheet), findsOneWidget);
            expect(find.byType(Dialog), findsNothing);
          }

          // Close form cleanly.
          Navigator.of(
            tester.element(find.byKey(const Key('expense_form_content'))),
          ).pop();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Phase 2: Reduced motion (disableAnimations: true)', () {
    testWidgets(
      'Privacy Eye, AnimatedMoneyText, and ExpenseFormContent complete cleanly with disableAnimations: true',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 1250,
                category: ExpenseCategory.food,
                date: fixedNow,
                note: 'Lunch',
              ),
            ],
          ),
          clock: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: HomeShell(
                settingsController: settingsController,
                expenseController: expenseController,
                clock: () => fixedNow,
              ),
            ),
          ),
        );

        expect(find.text(r'$12.50'), findsNWidgets(2));

        // Toggle Privacy Eye with reduced motion -> immediate snap, no hanging timers.
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pump();
        expect(find.text(MoneyFormatter.maskedPlaceholder), findsNWidgets(2));
        expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pump();
        expect(find.text(r'$12.50'), findsNWidgets(2));

        // Open ExpenseFormContent directly with reduced motion, select category, save.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: ExpenseFormContent(
                    currency: AppCurrency.usd,
                    expenseController: expenseController,
                    currentDate: fixedNow,
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '8.75',
        );
        await tester.tap(find.byKey(const Key('expense_category_shopping')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(expenseController.currentMonthTotalMinor, 2125);
      },
    );
  });

  group('Phase 3: R1 performance & rendering checks', () {
    testWidgets(
      'HomeShell PageView drag updates FloatingNavBar without rebuilding HomeShell or HomeScreen',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 2500,
                category: ExpenseCategory.food,
                date: fixedNow,
                note: 'Lunch',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final restingPillWidth =
            tester.getSize(find.byKey(const Key('floating_nav_pill'))).width;

        final rebuiltLogs = <String>[];
        final originalDebugPrint = debugPrint;
        debugPrint = (String? message, {int? wrapWidth}) {
          if (message != null) {
            rebuiltLogs.add(message);
          }
        };
        debugPrintRebuildDirtyWidgets = true;
        addTearDown(() {
          debugPrintRebuildDirtyWidgets = false;
          debugPrint = originalDebugPrint;
        });

        await tester.timedDragFrom(
          tester.getCenter(find.byType(GlowCard)),
          const Offset(-200, 0),
          const Duration(milliseconds: 200),
          frequency: 30,
        );
        final pageView = tester.widget<PageView>(
          find.byKey(const Key('home_shell_page_view')),
        );
        expect(pageView.controller!.page, greaterThan(0.05));

        debugPrintRebuildDirtyWidgets = false;

        final midPillWidth =
            tester.getSize(find.byKey(const Key('floating_nav_pill'))).width;
        expect(midPillWidth, greaterThan(restingPillWidth));

        expect(
          rebuiltLogs.any((line) => line.contains('ValueListenableBuilder<double>')),
          isTrue,
        );
        expect(
          rebuiltLogs.any((line) => line.contains('HomeShell(')),
          isFalse,
        );
        expect(
          rebuiltLogs.any((line) => line.contains('HomeScreen(')),
          isFalse,
        );

        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'BrandEmblem decodes with DPR-clamped cacheWidth/cacheHeight <= 384 and StaggeredEntrance never renders Opacity',
      (tester) async {
        for (final ({double size, double dpr, int expectedPx}) variant in [
          (size: 40.0, dpr: 2.0, expectedPx: 96),
          (size: 108.0, dpr: 3.0, expectedPx: 324),
          (size: 200.0, dpr: 3.0, expectedPx: 384),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(devicePixelRatio: variant.dpr),
                child: Scaffold(
                  body: Center(
                    child: BrandEmblem(
                      size: variant.size,
                      enableHero: false,
                    ),
                  ),
                ),
              ),
            ),
          );

          final image = tester.widget<Image>(
            find.descendant(
              of: find.byType(BrandEmblem),
              matching: find.byType(Image),
            ),
          );
          expect(image.image, isA<ResizeImage>());
          final resized = image.image as ResizeImage;
          expect(resized.width, variant.expectedPx);
          expect(resized.height, variant.expectedPx);
          expect(resized.width, lessThanOrEqualTo(384));
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: false),
              child: Scaffold(
                body: StaggeredEntrance(
                  index: 1,
                  stepDelay: Duration(milliseconds: 50),
                  child: Text('Animated Card'),
                ),
              ),
            ),
          ),
        );
        expect(find.byType(Opacity), findsNothing);
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.byType(Opacity), findsNothing);
        await tester.pumpAndSettle();
        expect(find.byType(Opacity), findsNothing);
        expect(find.text('Animated Card'), findsOneWidget);
      },
    );
  });

  group('Phase 3: MonthSwitcher, HomeScreen, and cross-month saves', () {
    testWidgets(
      'MonthSwitcher disables next on current month, handles directional transitions, and snaps when disableAnimations is true',
      (tester) async {
        var currentMonth = DateTime(2026, 4);
        var prevCalls = 0;
        var nextCalls = 0;

        Widget buildSwitcher({
          required DateTime month,
          required bool canGoNext,
          bool disableAnimations = false,
        }) {
          return MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(
                body: Center(
                  child: MonthSwitcher(
                    selectedMonth: month,
                    canGoNext: canGoNext,
                    onPrevious: () => prevCalls++,
                    onNext: () => nextCalls++,
                  ),
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          buildSwitcher(month: currentMonth, canGoNext: false),
        );
        expect(find.text('April 2026'), findsOneWidget);
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('month_next_button')))
              .onPressed,
          isNull,
        );

        await tester.tap(find.byKey(const Key('month_prev_button')));
        await tester.pump();
        expect(prevCalls, 1);

        // Animate backward to March 2026.
        currentMonth = DateTime(2026, 3);
        await tester.pumpWidget(
          buildSwitcher(month: currentMonth, canGoNext: true),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(SlideTransition), findsWidgets);
        await tester.pumpAndSettle();
        expect(find.text('March 2026'), findsOneWidget);

        await tester.tap(find.byKey(const Key('month_next_button')));
        await tester.pump();
        expect(nextCalls, 1);

        // With disableAnimations: true, month label snaps immediately without SlideTransition.
        await tester.pumpWidget(
          buildSwitcher(
            month: DateTime(2026, 3),
            canGoNext: true,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          buildSwitcher(
            month: DateTime(2026, 4),
            canGoNext: false,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(MonthSwitcher),
            matching: find.byType(SlideTransition),
          ),
          findsNothing,
        );
        expect(find.text('April 2026'), findsOneWidget);
        expect(find.text('March 2026'), findsNothing);
      },
    );

    testWidgets(
      'HomeScreen updates Hero total, expense count pill, section header, and empty state per selected month',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 1500,
                category: ExpenseCategory.food,
                date: DateTime(2026, 3, 10),
                note: 'March lunch',
              ),
              Expense(
                id: 2,
                amountMinor: 2000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 3, 20),
                note: 'March internet',
              ),
              Expense(
                id: 3,
                amountMinor: 1200,
                category: ExpenseCategory.transport,
                date: DateTime(2026, 2, 14),
                note: 'February taxi',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Current month (April 2026): empty state & disabled next button.
        expect(find.text('April 2026'), findsOneWidget);
        expect(find.text(r'$0.00'), findsOneWidget);
        expect(find.text('0 expenses'), findsOneWidget);
        expect(find.text('No expenses this month'), findsOneWidget);
        expect(
          find.byKey(const Key('empty_add_expense_button')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('month_next_button')))
              .onPressed,
          isNull,
        );

        // Previous -> March 2026 (2 expenses).
        await tester.tap(find.byKey(const Key('month_prev_button')));
        await tester.pumpAndSettle();

        expect(find.text('March 2026'), findsOneWidget);
        expect(find.text(r'$35.00'), findsOneWidget);
        expect(find.text('2 expenses'), findsOneWidget);
        expect(find.text('MARCH 2026'), findsOneWidget);
        expect(find.text('THIS MONTH'), findsNothing);
        expect(find.text('March internet'), findsOneWidget);
        expect(find.text('March lunch'), findsOneWidget);
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('month_next_button')))
              .onPressed,
          isNotNull,
        );

        // Previous -> February 2026 (singular '1 expense').
        await tester.tap(find.byKey(const Key('month_prev_button')));
        await tester.pumpAndSettle();

        expect(find.text('February 2026'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(GlowCard),
            matching: find.text(r'$12.00'),
          ),
          findsOneWidget,
        );
        expect(find.text(r'$12.00'), findsNWidgets(2));
        expect(find.text('1 expense'), findsOneWidget);
        expect(find.text('FEBRUARY 2026'), findsOneWidget);
        expect(find.text('February taxi'), findsOneWidget);

        // Previous -> January 2026 (past-month empty state & CTA).
        await tester.tap(find.byKey(const Key('month_prev_button')));
        await tester.pumpAndSettle();

        expect(find.text('January 2026'), findsOneWidget);
        expect(find.text(r'$0.00'), findsOneWidget);
        expect(find.text('0 expenses'), findsOneWidget);
        expect(find.text('No expenses in January 2026'), findsOneWidget);
        expect(
          find.byKey(const Key('empty_add_expense_button')),
          findsOneWidget,
        );

        // Navigate forward back to April 2026.
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byKey(const Key('month_next_button')));
          await tester.pumpAndSettle();
        }
        expect(find.text('April 2026'), findsOneWidget);
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('month_next_button')))
              .onPressed,
          isNull,
        );
      },
    );

    testWidgets(
      'HomeScreen month switching snaps cleanly when disableAnimations is true',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.iqd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 25000,
                category: ExpenseCategory.food,
                date: DateTime(2026, 3, 12),
                note: 'March dinner',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: HomeShell(
                settingsController: settingsController,
                expenseController: expenseController,
                clock: () => fixedNow,
              ),
            ),
          ),
        );

        expect(find.text('April 2026'), findsOneWidget);
        await tester.tap(find.byKey(const Key('month_prev_button')));
        await tester.pump();

        expect(find.text('March 2026'), findsOneWidget);
        expect(find.text('25,000 IQD'), findsNWidgets(2));
        expect(find.text('1 expense'), findsOneWidget);
        expect(find.text('March dinner'), findsOneWidget);
      },
    );

    testWidgets(
      'cross-month save shows Saved to <Month Year> with View action and never leaks money when hideMoney is true',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              hideMoney: true,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '42.50',
        );
        await tester.tap(find.byKey(const Key('expense_date_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('Saved to March 2026'), findsOneWidget);
        expect(find.text('View'), findsOneWidget);
        expect(find.textContaining('42.50'), findsNothing);
        expect(find.textContaining(r'$'), findsNothing);

        await tester.tap(find.text('View'));
        await tester.pumpAndSettle();

        expect(expenseController.selectedMonth, DateTime(2026, 3));
        expect(find.text('March 2026'), findsOneWidget);
        expect(find.text('1 expense'), findsOneWidget);
        expect(find.text(MoneyFormatter.maskedPlaceholder), findsNWidgets(2));
        expect(find.textContaining(r'$'), findsNothing);
      },
    );
  });

  group('Phase 3: R2 expense cap, large totals overflow, and bottom scroll clearance', () {
    testWidgets(
      'ExpenseFormContent enforces per-expense maximum cap for IQD and USD with exact error messages',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);

        for (final ({
          AppCurrency currency,
          String overCapInput,
          String expectedError,
          String maxValidInput,
          int expectedMinor,
        }) variant in [
          (
            currency: AppCurrency.iqd,
            overCapInput: '1000000001',
            expectedError: 'Maximum amount is 1,000,000,000 IQD',
            maxValidInput: '1000000000',
            expectedMinor: 1000000000,
          ),
          (
            currency: AppCurrency.usd,
            overCapInput: '1000000.01',
            expectedError: r'Maximum amount is $1,000,000.00',
            maxValidInput: '1000000.00',
            expectedMinor: 100000000,
          ),
        ]) {
          final expenseController = ExpenseController(
            repository: FakeExpenseRepository(),
            now: () => fixedNow,
          );
          await expenseController.load();

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ExpenseFormContent(
                    currency: variant.currency,
                    expenseController: expenseController,
                    currentDate: fixedNow,
                  ),
                ),
              ),
            ),
          );

          await tester.enterText(
            find.byKey(const Key('expense_amount_field')),
            variant.overCapInput,
          );
          await tester.tap(find.byKey(const Key('expense_save_button')));
          await tester.pumpAndSettle();

          expect(find.text(variant.expectedError), findsOneWidget);
          expect(expenseController.expenses, isEmpty);

          await tester.enterText(
            find.byKey(const Key('expense_amount_field')),
            variant.maxValidInput,
          );
          await tester.tap(find.byKey(const Key('expense_save_button')));
          await tester.pumpAndSettle();

          expect(find.text(variant.expectedError), findsNothing);
          expect(expenseController.expenses.single.amountMinor, variant.expectedMinor);
        }
      },
    );

    for (final ({Size size, double textScale}) viewport in [
      (size: const Size(320, 480), textScale: 1.3),
      (size: const Size(390, 844), textScale: 1.0),
      (size: const Size(840, 1024), textScale: 1.0),
      (size: const Size(1024, 768), textScale: 1.0),
    ]) {
      testWidgets(
        'multi-billion IQD and multi-million USD totals render without RenderFlex overflow on ${viewport.size.width.toInt()}x${viewport.size.height.toInt()} (${viewport.textScale}x)',
        (tester) async {
          tester.view.physicalSize = viewport.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final fixedNow = DateTime(2026, 4, 15, 12, 0);

          for (final ({
            AppCurrency currency,
            int maxChunkMinor,
            int remainderMinor,
            String expectedTotal,
            String expectedTileAmount,
            String expectedDeletedSnackBar,
          }) variant in [
            (
              currency: AppCurrency.iqd,
              maxChunkMinor: 1000000000,
              remainderMinor: 345678900,
              expectedTotal: '12,345,678,900 IQD',
              expectedTileAmount: '1,000,000,000 IQD',
              expectedDeletedSnackBar: 'Deleted Shopping (1,000,000,000 IQD)',
            ),
            (
              currency: AppCurrency.usd,
              maxChunkMinor: 100000000,
              remainderMinor: 34567890,
              expectedTotal: r'$12,345,678.90',
              expectedTileAmount: r'$1,000,000.00',
              expectedDeletedSnackBar: r'Deleted Shopping ($1,000,000.00)',
            ),
          ]) {
            final initialExpenses = <Expense>[
              for (var i = 1; i <= 12; i++)
                Expense(
                  id: i,
                  amountMinor: variant.maxChunkMinor,
                  category: ExpenseCategory.shopping,
                  date: DateTime(2026, 4, 15, 12, i),
                  note: 'Large milestone expense #$i with extended description',
                ),
              Expense(
                id: 13,
                amountMinor: variant.remainderMinor,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 4, 15, 11, 0),
                note: 'Remainder large expense',
              ),
            ];

            final settingsController = SettingsController(
              repository: FakeSettingsRepository(
                initial: AppSettings(currency: variant.currency),
              ),
            );
            await settingsController.load();

            final expenseController = ExpenseController(
              repository: FakeExpenseRepository(
                initialExpenses: initialExpenses,
              ),
              now: () => fixedNow,
            );
            await expenseController.load();

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: viewport.size,
                    textScaler: TextScaler.linear(viewport.textScale),
                  ),
                  child: HomeShell(
                    key: ValueKey<String>(
                      '${variant.currency.code}_${viewport.size.width}',
                    ),
                    settingsController: settingsController,
                    expenseController: expenseController,
                    clock: () => fixedNow,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.text(variant.expectedTotal), findsOneWidget);
            expect(find.text('13 expenses'), findsOneWidget);
            expect(find.text(variant.expectedTileAmount), findsWidgets);

            // Swipe-delete top max-cap tile and confirm snackbar renders without overflow.
            await tester.drag(
              find.byKey(const Key('dismiss_expense_12')),
              const Offset(-500, 0),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.text(variant.expectedDeletedSnackBar), findsOneWidget);
            expect(find.text('Undo'), findsOneWidget);
          }
        },
      );
    }

    for (final double bottomInset in [0.0, 34.0]) {
      testWidgets(
        'HomeScreen bottom scroll clearance keeps last expense above add_expense_fab and tappable (bottomInset: $bottomInset)',
        (tester) async {
          tester.view.physicalSize = const Size(320, 480);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final fixedNow = DateTime(2026, 4, 15, 12, 0);
          final settingsController = SettingsController(
            repository: FakeSettingsRepository(
              initial: const AppSettings(currency: AppCurrency.usd),
            ),
          );
          await settingsController.load();

          final expenses = <Expense>[
            for (var i = 1; i <= 12; i++)
              Expense(
                id: i,
                amountMinor: 1000 * i,
                category: ExpenseCategory.food,
                date: DateTime(2026, 4, 1, 8, i),
                note: 'Entry $i',
              ),
          ];
          final expenseController = ExpenseController(
            repository: FakeExpenseRepository(initialExpenses: expenses),
            now: () => fixedNow,
          );
          await expenseController.load();

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Builder(
                builder: (context) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      padding: EdgeInsets.only(bottom: bottomInset),
                      viewPadding: EdgeInsets.only(bottom: bottomInset),
                    ),
                    child: HomeShell(
                      settingsController: settingsController,
                      expenseController: expenseController,
                      clock: () => fixedNow,
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          final scrollableFinder = find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          );
          final scrollableState = tester.state<ScrollableState>(scrollableFinder);
          scrollableState.position.jumpTo(
            scrollableState.position.maxScrollExtent,
          );
          await tester.pumpAndSettle();

          // Entry 1 is oldest, so it is the final ExpenseTile in newest-first order.
          final lastTileFinder = find.byKey(const Key('expense_item_1'));
          expect(lastTileFinder, findsOneWidget);

          final lastRect = tester.getRect(lastTileFinder);
          final fabRect = tester.getRect(
            find.byKey(const Key('add_expense_fab')),
          );
          expect(lastRect.bottom, lessThanOrEqualTo(fabRect.top));

          // Tapping the last tile directly opens its edit form.
          await tester.tap(lastTileFinder);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byKey(const Key('expense_form_content')), findsOneWidget);
          expect(find.text('Edit Expense'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(const Key('expense_form_content')),
              matching: find.text('Entry 1'),
            ),
            findsOneWidget,
          );
        },
      );
    }
  });

  group('Phase 4: Compact Calendar Picker', () {
    testWidgets(
      'tapping month_picker_trigger opens CompactCalendarPicker (<= 380dp) with Year, Month, Day, and Today/This Month jump',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 1800,
                category: ExpenseCategory.food,
                date: DateTime(2026, 2, 10),
                note: 'February lunch',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open picker from MonthSwitcher center trigger.
        await tester.tap(find.byKey(const Key('month_picker_trigger')));
        await tester.pumpAndSettle();

        final pickerFinder = find.byType(CompactCalendarPicker);
        expect(pickerFinder, findsOneWidget);
        expect(tester.getSize(pickerFinder).width, lessThanOrEqualTo(380.0));
        expect(find.byKey(const Key('calendar_mode_day')), findsOneWidget);
        expect(find.byKey(const Key('calendar_mode_month')), findsOneWidget);
        expect(find.byKey(const Key('calendar_mode_year')), findsOneWidget);
        expect(
          find.byKey(const Key('calendar_jump_today_chip')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('calendar_prev_month')), findsOneWidget);
        expect(find.byKey(const Key('calendar_next_month')), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);

        // Next month is disabled while viewing current month (April 2026).
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('calendar_next_month')))
              .onPressed,
          isNull,
        );

        // Today (Apr 15) has emerald ring; Day 1 is not pill-selected initially.
        final todayBox = tester.widget<Container>(
          find
              .ancestor(
                of: find.descendant(
                  of: pickerFinder,
                  matching: find.text('15'),
                ),
                matching: find.byType(Container),
              )
              .first,
        );
        final todayDecoration = todayBox.decoration! as BoxDecoration;
        expect(todayDecoration.border, isNotNull);
        expect(
          todayDecoration.border!.top.color,
          Theme.of(tester.element(pickerFinder)).colorScheme.primary,
        );

        final dayOneBox = tester.widget<Container>(
          find
              .ancestor(
                of: find.descendant(
                  of: pickerFinder,
                  matching: find.text('1'),
                ),
                matching: find.byType(Container),
              )
              .first,
        );
        final dayOneDecoration = dayOneBox.decoration! as BoxDecoration;
        expect(dayOneDecoration.color, isNull);

        // Future day (Apr 16) is disabled and does not close picker.
        await tester.tap(
          find.descendant(of: pickerFinder, matching: find.text('16')),
        );
        await tester.pumpAndSettle();
        expect(pickerFinder, findsOneWidget);

        // Switch to Year mode: future year absent, jump chip says 'This Month'.
        await tester.tap(find.byKey(const Key('calendar_mode_year')));
        await tester.pumpAndSettle();
        expect(find.text('This Month'), findsOneWidget);
        expect(
          find.descendant(of: pickerFinder, matching: find.text('2026')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: pickerFinder, matching: find.text('2027')),
          findsNothing,
        );

        // Pick 2026 -> transitions to Month 3x4 grid.
        await tester.tap(
          find.descendant(of: pickerFinder, matching: find.text('2026')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: pickerFinder, matching: find.text('Jan')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: pickerFinder, matching: find.text('Dec')),
          findsOneWidget,
        );

        // Future month (May 2026) is disabled and does not select/close.
        await tester.tap(
          find.descendant(of: pickerFinder, matching: find.text('May')),
        );
        await tester.pumpAndSettle();
        expect(pickerFinder, findsOneWidget);

        // Select Feb 2026 -> closes picker and updates ExpenseController.
        await tester.tap(
          find.descendant(of: pickerFinder, matching: find.text('Feb')),
        );
        await tester.pumpAndSettle();
        expect(pickerFinder, findsNothing);
        expect(expenseController.selectedMonth, DateTime(2026, 2));
        expect(find.text('February 2026'), findsOneWidget);
        expect(find.text('February lunch'), findsOneWidget);

        // Re-open, step back/forward in Day mode, pick Feb 10 -> updates selectedDate.
        await tester.tap(find.byKey(const Key('month_picker_trigger')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_prev_month')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: pickerFinder, matching: find.text('January 2026')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('calendar_next_month')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: pickerFinder, matching: find.text('10')),
        );
        await tester.pumpAndSettle();
        expect(pickerFinder, findsNothing);
        expect(expenseController.selectedMonth, DateTime(2026, 2));

        // Re-open -> Day 10 now has emerald pill; jump chip returns to April 2026.
        await tester.tap(find.byKey(const Key('month_picker_trigger')));
        await tester.pumpAndSettle();
        final dayTenBox = tester.widget<Container>(
          find
              .ancestor(
                of: find.descendant(
                  of: pickerFinder,
                  matching: find.text('10'),
                ),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (dayTenBox.decoration! as BoxDecoration).color,
          Theme.of(tester.element(pickerFinder)).colorScheme.primary,
        );

        await tester.tap(find.byKey(const Key('calendar_jump_today_chip')));
        await tester.pumpAndSettle();
        expect(pickerFinder, findsNothing);
        expect(expenseController.selectedMonth, DateTime(2026, 4));
        expect(find.text('April 2026'), findsOneWidget);
      },
    );

    testWidgets(
      'CompactCalendarPicker renders without overflow on 320x480 (1.3x), 840x1024, Light/Dark, and disableAnimations: true',
      (tester) async {
        final fixedNow = DateTime(2026, 9, 15, 12, 0);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        for (final ({
          Size size,
          double textScale,
          ThemeData theme,
          bool disableAnimations,
        }) variant in [
          (
            size: const Size(320, 480),
            textScale: 1.3,
            theme: AppTheme.light,
            disableAnimations: false,
          ),
          (
            size: const Size(320, 480),
            textScale: 1.3,
            theme: AppTheme.dark,
            disableAnimations: true,
          ),
          (
            size: const Size(840, 1024),
            textScale: 1.0,
            theme: AppTheme.dark,
            disableAnimations: false,
          ),
        ]) {
          tester.view.physicalSize = variant.size;
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = variant.textScale;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              FakeAccessibilityFeatures(
            disableAnimations: variant.disableAnimations,
          );

          DateTime? picked;
          await tester.pumpWidget(
            MaterialApp(
              theme: variant.theme,
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      key: const Key('open_picker_test_btn'),
                      onPressed: () async {
                        picked = await showCompactCalendarPicker(
                          context,
                          selectedMonth: DateTime(2026, 9),
                          currentDate: fixedNow,
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.byKey(const Key('open_picker_test_btn')));
          await tester.pumpAndSettle();

          final pickerFinder = find.byType(CompactCalendarPicker);
          expect(pickerFinder, findsOneWidget);
          expect(tester.takeException(), isNull);
          expect(tester.getSize(pickerFinder).width, lessThanOrEqualTo(380.0));

          if (variant.disableAnimations) {
            final switcher = tester.widget<AnimatedSwitcher>(
              find.descendant(
                of: pickerFinder,
                matching: find.byType(AnimatedSwitcher),
              ),
            );
            expect(switcher.duration, Duration.zero);
          }

          await tester.tap(find.byKey(const Key('calendar_mode_month')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const Key('calendar_mode_year')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const Key('calendar_mode_day')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(of: pickerFinder, matching: find.text('12')),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(picked, DateTime(2026, 9, 12));
        }
      },
    );
  });

  group('Phase 4: BudgetBanner & morphing states', () {
    testWidgets(
      'BudgetBanner renders noBudget CTA, onTrack, warning80, and exceeded100 with AnimatedContainer, TweenAnimationBuilder, and disableAnimations',
      (tester) async {
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(),
          now: () => fixedNow,
        );
        await expenseController.load();

        // In HomeShell, GlowCard remains unique (1) and set_budget_cta opens BudgetEditorContent.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlowCard), findsOneWidget);
        expect(find.byType(BudgetBanner), findsOneWidget);
        expect(find.text('Set a monthly budget'), findsOneWidget);
        expect(find.byKey(const Key('set_budget_cta')), findsOneWidget);

        await tester.tap(find.byKey(const Key('set_budget_cta')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('budget_editor_content')), findsOneWidget);
        Navigator.of(
          tester.element(find.byKey(const Key('budget_editor_content'))),
        ).pop();
        await tester.pumpAndSettle();

        // Direct state-by-state verification on BudgetBanner.
        var taps = 0;
        Future<void> pumpBanner(
          BudgetSummary summary, {
          bool disableAnimations = false,
        }) {
          return tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: disableAnimations),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: BudgetBanner(
                      summary: summary,
                      currency: AppCurrency.usd,
                      hideMoney: false,
                      onTap: () => taps++,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // onTrack (50%)
        await pumpBanner(
          BudgetSummary.evaluate(spentMinor: 50000, budgetMinor: 100000),
        );
        await tester.pumpAndSettle();
        expect(find.text('Monthly budget'), findsOneWidget);
        expect(find.text('50% used'), findsOneWidget);
        expect(find.text(r'$500.00 left'), findsOneWidget);
        expect(find.text(r'of $1,000.00 budget'), findsOneWidget);
        expect(find.byType(AnimatedContainer), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) => widget is TweenAnimationBuilder<double>,
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          closeTo(0.5, 0.001),
        );

        await tester.tap(find.byKey(const Key('budget_banner_card')));
        expect(taps, 1);

        // warning80 (80%)
        await pumpBanner(
          BudgetSummary.evaluate(spentMinor: 80000, budgetMinor: 100000),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Approaching monthly budget • 80% used'),
          findsOneWidget,
        );
        expect(find.text(r'$200.00 left'), findsOneWidget);

        // exceeded100 at exact 100%
        await pumpBanner(
          BudgetSummary.evaluate(spentMinor: 100000, budgetMinor: 100000),
        );
        await tester.pumpAndSettle();
        expect(find.text('Monthly budget reached • 100% used'), findsOneWidget);
        expect(find.text(r'$1,000.00 of $1,000.00 budget'), findsOneWidget);

        // exceeded100 over budget (125%)
        await pumpBanner(
          BudgetSummary.evaluate(spentMinor: 125000, budgetMinor: 100000),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(r'Over budget by $250.00 • 125% used'),
          findsOneWidget,
        );
        expect(find.text(r'$1,250.00 of $1,000.00 budget'), findsOneWidget);

        // disableAnimations: true uses Duration.zero on AnimatedContainer & TweenAnimationBuilder.
        await pumpBanner(
          BudgetSummary.evaluate(spentMinor: 85000, budgetMinor: 100000),
          disableAnimations: true,
        );
        final animatedBox = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(animatedBox.duration, Duration.zero);
        final tweenBuilder = tester.widget<TweenAnimationBuilder<double>>(
          find.byWidgetPredicate(
            (widget) => widget is TweenAnimationBuilder<double>,
          ),
        );
        expect(tweenBuilder.duration, Duration.zero);
      },
    );

    testWidgets(
      'BudgetBanner renders multi-billion IQD and multi-million USD on 320x480 (1.3x) without overflow and preserves HomeScreen FAB clearance',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final ({
          AppCurrency currency,
          int spentMinor,
          int budgetMinor,
          String expectedHeadline,
        }) variant in [
          (
            currency: AppCurrency.iqd,
            spentMinor: 105000000000,
            budgetMinor: 100000000000,
            expectedHeadline: 'Over budget by 5,000,000,000 IQD • 105% used',
          ),
          (
            currency: AppCurrency.usd,
            spentMinor: 10500000000,
            budgetMinor: 10000000000,
            expectedHeadline: r'Over budget by $5,000,000.00 • 105% used',
          ),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 480),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(20),
                    child: BudgetBanner(
                      summary: BudgetSummary.evaluate(
                        spentMinor: variant.spentMinor,
                        budgetMinor: variant.budgetMinor,
                      ),
                      currency: variant.currency,
                      hideMoney: false,
                      onTap: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text(variant.expectedHeadline), findsOneWidget);
        }

        // Verify HomeScreen scroll clearance with active BudgetBanner above FAB.
        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: 100000,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              for (var i = 1; i <= 10; i++)
                Expense(
                  id: i,
                  amountMinor: 5000,
                  category: ExpenseCategory.food,
                  date: DateTime(2026, 4, 1, 8, i),
                  note: 'Budget clearance item $i',
                ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollableFinder = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        final scrollableState = tester.state<ScrollableState>(scrollableFinder);
        scrollableState.position.jumpTo(
          scrollableState.position.maxScrollExtent,
        );
        await tester.pumpAndSettle();

        final lastTileFinder = find.byKey(const Key('expense_item_1'));
        final lastRect = tester.getRect(lastTileFinder);
        final fabRect = tester.getRect(
          find.byKey(const Key('add_expense_fab')),
        );
        expect(lastRect.bottom, lessThanOrEqualTo(fabRect.top));

        await tester.tap(lastTileFinder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Edit Expense'), findsOneWidget);
      },
    );

    testWidgets(
      'BudgetBanner noBudget (set_budget_cta) and onTrack pill render inside HomeScreen on 320x480 at 1.5x text scale without RenderFlex overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 45000,
                category: ExpenseCategory.food,
                date: fixedNow,
                note: 'Lunch',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        Future<void> pumpHomeScreen({required int? monthlyBudgetMinor}) {
          return tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 480),
                  textScaler: TextScaler.linear(1.5),
                ),
                child: Scaffold(
                  body: HomeScreen(
                    currency: AppCurrency.usd,
                    hideMoney: false,
                    expenseController: expenseController,
                    onAddExpense: () {},
                    onEditExpense: (_) {},
                    onDismissExpense: (_) {},
                    monthlyBudgetMinor: monthlyBudgetMinor,
                    onEditBudget: () {},
                  ),
                ),
              ),
            ),
          );
        }

        await pumpHomeScreen(monthlyBudgetMinor: null);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(BudgetBanner), findsOneWidget);
        expect(find.byKey(const Key('set_budget_cta')), findsOneWidget);
        expect(find.text('Set a monthly budget'), findsOneWidget);

        await pumpHomeScreen(monthlyBudgetMinor: 100000);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('45% used'), findsOneWidget);
        expect(find.text(r'$550.00 left'), findsOneWidget);
      },
    );
  });

  group('Phase 4: SettingsScreen, BudgetEditorSheet & Privacy Eye', () {
    testWidgets(
      'SettingsScreen displays Not set, adapts bottom sheet vs tablet dialog, validates inputs, persists, and clears budget',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final settingsRepo = FakeSettingsRepository(
          initial: const AppSettings(currency: AppCurrency.iqd),
        );
        final settingsController = SettingsController(repository: settingsRepo);
        await settingsController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(settingsController: settingsController),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to extracted SettingsScreen.
        await tester.tap(find.byKey(const Key('nav_tab_2')));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(
          find.byKey(const Key('settings_monthly_budget_card')),
          findsOneWidget,
        );
        expect(find.text('Not set'), findsOneWidget);
        expect(find.text('Set'), findsOneWidget);

        // Phone (< 600dp) opens modal BottomSheet without clear_budget_button.
        await tester.tap(find.byKey(const Key('settings_monthly_budget_card')));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(find.byKey(const Key('budget_editor_content')), findsOneWidget);
        expect(find.byKey(const Key('clear_budget_button')), findsNothing);

        // Invalid inputs rejected.
        for (final ({String input, String error}) invalid in [
          (input: '', error: 'Enter a valid whole-dinar amount'),
          (input: '0', error: 'Enter a valid whole-dinar amount'),
          (input: '125.5', error: 'Enter a valid whole-dinar amount'),
          (
            input: '100000000001',
            error: 'Maximum budget is 100,000,000,000 IQD',
          ),
        ]) {
          await tester.enterText(
            find.byKey(const Key('budget_amount_field')),
            invalid.input,
          );
          await tester.tap(find.byKey(const Key('save_budget_button')));
          await tester.pumpAndSettle();
          expect(find.text(invalid.error), findsOneWidget);
          expect(settingsController.monthlyBudgetMinor, isNull);
        }

        // Save valid budget -> updates SettingsScreen & persists across reloads.
        await tester.enterText(
          find.byKey(const Key('budget_amount_field')),
          '500000',
        );
        await tester.tap(find.byKey(const Key('save_budget_button')));
        await tester.pumpAndSettle();

        expect(find.byType(BudgetEditorContent), findsNothing);
        expect(settingsController.monthlyBudgetMinor, 500000);
        expect(find.text('500,000 IQD'), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);

        final reloadedController = SettingsController(repository: settingsRepo);
        await reloadedController.load();
        expect(reloadedController.monthlyBudgetMinor, 500000);

        // Tablet (>= 600dp) opens centered Dialog (maxWidth: 480) with Remove budget button.
        tester.view.physicalSize = const Size(840, 1024);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('settings_monthly_budget_card')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(
          tester
              .getSize(find.byKey(const Key('budget_editor_content')))
              .width,
          lessThanOrEqualTo(480.0),
        );
        expect(find.byKey(const Key('clear_budget_button')), findsOneWidget);

        // Remove budget clears state & persists null across reload.
        await tester.tap(find.byKey(const Key('clear_budget_button')));
        await tester.pumpAndSettle();

        expect(settingsController.monthlyBudgetMinor, isNull);
        expect(find.text('Not set'), findsOneWidget);

        final reloadedAfterClear = SettingsController(repository: settingsRepo);
        await reloadedAfterClear.load();
        expect(reloadedAfterClear.monthlyBudgetMinor, isNull);
      },
    );

    testWidgets(
      'Privacy Eye masks budget across BudgetBanner (keeping % used), SettingsScreen, and BudgetEditorSheet until tapped',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: 100000,
              hideMoney: true,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 80000,
                category: ExpenseCategory.bills,
                date: fixedNow,
                note: 'Rent',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Banner keeps % used visible while masking all dollar figures.
        expect(
          find.text('Approaching monthly budget • 80% used'),
          findsOneWidget,
        );
        expect(find.text('•••• left'), findsOneWidget);
        expect(find.text('of •••• budget'), findsOneWidget);
        expect(find.textContaining(r'$'), findsNothing);

        // SettingsScreen masks budget as ••••.
        await tester.tap(find.byKey(const Key('nav_tab_2')));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('settings_monthly_budget_card')),
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );
        expect(find.textContaining(r'$'), findsNothing);

        // BudgetEditorSheet masks existing budget until tapped; saving unrevealed preserves 100000.
        await tester.tap(find.byKey(const Key('settings_monthly_budget_card')));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('budget_amount_field')),
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );
        expect(find.text('1000.00'), findsNothing);

        await tester.tap(find.byKey(const Key('save_budget_button')));
        await tester.pumpAndSettle();
        expect(settingsController.monthlyBudgetMinor, 100000);

        // Re-open, tap masked field -> reveals pre-filled 1000.00, update to 1500.00.
        await tester.tap(find.byKey(const Key('settings_monthly_budget_card')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('budget_amount_field')));
        await tester.pumpAndSettle();
        expect(find.text('1000.00'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('budget_amount_field')),
          '1500.00',
        );
        await tester.tap(find.byKey(const Key('save_budget_button')));
        await tester.pumpAndSettle();
        expect(settingsController.monthlyBudgetMinor, 150000);
      },
    );
  });

  group('Phase 4: 80% / 100% threshold warning snackbars', () {
    testWidgets(
      'adding/editing expenses crossing 80% and 100% shows warning snackbars and combines cleanly with cross-month saves',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: 10000, // $100.00
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> tapFormSave() async {
          await tester.pump();
          final saveBtn = find.byKey(const Key('expense_save_button'));
          await tester.ensureVisible(saveBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveBtn);
          await tester.pumpAndSettle();
        }

        // 1. Add $80.00 in April -> crosses 80% (warning80).
        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '80.00',
        );
        await tapFormSave();

        expect(tester.takeException(), isNull);
        expect(
          find.text("Heads up: You've used 80% of your April 2026 budget."),
          findsOneWidget,
        );

        // Dismiss verified snackbar so it does not cover the expense list on 320x480.
        ScaffoldMessenger.of(
          tester.element(find.byType(HomeShell)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();

        // 2. Edit that expense from $80.00 to $100.00 -> crosses 100% (exceeded100).
        final id = expenseController.expenses.single.id!;
        final tileFinder = find.byKey(Key('expense_item_$id'));
        await tester.scrollUntilVisible(
          tileFinder,
          120,
          scrollable: find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(tileFinder);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '100.00',
        );
        await tapFormSave();

        expect(tester.takeException(), isNull);
        expect(
          find.text(
            "Budget limit reached: You've used 100% of your April 2026 budget.",
          ),
          findsOneWidget,
        );

        ScaffoldMessenger.of(
          tester.element(find.byType(HomeShell)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();

        // 3. Adding another $25.00 in April stays exceeded100 -> no new threshold snackbar.
        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '25.00',
        );
        await tapFormSave();
        expect(find.byType(SnackBar), findsNothing);

        // 4. Cross-month save in March 2026 for $120.00 -> combines Saved + Limit + View cleanly at 320x480 1.3x.
        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '120.00',
        );
        await tester.pump();
        final dateBtn = find.byKey(const Key('expense_date_button'));
        await tester.ensureVisible(dateBtn);
        await tester.pumpAndSettle();
        await tester.tap(dateBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tapFormSave();

        expect(tester.takeException(), isNull);
        expect(
          find.text(
            r"Saved to March 2026 • Budget limit reached: You've used 120% of your March 2026 budget. ($20.00 over)",
          ),
          findsOneWidget,
        );
        expect(find.text('View'), findsOneWidget);

        await tester.tap(find.text('View'));
        await tester.pumpAndSettle();
        expect(expenseController.selectedMonth, DateTime(2026, 3));
        final homeScrollable = tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          ),
        );
        homeScrollable.position.jumpTo(0.0);
        await tester.pumpAndSettle();
        expect(find.text('March 2026'), findsOneWidget);
      },
    );

    testWidgets(
      'threshold warning snackbars never leak monetary amounts when hideMoney is true and update live on Privacy Eye toggle',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: 10000, // $100.00
              hideMoney: true,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 5000,
                category: ExpenseCategory.food,
                date: fixedNow,
                note: 'Lunch',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Cross 80% (85%) while hideMoney == true.
        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '35.00',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(
          find.text("Heads up: You've used 85% of your April 2026 budget."),
          findsOneWidget,
        );
        expect(find.textContaining(r'$'), findsNothing);

        // Cross 100% (125%) while hideMoney == true -> omits ($25.00 over).
        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '40.00',
        );
        await tester.tap(find.byKey(const Key('expense_save_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            "Budget limit reached: You've used 125% of your April 2026 budget.",
          ),
          findsOneWidget,
        );
        expect(find.textContaining(r'$'), findsNothing);
        expect(find.textContaining('25.00'), findsNothing);

        // Toggle Privacy Eye OFF while snackbar is visible -> live updates to show ($25.00 over).
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pumpAndSettle();
        expect(
          find.text(
            r"Budget limit reached: You've used 125% of your April 2026 budget. ($25.00 over)",
          ),
          findsOneWidget,
        );

        // Toggle Privacy Eye back ON -> hides monetary amount while preserving 125%.
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pumpAndSettle();
        expect(
          find.text(
            "Budget limit reached: You've used 125% of your April 2026 budget.",
          ),
          findsOneWidget,
        );
        expect(find.textContaining(r'$'), findsNothing);
      },
    );
  });

  group('Phase 5: Interactive ChartScreen & Category Breakdown', () {
    testWidgets(
      'Chart tab renders RepaintBoundary-wrapped PieChart (no Opacity), center total, and sorted breakdown rows',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 1000,
                category: ExpenseCategory.transport,
                date: DateTime(2026, 4, 5),
                note: 'Bus',
              ),
              Expense(
                id: 2,
                amountMinor: 1200,
                category: ExpenseCategory.food,
                date: DateTime(2026, 4, 6),
                note: 'Lunch',
              ),
              Expense(
                id: 3,
                amountMinor: 1800,
                category: ExpenseCategory.food,
                date: DateTime(2026, 4, 7),
                note: 'Dinner',
              ),
              Expense(
                id: 4,
                amountMinor: 6000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 4, 8),
                note: 'Electricity',
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ChartScreen), findsOneWidget);
        expect(find.text('Spending Chart'), findsOneWidget);

        final pieFinder = find.byType(PieChart);
        expect(pieFinder, findsOneWidget);
        expect(
          find.ancestor(of: pieFinder, matching: find.byType(RepaintBoundary)),
          findsWidgets,
        );
        expect(
          find.descendant(
            of: find.byType(ChartScreen),
            matching: find.byType(Opacity),
          ),
          findsNothing,
        );

        // Donut center shows month total & total expense count.
        final donutCard = find.byKey(const Key('chart_donut_card'));
        expect(
          find.byKey(const ValueKey<String>('chart_center_total')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('Total')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text(r'$100.00')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('4 expenses')),
          findsOneWidget,
        );

        // Category rows are sorted descending by totalMinor: bills -> food -> transport.
        final billsRow = find.byKey(const Key('chart_category_row_bills'));
        final foodRow = find.byKey(const Key('chart_category_row_food'));
        final transportRow = find.byKey(
          const Key('chart_category_row_transport'),
        );
        expect(billsRow, findsOneWidget);
        expect(foodRow, findsOneWidget);
        expect(transportRow, findsOneWidget);

        expect(
          tester.getTopLeft(billsRow).dy,
          lessThan(tester.getTopLeft(foodRow).dy),
        );
        expect(
          tester.getTopLeft(foodRow).dy,
          lessThan(tester.getTopLeft(transportRow).dy),
        );

        expect(
          find.descendant(of: billsRow, matching: find.text('60%')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: foodRow, matching: find.text('30%')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: transportRow, matching: find.text('10%')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tapping breakdown rows, PieChart slices, donut center, and card background selects and deselects in sync',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 6000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 4, 2),
              ),
              Expense(
                id: 2,
                amountMinor: 3000,
                category: ExpenseCategory.food,
                date: DateTime(2026, 4, 3),
              ),
              Expense(
                id: 3,
                amountMinor: 1000,
                category: ExpenseCategory.transport,
                date: DateTime(2026, 4, 4),
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();

        final donutCard = find.byKey(const Key('chart_donut_card'));
        final foodRow = find.byKey(const Key('chart_category_row_food'));

        // 1. Tap breakdown row -> selects category and updates donut center.
        await tester.ensureVisible(foodRow);
        await tester.pumpAndSettle();
        await tester.tap(foodRow);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_food')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('Food')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text(r'$30.00')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('30%')),
          findsOneWidget,
        );

        // 2. Tap same breakdown row again -> resets to month total.
        await tester.tap(foodRow);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_total')),
          findsOneWidget,
        );

        // 3. Tap PieChart slice (bills is 60% starting at -90 deg, so 3 o'clock is inside bills).
        final pieFinder = find.byType(PieChart);
        final pieCenter = tester.getCenter(pieFinder);
        final pieSize = tester.getSize(pieFinder);
        final billsSlicePoint = pieCenter + Offset(pieSize.width * 0.37, 0);

        await tester.tapAt(billsSlicePoint);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_bills')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('Bills')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('60%')),
          findsOneWidget,
        );

        // 4. Tap same PieChart slice again -> deselects back to month total.
        await tester.tapAt(billsSlicePoint);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_total')),
          findsOneWidget,
        );

        // 5. Select row then tap empty donut center -> resets to month total.
        await tester.tap(foodRow);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_food')),
          findsOneWidget,
        );
        await tester.tapAt(pieCenter);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_total')),
          findsOneWidget,
        );

        // 6. Select row then tap empty card background -> resets to month total.
        await tester.tap(foodRow);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_food')),
          findsOneWidget,
        );
        await tester.ensureVisible(donutCard);
        await tester.pumpAndSettle();
        await tester.tapAt(
          tester.getTopLeft(donutCard) + const Offset(12, 12),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_total')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Privacy Eye masks donut center total, selected category amount, and row amounts while keeping percentages visible and updating live',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              hideMoney: true,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 6000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 4, 2),
              ),
              Expense(
                id: 2,
                amountMinor: 4000,
                category: ExpenseCategory.food,
                date: DateTime(2026, 4, 3),
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();

        final chartFinder = find.byType(ChartScreen);
        final donutCard = find.byKey(const Key('chart_donut_card'));
        final billsRow = find.byKey(const Key('chart_category_row_bills'));
        final foodRow = find.byKey(const Key('chart_category_row_food'));

        // All amounts masked, percentages remain visible.
        expect(
          find.descendant(of: chartFinder, matching: find.textContaining(r'$')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: donutCard,
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: billsRow,
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: billsRow, matching: find.text('60%')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: foodRow,
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: foodRow, matching: find.text('40%')),
          findsOneWidget,
        );

        // Selecting a category masks its center amount while preserving % share.
        await tester.tap(billsRow);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: donutCard, matching: find.text('Bills')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: donutCard,
            matching: find.text(MoneyFormatter.maskedPlaceholder),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('60%')),
          findsOneWidget,
        );

        // Toggling Privacy Eye OFF reveals amounts live.
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: donutCard, matching: find.text(r'$60.00')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: billsRow, matching: find.text(r'$60.00')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: foodRow, matching: find.text(r'$40.00')),
          findsOneWidget,
        );

        // Toggling Privacy Eye back ON masks amounts live again.
        await tester.tap(find.byKey(const Key('privacy_eye_button')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: chartFinder, matching: find.textContaining(r'$')),
          findsNothing,
        );
        expect(
          find.descendant(of: donutCard, matching: find.text('60%')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'MonthSwitcher prev/next and calendar picker sync selectedMonth with Home, clear selection, and show empty state CTA',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 5000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 4, 8),
              ),
              Expense(
                id: 2,
                amountMinor: 2500,
                category: ExpenseCategory.transport,
                date: DateTime(2026, 2, 10),
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeShell(
              settingsController: settingsController,
              expenseController: expenseController,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to Chart and select a category.
        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('chart_category_row_bills')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_bills')),
          findsOneWidget,
        );

        final chartSwitcher = find.byKey(const Key('chart_month_switcher'));
        final prevBtn = find.descendant(
          of: chartSwitcher,
          matching: find.byKey(const Key('month_prev_button')),
        );
        final nextBtn = find.descendant(
          of: chartSwitcher,
          matching: find.byKey(const Key('month_next_button')),
        );
        final pickerTrigger = find.descendant(
          of: chartSwitcher,
          matching: find.byKey(const Key('month_picker_trigger')),
        );

        // Switch to March 2026 (empty month) -> clears selection & renders empty state.
        await tester.tap(prevBtn);
        await tester.pumpAndSettle();

        expect(expenseController.selectedMonth, DateTime(2026, 3));
        expect(
          find.byKey(const ValueKey<String>('chart_center_selected_bills')),
          findsNothing,
        );
        expect(find.byKey(const Key('chart_empty_state')), findsOneWidget);
        expect(find.text('No spending in March 2026'), findsOneWidget);
        expect(
          find.byKey(const Key('chart_empty_add_expense_button')),
          findsOneWidget,
        );
        expect(find.text('Add expense'), findsOneWidget);

        // Switch back to Home tab -> Home shows synced March 2026.
        await tester.tap(find.byKey(const Key('nav_tab_0')));
        await tester.pumpAndSettle();
        expect(find.text('March 2026'), findsOneWidget);

        // Return to Chart and verify empty-state CTA opens ExpenseFormContent.
        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('chart_empty_add_expense_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ExpenseFormContent), findsOneWidget);
        expect(find.text('Add Expense'), findsOneWidget);
        Navigator.of(
          tester.element(find.byType(ExpenseFormContent)),
        ).pop();
        await tester.pumpAndSettle();

        // Use calendar picker on Chart to jump to February 2026.
        await tester.tap(pickerTrigger);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_prev_month')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();

        expect(expenseController.selectedMonth, DateTime(2026, 2));
        expect(
          find.byKey(const Key('chart_category_row_transport')),
          findsOneWidget,
        );

        // Use next button to return to March 2026 empty state.
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
        expect(expenseController.selectedMonth, DateTime(2026, 3));
        expect(find.text('No spending in March 2026'), findsOneWidget);
      },
    );

    testWidgets(
      'multi-billion IQD and multi-million USD totals render without RenderFlex overflow on 320x480 at 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);

        for (final variant in <({
          AppCurrency currency,
          int billsMinor,
          int foodMinor,
          String expectedTotal,
          String expectedBills,
        })>[
          (
            currency: AppCurrency.iqd,
            billsMinor: 120000000000,
            foodMinor: 35000000000,
            expectedTotal: '155,000,000,000 IQD',
            expectedBills: '120,000,000,000 IQD',
          ),
          (
            currency: AppCurrency.usd,
            billsMinor: 1234567890,
            foodMinor: 200000000,
            expectedTotal: r'$14,345,678.90',
            expectedBills: r'$12,345,678.90',
          ),
        ]) {
          final settingsController = SettingsController(
            repository: FakeSettingsRepository(
              initial: AppSettings(currency: variant.currency),
            ),
          );
          await settingsController.load();

          final expenseController = ExpenseController(
            repository: FakeExpenseRepository(
              initialExpenses: <Expense>[
                Expense(
                  id: 1,
                  amountMinor: variant.billsMinor,
                  category: ExpenseCategory.bills,
                  date: fixedNow,
                ),
                Expense(
                  id: 2,
                  amountMinor: variant.foodMinor,
                  category: ExpenseCategory.food,
                  date: fixedNow,
                ),
              ],
            ),
            now: () => fixedNow,
          );
          await expenseController.load();

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 480),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: HomeShell(
                  key: ValueKey<AppCurrency>(variant.currency),
                  settingsController: settingsController,
                  expenseController: expenseController,
                  clock: () => fixedNow,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('nav_tab_1')));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text(variant.expectedTotal), findsOneWidget);

          final billsRow = find.byKey(const Key('chart_category_row_bills'));
          await tester.scrollUntilVisible(
            billsRow,
            120,
            scrollable: find.descendant(
              of: find.byType(ChartScreen),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.descendant(
              of: billsRow,
              matching: find.text(variant.expectedBills),
            ),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets(
      'tablet portrait (840x1024) and landscape (1024x768), dark mode, and disableAnimations settle cleanly with zero overflow',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixedNow = DateTime(2026, 4, 15, 12, 0);
        final settingsController = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              themeMode: ThemeMode.dark,
            ),
          ),
        );
        await settingsController.load();

        final expenseController = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: <Expense>[
              Expense(
                id: 1,
                amountMinor: 7000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 4, 4),
              ),
              Expense(
                id: 2,
                amountMinor: 3000,
                category: ExpenseCategory.food,
                date: DateTime(2026, 4, 6),
              ),
            ],
          ),
          now: () => fixedNow,
        );
        await expenseController.load();

        Future<void> verifyTabletViewport(Size size) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: ThemeMode.dark,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  disableAnimations: true,
                ),
                child: HomeShell(
                  key: ValueKey<Size>(size),
                  settingsController: settingsController,
                  expenseController: expenseController,
                  clock: () => fixedNow,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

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
          expect(find.byType(FloatingNavBar), findsNothing);
          expect(find.byKey(const Key('add_expense_fab')), findsNothing);

          await tester.tap(find.byKey(const Key('rail_destination_1')));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            Theme.of(tester.element(find.byType(ChartScreen))).brightness,
            Brightness.dark,
          );

          final donutRect = tester.getRect(
            find.byKey(const Key('chart_donut_card')),
          );
          final switcherRect = tester.getRect(
            find.byKey(const Key('chart_month_switcher')),
          );
          final billsRowRect = tester.getRect(
            find.byKey(const Key('chart_category_row_bills')),
          );

          // Left column (MonthSwitcher + Donut) sits beside Right column (Breakdown).
          expect(donutRect.right, lessThan(billsRowRect.left));
          expect(switcherRect.right, lessThan(billsRowRect.left));

          // Selecting & deselecting with disableAnimations settles immediately.
          await tester.tap(find.byKey(const Key('chart_category_row_bills')));
          await tester.pump();
          expect(
            find.byKey(const ValueKey<String>('chart_center_selected_bills')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('chart_category_row_bills')));
          await tester.pump();
          expect(
            find.byKey(const ValueKey<String>('chart_center_total')),
            findsOneWidget,
          );

          // Empty month in dark mode & tablet renders cleanly.
          await tester.tap(
            find.descendant(
              of: find.byKey(const Key('chart_month_switcher')),
              matching: find.byKey(const Key('month_prev_button')),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('No spending in March 2026'), findsOneWidget);

          // Restore April for the next viewport pass.
          await tester.tap(
            find.descendant(
              of: find.byKey(const Key('chart_month_switcher')),
              matching: find.byKey(const Key('month_next_button')),
            ),
          );
          await tester.pumpAndSettle();
        }

        await verifyTabletViewport(const Size(840, 1024));
        await verifyTabletViewport(const Size(1024, 768));
      },
    );
  });
}
