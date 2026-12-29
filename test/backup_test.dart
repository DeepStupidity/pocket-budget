import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocket_budget/data/backup_file_gateway.dart';
import 'package:pocket_budget/data/backup_service.dart';
import 'package:pocket_budget/data/expense_repository.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/models/backup_data.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/state/expense_controller.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes/fake_settings_repository.dart';

class _InMemoryBackupFileGateway implements BackupFileGateway {
  String? savedFileName;
  String? savedContents;
  bool nextSaveResult = true;
  Object? saveError;

  String? nextPickedContents;
  Object? pickError;
  int saveCalls = 0;

  @override
  Future<bool> saveBackupFile({
    required String suggestedFileName,
    required String contents,
  }) async {
    saveCalls++;
    if (saveError != null) throw saveError!;
    if (!nextSaveResult) return false;
    savedFileName = suggestedFileName;
    savedContents = contents;
    return true;
  }

  @override
  Future<String?> pickBackupFile() async {
    if (pickError != null) throw pickError!;
    return nextPickedContents;
  }
}

class _FailingBudgetSettingsRepository extends FakeSettingsRepository {
  _FailingBudgetSettingsRepository({
    super.initial,
    this.failSaveMonthlyBudget = false,
  });

  bool failSaveMonthlyBudget;

  @override
  Future<void> saveMonthlyBudget(int? monthlyBudgetMinor) async {
    if (failSaveMonthlyBudget) {
      throw StateError('Simulated SharedPreferences write failure');
    }
    await super.saveMonthlyBudget(monthlyBudgetMinor);
  }
}

