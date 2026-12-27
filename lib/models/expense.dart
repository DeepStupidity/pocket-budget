import 'package:flutter/foundation.dart';

import 'expense_category.dart';

/// Immutable representation of a single logged expense.
///
/// [amountMinor] is stored strictly as a whole integer (`int`) in minor units:
/// dinars for IQD, cents for USD.
@immutable
class Expense {
  const Expense({
    this.id,
    required this.amountMinor,
    required this.category,
    required this.date,
    this.note = '',
  });

  final int? id;
  final int amountMinor;
  final ExpenseCategory category;
  final DateTime date;
  final String note;

  Expense copyWith({
    int? id,
    bool clearId = false,
    int? amountMinor,
    ExpenseCategory? category,
    DateTime? date,
    String? note,
  }) {
    return Expense(
      id: clearId ? null : (id ?? this.id),
      amountMinor: amountMinor ?? this.amountMinor,
      category: category ?? this.category,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'amount_minor': amountMinor,
      'category': category.storageKey,
      'date_ms': date.millisecondsSinceEpoch,
      'note': note,
    };
  }

  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int?,
      amountMinor: map['amount_minor']! as int,
      category: ExpenseCategory.fromStorageKey(map['category'] as String?),
      date: DateTime.fromMillisecondsSinceEpoch(map['date_ms']! as int),
      note: (map['note'] as String?) ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Expense &&
        other.id == id &&
        other.amountMinor == amountMinor &&
        other.category == category &&
        other.date.millisecondsSinceEpoch == date.millisecondsSinceEpoch &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(
    id,
    amountMinor,
    category,
    date.millisecondsSinceEpoch,
    note,
  );
}
