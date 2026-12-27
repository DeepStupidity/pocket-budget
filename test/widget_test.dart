import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/app.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/screens/home_shell.dart';
import 'package:pocket_budget/screens/splash_screen.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:pocket_budget/theme/app_theme.dart';
import 'package:pocket_budget/widgets/animated_money_text.dart';
import 'package:pocket_budget/widgets/glow_card.dart';

import 'fakes/fake_settings_repository.dart';

void main() {
  testWidgets(
    'splash reveal transitions to onboarding, saves IQD, and shows luminous HomeShell card',
    (tester) async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);
      await controller.load();

      await tester.pumpWidget(PocketBudgetApp(settingsController: controller));

      // Frame 1 shows SplashScreen with brand emblem copy.
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('Pocket Budget'), findsOneWidget);
      expect(find.text('Private • Offline • Simple'), findsOneWidget);
      expect(find.text('Choose your currency'), findsNothing);

      // Advance past splash duration and AnimatedSwitcher transition.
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
    'pre-selected USD transitions past splash to HomeShell and switches to dark theme tokens',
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

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('US Dollar (USD)'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(controller.themeMode, ThemeMode.dark);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      final context = tester.element(find.byType(NavigationBar));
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
                      duration: const Duration(milliseconds: 400),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // IQD integer formatting + tabularFigures check.
        await pumpMoney(amountMinor: 25000, currency: AppCurrency.iqd);
        expect(find.text('25,000 IQD'), findsOneWidget);
        final iqdText = tester.widget<Text>(find.text('25,000 IQD'));
        expect(
          iqdText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Morph IQD across integer updates.
        await pumpMoney(amountMinor: 45000, currency: AppCurrency.iqd);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('25,000 IQD'), findsNothing);
        expect(find.text('45,000 IQD'), findsNothing);
        expect(find.textContaining(' IQD'), findsOneWidget);
        final midIqd = tester.widget<Text>(find.textContaining(' IQD')).data!;
        expect(RegExp(r'^\d[\d,]* IQD$').hasMatch(midIqd), isTrue);

        await tester.pumpAndSettle();
        expect(find.text('45,000 IQD'), findsOneWidget);

        // USD integer cents formatting + tabularFigures check.
        await pumpMoney(amountMinor: 1250, currency: AppCurrency.usd);
        await tester.pumpAndSettle();
        expect(find.text(r'$12.50'), findsOneWidget);
        final usdText = tester.widget<Text>(find.text(r'$12.50'));
        expect(
          usdText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Morph USD across integer cent updates without floating-point artifacts.
        await pumpMoney(amountMinor: 3250, currency: AppCurrency.usd);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text(r'$12.50'), findsNothing);
        expect(find.text(r'$32.50'), findsNothing);
        final midUsd = tester.widget<Text>(find.textContaining(r'$')).data!;
        expect(RegExp(r'^\$\d+\.\d{2}$').hasMatch(midUsd), isTrue);

        await tester.pumpAndSettle();
        expect(find.text(r'$32.50'), findsOneWidget);

        // With disableAnimations: true, updates jump immediately without tween frames.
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
      'SplashScreen with disableAnimations skips entrance animation for skipDelay and zero duration',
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

        // Pulse runs when animations are enabled.
        await tester.pumpWidget(buildCard(disableAnimations: false));
        final initialAlpha = readShadowAlpha();
        expect(initialAlpha, closeTo(0.14, 0.01));

        await tester.pump(const Duration(milliseconds: 600));
        final midPulseAlpha = readShadowAlpha();
        expect(midPulseAlpha, greaterThan(initialAlpha));

        // Switching disableAnimations to true stops the repeating pulse so pumpAndSettle finishes.
        await tester.pumpWidget(buildCard(disableAnimations: true));
        await tester.pumpAndSettle();
        expect(readShadowAlpha(), closeTo(0.20, 0.01));

        await tester.pump(const Duration(milliseconds: 600));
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
        // Child (120x48) + padding (32x32) + border (2x2) = 154x82.
        expect(size.width, closeTo(154.0, 2.0));
        expect(size.height, closeTo(82.0, 2.0));
      },
    );

    test('PocketThemeTokens.copyWith and lerp preserve and interpolate all 10 tokens', () {
      const light = PocketThemeTokens.light;
      const dark = PocketThemeTokens.dark;

      final copied = light.copyWith(
        heroBackground: dark.heroBackground,
        heroForeground: dark.heroForeground,
        heroMuted: dark.heroMuted,
        glowAccent: dark.glowAccent,
        cardBorder: dark.cardBorder,
        subtleSurface: dark.subtleSurface,
        warningColor: dark.warningColor,
        warningSurface: dark.warningSurface,
        dangerColor: dark.dangerColor,
        dangerSurface: dark.dangerSurface,
      );

      expect(copied.heroBackground, dark.heroBackground);
      expect(copied.heroForeground, dark.heroForeground);
      expect(copied.heroMuted, dark.heroMuted);
      expect(copied.glowAccent, dark.glowAccent);
      expect(copied.cardBorder, dark.cardBorder);
      expect(copied.subtleSurface, dark.subtleSurface);
      expect(copied.warningColor, dark.warningColor);
      expect(copied.warningSurface, dark.warningSurface);
      expect(copied.dangerColor, dark.dangerColor);
      expect(copied.dangerSurface, dark.dangerSurface);

      final partial = light.copyWith(glowAccent: const Color(0xFF00FFAA));
      expect(partial.glowAccent, const Color(0xFF00FFAA));
      expect(partial.heroBackground, light.heroBackground);
      expect(partial.dangerSurface, light.dangerSurface);

      final unchanged = light.lerp(null, 0.5);
      expect(unchanged, light);

      final atZero = light.lerp(dark, 0.0);
      expect(atZero.heroBackground, light.heroBackground);
      expect(atZero.heroForeground, light.heroForeground);
      expect(atZero.heroMuted, light.heroMuted);
      expect(atZero.glowAccent, light.glowAccent);
      expect(atZero.cardBorder, light.cardBorder);
      expect(atZero.subtleSurface, light.subtleSurface);
      expect(atZero.warningColor, light.warningColor);
      expect(atZero.warningSurface, light.warningSurface);
      expect(atZero.dangerColor, light.dangerColor);
      expect(atZero.dangerSurface, light.dangerSurface);

      final atOne = light.lerp(dark, 1.0);
      expect(atOne.heroBackground, dark.heroBackground);
      expect(atOne.heroForeground, dark.heroForeground);
      expect(atOne.heroMuted, dark.heroMuted);
      expect(atOne.glowAccent, dark.glowAccent);
      expect(atOne.cardBorder, dark.cardBorder);
      expect(atOne.subtleSurface, dark.subtleSurface);
      expect(atOne.warningColor, dark.warningColor);
      expect(atOne.warningSurface, dark.warningSurface);
      expect(atOne.dangerColor, dark.dangerColor);
      expect(atOne.dangerSurface, dark.dangerSurface);

      final mid = light.lerp(dark, 0.5);
      expect(
        mid.heroBackground,
        Color.lerp(light.heroBackground, dark.heroBackground, 0.5),
      );
      expect(
        mid.heroForeground,
        Color.lerp(light.heroForeground, dark.heroForeground, 0.5),
      );
      expect(mid.heroMuted, Color.lerp(light.heroMuted, dark.heroMuted, 0.5));
      expect(
        mid.glowAccent,
        Color.lerp(light.glowAccent, dark.glowAccent, 0.5),
      );
      expect(
        mid.cardBorder,
        Color.lerp(light.cardBorder, dark.cardBorder, 0.5),
      );
      expect(
        mid.subtleSurface,
        Color.lerp(light.subtleSurface, dark.subtleSurface, 0.5),
      );
      expect(
        mid.warningColor,
        Color.lerp(light.warningColor, dark.warningColor, 0.5),
      );
      expect(
        mid.warningSurface,
        Color.lerp(light.warningSurface, dark.warningSurface, 0.5),
      );
      expect(
        mid.dangerColor,
        Color.lerp(light.dangerColor, dark.dangerColor, 0.5),
      );
      expect(
        mid.dangerSurface,
        Color.lerp(light.dangerSurface, dark.dangerSurface, 0.5),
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

        // Advance 400ms into the 1100ms splash, then toggle disableAnimations on.
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SplashScreen), findsOneWidget);

        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Still on SplashScreen, immediately settled, waiting for remaining ~700ms.
        expect(find.byType(SplashScreen), findsOneWidget);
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
