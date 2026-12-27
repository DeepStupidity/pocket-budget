import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/app.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/screens/home_shell.dart';
import 'package:pocket_budget/screens/splash_screen.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:pocket_budget/theme/app_theme.dart';
import 'package:pocket_budget/widgets/animated_money_text.dart';
import 'package:pocket_budget/widgets/brand_emblem.dart';
import 'package:pocket_budget/widgets/floating_nav_bar.dart';
import 'package:pocket_budget/widgets/glow_card.dart';
import 'package:pocket_budget/widgets/staggered_entrance.dart';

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
          final opacity = tester.widget<Opacity>(
            find
                .ancestor(
                  of: find.text('Pocket Budget'),
                  matching: find.byType(Opacity),
                )
                .first,
          );
          final transform = tester.widget<Transform>(
            find
                .ancestor(
                  of: find.text('Pocket Budget'),
                  matching: find.byType(Transform),
                )
                .first,
          );

          expect(opacity.opacity, 1.0);
          expect(transform.transform.getMaxScaleOnAxis(), 1.0);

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

        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('Pocket Budget'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(opacity.opacity, 1.0);
        expect(finishCount, 0);

        await tester.pump(splashDuration);
        await tester.pumpAndSettle();
        expect(finishCount, 1);
      },
    );

    testWidgets(
      'GlowCard repeating pulse animates when enabled and stops cleanly when disableAnimations is true',
      (tester) async {
        Widget buildCard({required bool disableAnimations}) {
          return MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: const Scaffold(
                body: Center(
                  child: GlowCard(
                    enableGlowPulse: true,
                    glowPulseCycles: null,
                    glowOpacity: 0.20,
                    pulseDuration: Duration(milliseconds: 1200),
                    child: SizedBox(width: 120, height: 48),
                  ),
                ),
              ),
            ),
          );
        }

        double readShadowAlpha() {
          final container = tester.widget<AnimatedContainer>(
            find.descendant(
              of: find.byType(GlowCard),
              matching: find.byType(AnimatedContainer),
            ),
          );
          final decoration = container.decoration! as BoxDecoration;
          return decoration.boxShadow!.first.color.a;
        }

        await tester.pumpWidget(buildCard(disableAnimations: false));
        final initialAlpha = readShadowAlpha();
        expect(initialAlpha, closeTo(0.14, 0.01));

        await tester.pump(const Duration(milliseconds: 600));
        final midPulseAlpha = readShadowAlpha();
        expect(midPulseAlpha, greaterThan(initialAlpha));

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
  });
}
