import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/app.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/state/settings_controller.dart';

import 'fakes/fake_settings_repository.dart';

void main() {
  testWidgets('first launch shows currency picker and saves IQD choice', (
    tester,
  ) async {
    final repo = FakeSettingsRepository();
    final controller = SettingsController(repository: repo);
    await controller.load();

    await tester.pumpWidget(PocketBudgetApp(settingsController: controller));

    expect(find.text('Choose your currency'), findsOneWidget);
    final continueButton = find.byKey(const Key('onboarding_continue_button'));
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

    await tester.tap(find.byKey(const Key('currency_option_IQD')));
    await tester.pump();
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);

    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(find.text('0 IQD'), findsOneWidget);
    expect(find.text('Choose your currency'), findsNothing);
    expect(controller.currency, AppCurrency.iqd);
  });

  testWidgets('skips onboarding when currency was already chosen and switches theme', (
    tester,
  ) async {
    final repo = FakeSettingsRepository(
      initial: const AppSettings(currency: AppCurrency.usd),
    );
    final controller = SettingsController(repository: repo);
    await controller.load();

    await tester.pumpWidget(PocketBudgetApp(settingsController: controller));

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
  });
}
