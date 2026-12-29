import 'dart:convert';

import '../models/app_settings.dart';
import '../models/backup_data.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../utils/formatters.dart';

/// Encodes and strictly validates Pocket Budget JSON backup files.
///
/// Both export and import enforce the exact same validation rules so export can
/// never produce a file that import would reject.
class BackupCodec {
  BackupCodec._();

  static const String appId = 'pocket_budget';
  static const int currentFormatVersion = 1;

  static final int _minDateMs = DateTime.utc(1970, 1, 1).millisecondsSinceEpoch;
  static final int _maxDateMs = DateTime.utc(2100, 1, 1).millisecondsSinceEpoch;

  static final Map<String, ExpenseCategory> _categoriesByKey =
      <String, ExpenseCategory>{
        for (final category in ExpenseCategory.values)
          category.storageKey: category,
      };

  static String _describeExpense(Expense expense) {
    final trimmedNote = expense.note.trim();
    final dateMs = expense.date.millisecondsSinceEpoch;
    final datePart = (dateMs >= _minDateMs && dateMs <= _maxDateMs)
        ? ' on ${DateFormatter.shortDate(expense.date)}'
        : '';
    if (trimmedNote.isNotEmpty) {
      return '${expense.category.label} ("$trimmedNote")$datePart';
    }
    return '${expense.category.label}$datePart';
  }

  /// Validates in-memory data before exporting or applying a backup.
  ///
  /// Throws [BackupValidationException] identifying the offending item without
  /// modifying saved data and without exposing raw amounts.
  static void validateSnapshot({
    required AppCurrency currency,
    required int? monthlyBudgetMinor,
    required List<Expense> expenses,
  }) {
    if (monthlyBudgetMinor != null) {
      if (monthlyBudgetMinor <= 0) {
        throw const BackupValidationException(
          'Cannot export: your saved monthly budget must be greater than zero.',
        );
      }
      if (monthlyBudgetMinor > currency.maxBudgetMinor) {
        throw BackupValidationException(
          'Cannot export: your saved monthly budget exceeds the maximum allowed limit for ${currency.code}.',
        );
      }
    }

    for (var i = 0; i < expenses.length; i++) {
      final expense = expenses[i];
      if (expense.amountMinor <= 0) {
        throw BackupValidationException(
          'Cannot export: expense ${_describeExpense(expense)} has an invalid amount.',
        );
      }
      if (expense.amountMinor > currency.maxExpenseMinor) {
        throw BackupValidationException(
          'Cannot export: expense ${_describeExpense(expense)} exceeds the maximum allowed amount for ${currency.code}.',
        );
      }
      final dateMs = expense.date.millisecondsSinceEpoch;
      if (dateMs < _minDateMs || dateMs > _maxDateMs) {
        throw BackupValidationException(
          'Cannot export: expense ${_describeExpense(expense)} has an invalid date.',
        );
      }
    }
  }

  /// Encodes [backup] to pretty-printed JSON and verifies the result passes
  /// [decode] with the exact same import validator before returning.
  static String encode(BackupData backup) {
    if (backup.formatVersion != currentFormatVersion) {
      throw BackupValidationException(
        'Unsupported backup format version (${backup.formatVersion}).',
      );
    }

    validateSnapshot(
      currency: backup.currency,
      monthlyBudgetMinor: backup.monthlyBudgetMinor,
      expenses: backup.expenses,
    );

    final payload = <String, Object?>{
      'app': appId,
      'formatVersion': backup.formatVersion,
      'exportedAt': backup.exportedAt.toUtc().toIso8601String(),
      'currency': backup.currency.code,
      'monthlyBudgetMinor': backup.monthlyBudgetMinor,
      'expenses': <Map<String, Object?>>[
        for (final expense in backup.expenses)
          <String, Object?>{
            'amountMinor': expense.amountMinor,
            'category': expense.category.storageKey,
            'dateMs': expense.date.millisecondsSinceEpoch,
            'note': expense.note,
          },
      ],
    };

    final encoded = const JsonEncoder.withIndent('  ').convert(payload);

    // Guarantee export can never produce a file that import would reject.
    decode(encoded, expectedCurrency: backup.currency);
    return encoded;
  }

