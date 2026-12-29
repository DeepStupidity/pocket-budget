import '../models/backup_data.dart';
import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../state/settings_controller.dart';
import 'backup_codec.dart';
import 'backup_file_gateway.dart';

/// Validated, pre-encoded export payload ready to hand to Android's file saver.
class PreparedBackupExport {
  const PreparedBackupExport({
    required this.suggestedFileName,
    required this.jsonContents,
    required this.expenseCount,
  });

  final String suggestedFileName;
  final String jsonContents;
  final int expenseCount;
}

/// Coordinates validated backup export and atomic, rollback-safe backup import.
class BackupService {
  BackupService({
    required this._expenseController,
    required this._settingsController,
    BackupFileGateway? fileGateway,
    DateTime Function()? clock,
  }) : _fileGateway = fileGateway ?? const MethodChannelBackupFileGateway(),
       _clock = clock ?? DateTime.now;

  final ExpenseController _expenseController;
  final SettingsController _settingsController;
  final BackupFileGateway _fileGateway;
  final DateTime Function() _clock;

  /// Builds and strictly validates the export JSON before opening the file
  /// saver so export can never create a file that import would reject.
  PreparedBackupExport prepareExport() {
    final currency = _settingsController.currency;
    if (currency == null) {
      throw const BackupValidationException(
        'Choose a currency before exporting a backup.',
      );
    }

    final now = _clock();
    final expenses = _expenseController.expenses;
    final backup = BackupData(
      formatVersion: BackupCodec.currentFormatVersion,
      exportedAt: now.toUtc(),
      currency: currency,
      monthlyBudgetMinor: _settingsController.monthlyBudgetMinor,
      expenses: expenses,
    );

    final jsonContents = BackupCodec.encode(backup);
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');

    return PreparedBackupExport(
      suggestedFileName: 'pocket-budget-backup-$y-$m-$d.json',
      jsonContents: jsonContents,
      expenseCount: expenses.length,
    );
  }

  /// Writes [prepared] using Android's system file saver.
  ///
  /// Returns `true` only if writing succeeded, `false` if cancelled, and throws
  /// [BackupStorageException] if saving failed.
  Future<bool> savePreparedExport(PreparedBackupExport prepared) {
    return _fileGateway.saveBackupFile(
      suggestedFileName: prepared.suggestedFileName,
      contents: prepared.jsonContents,
    );
  }

  /// Lets the user pick any file and strictly validates its full contents
  /// before touching any local data.
  ///
  /// Returns `null` if the user cancelled the picker.
  Future<BackupData?> pickAndValidateBackup() async {
    final rawContents = await _fileGateway.pickBackupFile();
    if (rawContents == null) return null;

    return BackupCodec.decode(
      rawContents,
      expectedCurrency: _settingsController.currency,
    );
  }

  /// Atomically replaces all expenses in one SQLite transaction and updates
  /// settings (currency on fresh install + monthly budget).
  ///
  /// If updating settings fails after expenses were replaced, rolls back both
  /// SQLite expenses and settings so the app is never left half-restored.
  Future<void> applyBackup(BackupData backup) async {
    final currentCurrency = _settingsController.currency;
    if (currentCurrency != null && currentCurrency != backup.currency) {
      throw BackupValidationException(
        'This backup uses ${backup.currency.code}, but your app is set to ${currentCurrency.code}.',
      );
    }

    BackupCodec.validateSnapshot(
      currency: backup.currency,
      monthlyBudgetMinor: backup.monthlyBudgetMinor,
      expenses: backup.expenses,
    );

    final previousExpenses = List<Expense>.from(_expenseController.expenses);
    final previousBudget = _settingsController.monthlyBudgetMinor;

    final expensesToInsert = backup.expenses
        .map((expense) => expense.copyWith(clearId: true))
        .toList(growable: false);

    // Step 1: Atomically replace expenses in a single SQLite transaction.
    // If this fails, SQLite rolls back automatically and settings are untouched.
    await _expenseController.replaceAllExpenses(expensesToInsert);

    // Step 2: Persist currency (if fresh install) and monthly budget.
    // If this fails, restore previous expenses AND settings cleanly.
    try {
      await _settingsController.applyBackupSettings(
        currency: backup.currency,
        monthlyBudgetMinor: backup.monthlyBudgetMinor,
      );
    } catch (_) {
      try {
        await _expenseController.replaceAllExpenses(previousExpenses);
      } catch (_) {
        // Best-effort rollback before rethrowing the original error.
      }
      try {
        await _settingsController.rollbackCurrencyAndBudget(
          currency: currentCurrency,
          monthlyBudgetMinor: previousBudget,
        );
      } catch (_) {
        // Best-effort rollback before rethrowing the original error.
      }
      rethrow;
    }
  }
}
