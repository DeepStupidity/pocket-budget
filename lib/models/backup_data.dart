import 'package:flutter/foundation.dart';

import 'app_settings.dart';
import 'expense.dart';

/// Immutable snapshot of all user data stored in a Pocket Budget JSON backup.
@immutable
class BackupData {
  BackupData({
    required this.formatVersion,
    required this.exportedAt,
    required this.currency,
    required this.monthlyBudgetMinor,
    required List<Expense> expenses,
  }) : expenses = List<Expense>.unmodifiable(expenses);

  final int formatVersion;
  final DateTime exportedAt;
  final AppCurrency currency;
  final int? monthlyBudgetMinor;
  final List<Expense> expenses;

  int get expenseCount => expenses.length;
}

/// Base exception for backup export/import errors with a user-facing message.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => 'BackupException: $message';
}

/// Thrown when backup data fails schema, version, amount, or currency checks.
class BackupValidationException extends BackupException {
  const BackupValidationException(super.message);
}

/// Thrown when reading or writing a backup file fails at the platform layer.
class BackupStorageException extends BackupException {
  const BackupStorageException(super.message);
}