  /// Parses and strictly validates the entire JSON backup string before any
  /// local database or preference is modified.
  static BackupData decode(
    String rawJson, {
    AppCurrency? expectedCurrency,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const BackupValidationException(
        'This file is not a valid JSON backup.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupValidationException(
        'Backup file must contain a JSON object.',
      );
    }

    final app = decoded['app'];
    if (app != appId) {
      throw const BackupValidationException(
        'This file is not a Pocket Budget backup.',
      );
    }

    final rawVersion = decoded['formatVersion'];
    if (rawVersion is! int) {
      throw const BackupValidationException(
        'Backup file is missing a valid format version.',
      );
    }
    if (rawVersion != currentFormatVersion) {
      throw BackupValidationException(
        'Unsupported backup version ($rawVersion). This version of Pocket Budget supports version $currentFormatVersion.',
      );
    }

    final rawExportedAt = decoded['exportedAt'];
    if (rawExportedAt is! String || rawExportedAt.trim().isEmpty) {
      throw const BackupValidationException(
        'Backup file is missing a valid export date.',
      );
    }
    final exportedAt = DateTime.tryParse(rawExportedAt);
    if (exportedAt == null) {
      throw const BackupValidationException(
        'Backup file has an invalid export date.',
      );
    }

    final rawCurrency = decoded['currency'];
    if (rawCurrency is! String) {
      throw const BackupValidationException(
        'Backup file is missing a valid currency.',
      );
    }
    final currency = AppCurrency.fromCode(rawCurrency);
    if (currency == null) {
      throw BackupValidationException(
        'Backup file uses an unsupported currency ("$rawCurrency").',
      );
    }
    if (expectedCurrency != null && currency != expectedCurrency) {
      throw BackupValidationException(
        'This backup uses ${currency.code}, but your app is set to ${expectedCurrency.code}.',
      );
    }

    final rawBudget = decoded['monthlyBudgetMinor'];
    int? monthlyBudgetMinor;
    if (rawBudget != null) {
      if (rawBudget is! int) {
        throw const BackupValidationException(
          'Backup file contains an invalid monthly budget (must be a whole number).',
        );
      }
      if (rawBudget <= 0 || rawBudget > currency.maxBudgetMinor) {
        throw BackupValidationException(
          'Backup file contains an out-of-range monthly budget for ${currency.code}.',
        );
      }
      monthlyBudgetMinor = rawBudget;
    }

    final rawExpenses = decoded['expenses'];
    if (rawExpenses is! List) {
      throw const BackupValidationException(
        'Backup file is missing a valid expenses list.',
      );
    }

    final parsedExpenses = <Expense>[];
    for (var i = 0; i < rawExpenses.length; i++) {
      final entry = rawExpenses[i];
      final entryNumber = i + 1;
      if (entry is! Map<String, dynamic>) {
        throw BackupValidationException(
          'Expense #$entryNumber in the backup file is malformed.',
        );
      }

      final rawAmount = entry['amountMinor'];
      if (rawAmount is! int) {
        throw BackupValidationException(
          'Expense #$entryNumber has an invalid amount (must be a whole number).',
        );
      }
      if (rawAmount <= 0 || rawAmount > currency.maxExpenseMinor) {
        throw BackupValidationException(
          'Expense #$entryNumber has an amount outside the allowed range for ${currency.code}.',
        );
      }

      final rawCategory = entry['category'];
      if (rawCategory is! String) {
        throw BackupValidationException(
          'Expense #$entryNumber is missing a valid category.',
        );
      }
      final category = _categoriesByKey[rawCategory];
      if (category == null) {
        throw BackupValidationException(
          'Expense #$entryNumber has an unknown category ("$rawCategory").',
        );
      }

      final rawDateMs = entry['dateMs'];
      if (rawDateMs is! int || rawDateMs < _minDateMs || rawDateMs > _maxDateMs) {
        throw BackupValidationException(
          'Expense #$entryNumber has an invalid date.',
        );
      }

      final rawNote = entry['note'];
      if (rawNote != null && rawNote is! String) {
        throw BackupValidationException(
          'Expense #$entryNumber has an invalid note.',
        );
      }

      parsedExpenses.add(
        Expense(
          amountMinor: rawAmount,
          category: category,
          date: DateTime.fromMillisecondsSinceEpoch(rawDateMs),
          note: (rawNote as String?) ?? '',
        ),
      );
    }

    return BackupData(
      formatVersion: rawVersion,
      exportedAt: exportedAt.toUtc(),
      currency: currency,
      monthlyBudgetMinor: monthlyBudgetMinor,
      expenses: parsedExpenses,
    );
  }
}