void main() {
  sqfliteFfiInit();

  Future<({Directory dir, String dbPath, SqliteExpenseRepository repo})>
  openTempSqliteRepo() async {
    final dir = await Directory.systemTemp.createTemp('pocket_budget_backup_');
    final dbPath = p.join(dir.path, 'pocket_budget.db');
    final repo = SqliteExpenseRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    return (dir: dir, dbPath: dbPath, repo: repo);
  }

  List<Map<String, Object?>> normalizeExpenses(List<Expense> expenses) {
    final rows = expenses
        .map(
          (e) => <String, Object?>{
            'amountMinor': e.amountMinor,
            'category': e.category.storageKey,
            'dateMs': e.date.millisecondsSinceEpoch,
            'note': e.note,
          },
        )
        .toList();
    rows.sort((a, b) {
      final dateCmp = (b['dateMs']! as int).compareTo(a['dateMs']! as int);
      if (dateCmp != 0) return dateCmp;
      final amtCmp = (b['amountMinor']! as int).compareTo(
        a['amountMinor']! as int,
      );
      if (amtCmp != 0) return amtCmp;
      return (a['note']! as String).compareTo(b['note']! as String);
    });
    return rows;
  }

  group('Backup export -> import round-trip (real SQLite)', () {
    test(
      'IQD export then import into a fresh SQLite DB reproduces identical data with whole integers',
      () async {
        final source = await openTempSqliteRepo();
        final target = await openTempSqliteRepo();
        addTearDown(() async {
          await source.repo.close();
          await target.repo.close();
          if (source.dir.existsSync()) source.dir.deleteSync(recursive: true);
          if (target.dir.existsSync()) target.dir.deleteSync(recursive: true);
        });

        final fixedNow = DateTime.utc(2026, 12, 29, 10, 30, 0);
        final sourceSettings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.iqd,
              monthlyBudgetMinor: 650000,
            ),
          ),
        );
        await sourceSettings.load();

        final sourceExpenses = ExpenseController(
          repository: source.repo,
          now: () => fixedNow,
        );
        await sourceExpenses.load();
        await sourceExpenses.addExpense(
          amountMinor: 35000,
          category: ExpenseCategory.food,
          date: DateTime(2026, 12, 27, 14, 15),
          note: 'Groceries & Coffee',
        );
        await sourceExpenses.addExpense(
          amountMinor: 65000,
          category: ExpenseCategory.bills,
          date: DateTime(2026, 12, 24, 9, 0),
          note: 'Fiber Internet',
        );
        await sourceExpenses.addExpense(
          amountMinor: 12000,
          category: ExpenseCategory.transport,
          date: DateTime(2026, 12, 20, 8, 45),
        );

        final gateway = _InMemoryBackupFileGateway();
        final exportService = BackupService(
          expenseController: sourceExpenses,
          settingsController: sourceSettings,
          fileGateway: gateway,
          clock: () => fixedNow,
        );

        final prepared = exportService.prepareExport();
        expect(prepared.suggestedFileName, 'pocket-budget-backup-2026-12-29.json');
        expect(prepared.expenseCount, 3);
        expect(await exportService.savePreparedExport(prepared), isTrue);

        // Verify JSON structure, format version, export date, and whole integers.
        final rawMap = jsonDecode(gateway.savedContents!) as Map<String, dynamic>;
        expect(rawMap['app'], 'pocket_budget');
        expect(rawMap['formatVersion'], 1);
        expect(rawMap['exportedAt'], fixedNow.toIso8601String());
        expect(rawMap['currency'], 'IQD');
        expect(rawMap['monthlyBudgetMinor'], isA<int>());
        expect(rawMap['monthlyBudgetMinor'], 650000);
        for (final row in rawMap['expenses'] as List<dynamic>) {
          final map = row as Map<String, dynamic>;
          expect(map['amountMinor'], isA<int>());
          expect(map['dateMs'], isA<int>());
        }

        // Import into a completely fresh install backed by a fresh real SQLite DB.
        final targetSettings = SettingsController(
          repository: FakeSettingsRepository(),
        );
        await targetSettings.load();
        expect(targetSettings.currency, isNull);

        final targetExpenses = ExpenseController(
          repository: target.repo,
          now: () => fixedNow,
        );
        await targetExpenses.load();

        gateway.nextPickedContents = gateway.savedContents;
        final importService = BackupService(
          expenseController: targetExpenses,
          settingsController: targetSettings,
          fileGateway: gateway,
        );

        final parsed = await importService.pickAndValidateBackup();
        expect(parsed, isNotNull);
        expect(parsed!.expenseCount, 3);
        expect(parsed.currency, AppCurrency.iqd);
        expect(parsed.monthlyBudgetMinor, 650000);

        await importService.applyBackup(parsed);

        expect(targetSettings.currency, AppCurrency.iqd);
        expect(targetSettings.monthlyBudgetMinor, 650000);

        // Re-read directly from SQLite to confirm persistence.
        final persisted = await target.repo.getAll();
        expect(
          normalizeExpenses(persisted),
          equals(normalizeExpenses(sourceExpenses.expenses)),
        );
      },
    );

    test(
      'USD export with null monthly budget round-trips cleanly in whole cents',
      () async {
        final source = await openTempSqliteRepo();
        final target = await openTempSqliteRepo();
        addTearDown(() async {
          await source.repo.close();
          await target.repo.close();
          if (source.dir.existsSync()) source.dir.deleteSync(recursive: true);
          if (target.dir.existsSync()) target.dir.deleteSync(recursive: true);
        });

        final sourceSettings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.usd),
          ),
        );
        await sourceSettings.load();
        final sourceExpenses = ExpenseController(repository: source.repo);
        await sourceExpenses.load();
        await sourceExpenses.addExpense(
          amountMinor: 1850,
          category: ExpenseCategory.food,
          date: DateTime(2026, 11, 10, 12, 0),
          note: 'Lunch',
        );

        final gateway = _InMemoryBackupFileGateway();
        final exportService = BackupService(
          expenseController: sourceExpenses,
          settingsController: sourceSettings,
          fileGateway: gateway,
        );
        final prepared = exportService.prepareExport();
        await exportService.savePreparedExport(prepared);

        // Existing USD install with old budget + old expense gets cleanly replaced.
        final targetSettings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: 50000,
            ),
          ),
        );
        await targetSettings.load();
        final targetExpenses = ExpenseController(repository: target.repo);
        await targetExpenses.load();
        await targetExpenses.addExpense(
          amountMinor: 9900,
          category: ExpenseCategory.other,
          date: DateTime(2026, 10, 1),
          note: 'Old item',
        );

        gateway.nextPickedContents = gateway.savedContents;
        final importService = BackupService(
          expenseController: targetExpenses,
          settingsController: targetSettings,
          fileGateway: gateway,
        );
        final parsed = await importService.pickAndValidateBackup();
        await importService.applyBackup(parsed!);

        expect(targetSettings.currency, AppCurrency.usd);
        expect(targetSettings.monthlyBudgetMinor, isNull);
        final persisted = await target.repo.getAll();
        expect(persisted.length, 1);
        expect(persisted.first.amountMinor, 1850);
        expect(persisted.first.note, 'Lunch');
      },
    );
  });

  group('Export validation invariant (never creates un-importable file)', () {
    test(
      'rejects export when an old saved expense exceeds the cap, names it, and leaves data unchanged',
      () async {
        final store = await openTempSqliteRepo();
        addTearDown(() async {
          await store.repo.close();
          if (store.dir.existsSync()) store.dir.deleteSync(recursive: true);
        });

        // Insert a legacy oversized row directly into SQLite (> 1,000,000,000 IQD).
        await store.repo.insert(
          Expense(
            amountMinor: AppCurrency.iqd.maxExpenseMinor + 500,
            category: ExpenseCategory.shopping,
            date: DateTime(2026, 12, 10),
            note: 'Legacy House Deposit',
          ),
        );

        final settings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(currency: AppCurrency.iqd),
          ),
        );
        await settings.load();
        final expenses = ExpenseController(repository: store.repo);
        await expenses.load();

        final gateway = _InMemoryBackupFileGateway();
        final service = BackupService(
          expenseController: expenses,
          settingsController: settings,
          fileGateway: gateway,
        );

        expect(
          () => service.prepareExport(),
          throwsA(
            isA<BackupValidationException>().having(
              (e) => e.message,
              'message',
              allOf(
                contains('Shopping'),
                contains('Legacy House Deposit'),
                contains('exceeds'),
              ),
            ),
          ),
        );

        expect(gateway.saveCalls, 0);
        // Saved data was not modified or deleted.
        final persisted = await store.repo.getAll();
        expect(persisted.length, 1);
        expect(persisted.first.amountMinor, AppCurrency.iqd.maxExpenseMinor + 500);
      },
    );

    test(
      'rejects export when saved monthly budget exceeds the cap without modifying it',
      () async {
        final store = await openTempSqliteRepo();
        addTearDown(() async {
          await store.repo.close();
          if (store.dir.existsSync()) store.dir.deleteSync(recursive: true);
        });

        final oversizedBudget = AppCurrency.usd.maxBudgetMinor + 1;
        final settings = SettingsController(
          repository: FakeSettingsRepository(
            initial: AppSettings(
              currency: AppCurrency.usd,
              monthlyBudgetMinor: oversizedBudget,
            ),
          ),
        );
        await settings.load();
        final expenses = ExpenseController(repository: store.repo);
        await expenses.load();

        final service = BackupService(
          expenseController: expenses,
          settingsController: settings,
          fileGateway: _InMemoryBackupFileGateway(),
        );

        expect(
          () => service.prepareExport(),
          throwsA(
            isA<BackupValidationException>().having(
              (e) => e.message,
              'message',
              contains('monthly budget'),
            ),
          ),
        );
        expect(settings.monthlyBudgetMinor, oversizedBudget);
      },
    );
  });

  group('Import validation rejects bad files and changes nothing', () {
    test(
      'rejects broken JSON, unknown version, invalid amounts, unknown category, and currency mismatch',
      () async {
        final store = await openTempSqliteRepo();
        addTearDown(() async {
          await store.repo.close();
          if (store.dir.existsSync()) store.dir.deleteSync(recursive: true);
        });

        final settings = SettingsController(
          repository: FakeSettingsRepository(
            initial: const AppSettings(
              currency: AppCurrency.iqd,
              monthlyBudgetMinor: 400000,
            ),
          ),
        );
        await settings.load();
        final expenses = ExpenseController(repository: store.repo);
        await expenses.load();
        await expenses.addExpense(
          amountMinor: 25000,
          category: ExpenseCategory.food,
          date: DateTime(2026, 12, 1),
          note: 'Keep me safe',
        );

        final badPayloads = <String, String>{
          'broken JSON': '{not valid json',
          'wrong app id': jsonEncode({
            'app': 'other_app',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': null,
            'expenses': <Object?>[],
          }),
          'unknown version': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 99,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': null,
            'expenses': <Object?>[],
          }),
          'currency mismatch': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'USD',
            'monthlyBudgetMinor': 50000,
            'expenses': <Object?>[],
          }),
          'decimal expense amount': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': null,
            'expenses': [
              {
                'amountMinor': 12.5,
                'category': 'food',
                'dateMs': DateTime(2026, 12, 5).millisecondsSinceEpoch,
                'note': 'Float',
              },
            ],
          }),
          'negative expense amount': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': null,
            'expenses': [
              {
                'amountMinor': -500,
                'category': 'food',
                'dateMs': DateTime(2026, 12, 5).millisecondsSinceEpoch,
                'note': 'Negative',
              },
            ],
          }),
          'amount over cap': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': null,
            'expenses': [
              {
                'amountMinor': AppCurrency.iqd.maxExpenseMinor + 1,
                'category': 'food',
                'dateMs': DateTime(2026, 12, 5).millisecondsSinceEpoch,
                'note': 'Too big',
              },
            ],
          }),
          'unknown category': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': null,
            'expenses': [
              {
                'amountMinor': 1000,
                'category': 'crypto',
                'dateMs': DateTime(2026, 12, 5).millisecondsSinceEpoch,
                'note': 'Unknown cat',
              },
            ],
          }),
          'invalid budget decimal': jsonEncode({
            'app': 'pocket_budget',
            'formatVersion': 1,
            'exportedAt': '2026-12-29T10:00:00.000Z',
            'currency': 'IQD',
            'monthlyBudgetMinor': 1000.5,
            'expenses': <Object?>[],
          }),
        };

        final gateway = _InMemoryBackupFileGateway();
        final service = BackupService(
          expenseController: expenses,
          settingsController: settings,
          fileGateway: gateway,
        );

        for (final entry in badPayloads.entries) {
          gateway.nextPickedContents = entry.value;
          await expectLater(
            service.pickAndValidateBackup(),
            throwsA(isA<BackupValidationException>()),
            reason: 'Expected rejection for case: ${entry.key}',
          );
        }

        // Existing SQLite data and settings are 100% untouched.
        final persisted = await store.repo.getAll();
        expect(persisted.length, 1);
        expect(persisted.first.amountMinor, 25000);
        expect(persisted.first.note, 'Keep me safe');
        expect(settings.currency, AppCurrency.iqd);
        expect(settings.monthlyBudgetMinor, 400000);
      },
    );
  });

  group('Atomic transaction & settings rollback safety', () {
    test(
      'SQLite failure mid-replaceAll rolls back the transaction leaving old rows intact',
      () async {
        final store = await openTempSqliteRepo();
        addTearDown(() async {
          await store.repo.close();
          if (store.dir.existsSync()) store.dir.deleteSync(recursive: true);
        });

        final original = await store.repo.insert(
          Expense(
            amountMinor: 15000,
            category: ExpenseCategory.food,
            date: DateTime(2026, 12, 2),
            note: 'Original Row',
          ),
        );

        // Close repository handle before modifying the same FFI DB path directly,
        // then add a BEFORE INSERT trigger that aborts on note == 'BOOM' to
        // prove replaceAll runs in a real atomic SQLite transaction.
        await store.repo.close();
        final rawDb = await databaseFactoryFfi.openDatabase(store.dbPath);
        await rawDb.execute('''
          CREATE TRIGGER fail_on_boom
          BEFORE INSERT ON expenses
          WHEN NEW.note = 'BOOM'
          BEGIN
            SELECT RAISE(ABORT, 'simulated sqlite failure');
          END;
        ''');
        await rawDb.close();

        await expectLater(
          store.repo.replaceAll([
            Expense(
              amountMinor: 5000,
              category: ExpenseCategory.transport,
              date: DateTime(2026, 12, 3),
              note: 'First new row',
            ),
            Expense(
              amountMinor: 8000,
              category: ExpenseCategory.bills,
              date: DateTime(2026, 12, 4),
              note: 'BOOM',
            ),
          ]),
          throwsA(isA<DatabaseException>()),
        );

        final afterFailure = await store.repo.getAll();
        expect(afterFailure.length, 1);
        expect(afterFailure.first.id, original.id);
        expect(afterFailure.first.amountMinor, 15000);
        expect(afterFailure.first.note, 'Original Row');
      },
    );

    test(
      'if saving settings fails after expenses were replaced, rolls back both expenses and settings (existing install)',
      () async {
        final store = await openTempSqliteRepo();
        addTearDown(() async {
          await store.repo.close();
          if (store.dir.existsSync()) store.dir.deleteSync(recursive: true);
        });

        final settingsRepo = _FailingBudgetSettingsRepository(
          initial: const AppSettings(
            currency: AppCurrency.iqd,
            monthlyBudgetMinor: 300000,
          ),
          failSaveMonthlyBudget: true,
        );
        final settings = SettingsController(repository: settingsRepo);
        await settings.load();

        final expenses = ExpenseController(repository: store.repo);
        await expenses.load();
        final original = await expenses.addExpense(
          amountMinor: 42000,
          category: ExpenseCategory.health,
          date: DateTime(2026, 12, 8),
          note: 'Pharmacy',
        );

        final backup = BackupData(
          formatVersion: 1,
          exportedAt: DateTime.utc(2026, 12, 29),
          currency: AppCurrency.iqd,
          monthlyBudgetMinor: 900000,
          expenses: [
            Expense(
              amountMinor: 10000,
              category: ExpenseCategory.food,
              date: DateTime(2026, 12, 9),
              note: 'New item',
            ),
          ],
        );

        final service = BackupService(
          expenseController: expenses,
          settingsController: settings,
          fileGateway: _InMemoryBackupFileGateway(),
        );

        await expectLater(
          service.applyBackup(backup),
          throwsA(isA<StateError>()),
        );

        // No half-restored state: original expense (with ID) and original budget are restored!
        final persisted = await store.repo.getAll();
        expect(persisted.length, 1);
        expect(persisted.first.id, original.id);
        expect(persisted.first.amountMinor, 42000);
        expect(persisted.first.note, 'Pharmacy');
        expect(expenses.expenses.length, 1);
        expect(expenses.expenses.first.note, 'Pharmacy');
        expect(settings.currency, AppCurrency.iqd);
        expect(settings.monthlyBudgetMinor, 300000);
      },
    );

    test(
      'if saving settings fails on a fresh install, rolls back expenses and leaves currency unset',
      () async {
        final store = await openTempSqliteRepo();
        addTearDown(() async {
          await store.repo.close();
          if (store.dir.existsSync()) store.dir.deleteSync(recursive: true);
        });

        final settingsRepo = _FailingBudgetSettingsRepository(
          initial: const AppSettings(),
          failSaveMonthlyBudget: true,
        );
        final settings = SettingsController(repository: settingsRepo);
        await settings.load();

        final expenses = ExpenseController(repository: store.repo);
        await expenses.load();

        final backup = BackupData(
          formatVersion: 1,
          exportedAt: DateTime.utc(2026, 12, 29),
          currency: AppCurrency.usd,
          monthlyBudgetMinor: 50000,
          expenses: [
            Expense(
              amountMinor: 1500,
              category: ExpenseCategory.food,
              date: DateTime(2026, 12, 11),
              note: 'Coffee',
            ),
          ],
        );

        final service = BackupService(
          expenseController: expenses,
          settingsController: settings,
          fileGateway: _InMemoryBackupFileGateway(),
        );

        await expectLater(
          service.applyBackup(backup),
          throwsA(isA<StateError>()),
        );

        expect(await store.repo.getAll(), isEmpty);
        expect(expenses.expenses, isEmpty);
        expect(settings.currency, isNull);
        expect(settings.monthlyBudgetMinor, isNull);
        final reloaded = await settingsRepo.loadSettings();
        expect(reloaded.currency, isNull);
        expect(reloaded.monthlyBudgetMinor, isNull);
      },
    );
  });
}
