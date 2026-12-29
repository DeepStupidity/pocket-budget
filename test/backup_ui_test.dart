import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_budget/app.dart';
import 'package:pocket_budget/data/backup_codec.dart';
import 'package:pocket_budget/data/backup_file_gateway.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/models/backup_data.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/screens/home_shell.dart';
import 'package:pocket_budget/screens/onboarding_screen.dart';
import 'package:pocket_budget/state/expense_controller.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:pocket_budget/utils/formatters.dart';

import 'fakes/fake_expense_repository.dart';
import 'fakes/fake_settings_repository.dart';

class _TestBackupFileGateway implements BackupFileGateway {
  bool saveResult = true;
  Object? saveError;
  String? lastSavedContents;
  int saveCallCount = 0;

  String? pickedContents;
  Object? pickError;

  @override
  Future<bool> saveBackupFile({
    required String suggestedFileName,
    required String contents,
  }) async {
    saveCallCount++;
    if (saveError != null) throw saveError!;
    if (!saveResult) return false;
    lastSavedContents = contents;
    return true;
  }

  @override
  Future<String?> pickBackupFile() async {
    if (pickError != null) throw pickError!;
    return pickedContents;
  }
}

Future<void> _openSettingsTab(WidgetTester tester) async {
  final settingsTab = find.text('Settings');
  await tester.tap(settingsTab.last);
  await tester.pumpAndSettle();
}

void main() {
  group('Backup & Restore UI flows', () {
    testWidgets(
      'Settings Export warns about unencrypted file, handles cancel/error without success message, and saves on confirm',
      (tester) async {
        final settings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.iqd,
              monthlyBudgetMinor: 500000,
            ),
          ),
        );
        await settings.load();

        final expenses = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: [
              Expense(
                id: 1,
                amountMinor: 25000,
                category: ExpenseCategory.food,
                date: DateTime(2026, 12, 20),
                note: 'Dinner',
              ),
              Expense(
                id: 2,
                amountMinor: 15000,
                category: ExpenseCategory.transport,
                date: DateTime(2026, 12, 21),
                note: 'Taxi',
              ),
            ],
          ),
        );
        await expenses.load();

        final gateway = _TestBackupFileGateway();

        await tester.pumpWidget(
          PocketBudgetApp(
            settingsController: settings,
            expenseController: expenses,
            backupFileGateway: gateway,
            showSplash: false,
          ),
        );
        await tester.pumpAndSettle();
        await _openSettingsTab(tester);

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_export_backup_tile')),
          200,
          scrollable: find.byType(Scrollable).last,
        );

        // 1. Tap export -> unencrypted warning dialog appears; file saver NOT called yet.
        await tester.tap(find.byKey(const Key('settings_export_backup_tile')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('export_warning_dialog')), findsOneWidget);
        expect(find.textContaining('not encrypted'), findsOneWidget);
        expect(gateway.saveCallCount, 0);

        // 2. Confirm warning, but user cancels Android file saver -> NO success snackbar.
        gateway.saveResult = false;
        await tester.tap(find.byKey(const Key('export_confirm_button')));
        await tester.pumpAndSettle();

        expect(gateway.saveCallCount, 1);
        expect(find.textContaining('Backup saved'), findsNothing);

        // 3. Confirm warning, but saving fails -> error dialog shown, NO success snackbar.
        gateway.saveResult = true;
        gateway.saveError = const BackupStorageException('Disk full');
        await tester.tap(find.byKey(const Key('settings_export_backup_tile')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_confirm_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('backup_error_dialog')), findsOneWidget);
        expect(find.text('Disk full'), findsOneWidget);
        expect(find.textContaining('Backup saved'), findsNothing);

        await tester.tap(find.byKey(const Key('backup_error_ok_button')));
        await tester.pumpAndSettle();

        // 4. Confirm warning and save succeeds -> snackbar shows count only (no amounts).
        gateway.saveError = null;
        gateway.saveResult = true;
        await tester.tap(find.byKey(const Key('settings_export_backup_tile')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_confirm_button')));
        await tester.pumpAndSettle();

        expect(find.text('Backup saved (2 expenses)'), findsOneWidget);
        expect(gateway.lastSavedContents, isNotNull);
      },
    );

    testWidgets(
      'Settings Import respects Privacy Eye (hides amounts), previews expense count, and replaces only after confirm',
      (tester) async {
        final settings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: 40000,
              hideMoney: true,
            ),
          ),
        );
        await settings.load();

        final expenses = ExpenseController(
          repository: FakeExpenseRepository(
            initialExpenses: [
              Expense(
                id: 1,
                amountMinor: 1200,
                category: ExpenseCategory.food,
                date: DateTime(2026, 12, 1),
                note: 'Old coffee',
              ),
            ],
          ),
        );
        await expenses.load();

        final backupJson = BackupCodec.encode(
          BackupData(
            formatVersion: 1,
            exportedAt: DateTime.utc(2026, 12, 28),
            currency: AppCurrency.usd,
            monthlyBudgetMinor: 75000, // $750.00 — must NOT appear when hideMoney is on!
            expenses: [
              Expense(
                amountMinor: 2500,
                category: ExpenseCategory.food,
                date: DateTime(2026, 12, 15),
                note: 'Restored Lunch',
              ),
              Expense(
                amountMinor: 5000,
                category: ExpenseCategory.bills,
                date: DateTime(2026, 12, 16),
                note: 'Restored Internet',
              ),
            ],
          ),
        );

        final gateway = _TestBackupFileGateway()..pickedContents = backupJson;

        await tester.pumpWidget(
          PocketBudgetApp(
            settingsController: settings,
            expenseController: expenses,
            backupFileGateway: gateway,
            showSplash: false,
          ),
        );
        await tester.pumpAndSettle();
        await _openSettingsTab(tester);

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_import_backup_tile')),
          200,
          scrollable: find.byType(Scrollable).last,
        );

        // Tap Import -> preview dialog shows count, masks budget with ••••, does NOT show $750.00.
        await tester.tap(find.byKey(const Key('settings_import_backup_tile')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('import_confirm_dialog')), findsOneWidget);
        expect(find.text('2 expenses'), findsOneWidget);
        expect(find.text(MoneyFormatter.maskedPlaceholder), findsWidgets);
        expect(find.textContaining('750'), findsNothing);
        expect(find.textContaining('25.00'), findsNothing);

        // Cancel -> nothing changed.
        await tester.tap(find.byKey(const Key('import_cancel_button')));
        await tester.pumpAndSettle();
        expect(expenses.expenses.length, 1);
        expect(expenses.expenses.first.note, 'Old coffee');
        expect(settings.monthlyBudgetMinor, 40000);

        // Tap Import again and confirm -> data replaced atomically!
        await tester.tap(find.byKey(const Key('settings_import_backup_tile')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('import_confirm_button')));
        await tester.pumpAndSettle();

        expect(expenses.expenses.length, 2);
        expect(settings.monthlyBudgetMinor, 75000);
        expect(find.text('Restored 2 expenses'), findsOneWidget);
        expect(find.textContaining('750'), findsNothing);
      },
    );

    testWidgets(
      'Fresh install OnboardingScreen lets the user restore a backup directly into HomeShell',
      (tester) async {
        final settings = SettingsController(
          repository: FakeSettingsRepository(),
        );
        await settings.load();

        final expenses = ExpenseController(
          repository: FakeExpenseRepository(),
        );
        await expenses.load();

        final backupJson = BackupCodec.encode(
          BackupData(
            formatVersion: 1,
            exportedAt: DateTime.utc(2026, 12, 28),
            currency: AppCurrency.usd,
            monthlyBudgetMinor: 60000,
            expenses: [
              Expense(
                amountMinor: 1999,
                category: ExpenseCategory.shopping,
                date: DateTime(2026, 12, 22),
                note: 'Headphones',
              ),
            ],
          ),
        );

        final gateway = _TestBackupFileGateway()..pickedContents = backupJson;

        await tester.pumpWidget(
          PocketBudgetApp(
            settingsController: settings,
            expenseController: expenses,
            backupFileGateway: gateway,
            showSplash: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingScreen), findsOneWidget);
        final restoreBtn = find.byKey(
          const Key('onboarding_restore_backup_button'),
        );
        expect(restoreBtn, findsOneWidget);

        await tester.ensureVisible(restoreBtn);
        await tester.tap(restoreBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('import_confirm_dialog')), findsOneWidget);
        expect(find.text('1 expense'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('import_confirm_dialog')),
            matching: find.text('US Dollar (USD)'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('import_confirm_button')));
        await tester.pumpAndSettle();

        expect(find.byType(HomeShell), findsOneWidget);
        expect(settings.currency, AppCurrency.usd);
        expect(settings.monthlyBudgetMinor, 60000);
        expect(expenses.expenses.length, 1);
        expect(expenses.expenses.first.note, 'Headphones');
      },
    );

    testWidgets(
      'Tablet Settings layout renders Backup & Restore cleanly with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(840, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final settings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.iqd),
          ),
        );
        await settings.load();
        final expenses = ExpenseController(
          repository: FakeExpenseRepository(),
        );
        await expenses.load();

        await tester.pumpWidget(
          PocketBudgetApp(
            settingsController: settings,
            expenseController: expenses,
            backupFileGateway: _TestBackupFileGateway(),
            showSplash: false,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('rail_destination_2')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('settings_backup_card')), findsOneWidget);
        expect(
          find.byKey(const Key('settings_export_backup_tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_import_backup_tile')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
