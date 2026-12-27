import 'package:flutter/foundation.dart';

import '../data/expense_repository.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';

/// Manages logged expenses in memory backed by an [ExpenseRepository].
class ExpenseController extends ChangeNotifier {
  ExpenseController({
    required this._repository,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ExpenseRepository _repository;
  final DateTime Function() _clock;
  final List<Expense> _expenses = <Expense>[];
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  List<Expense> get expenses => List<Expense>.unmodifiable(_expenses);

  List<Expense> get currentMonthExpenses {
    final now = _clock();
    return List<Expense>.unmodifiable(
      _expenses.where(
        (expense) =>
            expense.date.year == now.year && expense.date.month == now.month,
      ),
    );
  }

  int get currentMonthTotalMinor =>
      currentMonthExpenses.fold<int>(0, (sum, e) => sum + e.amountMinor);

  void _sortExpenses() {
    _expenses.sort((a, b) {
      final dateComparison = b.date.millisecondsSinceEpoch.compareTo(
        a.date.millisecondsSinceEpoch,
      );
      if (dateComparison != 0) return dateComparison;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
  }

  Future<void> load() async {
    final loaded = await _repository.getAll();
    _expenses
      ..clear()
      ..addAll(loaded);
    _sortExpenses();
    _isLoaded = true;
    notifyListeners();
  }

  Future<Expense> addExpense({
    required int amountMinor,
    required ExpenseCategory category,
    required DateTime date,
    String note = '',
  }) async {
    final saved = await _repository.insert(
      Expense(
        amountMinor: amountMinor,
        category: category,
        date: date,
        note: note,
      ),
    );
    _expenses.add(saved);
    _sortExpenses();
    notifyListeners();
    return saved;
  }

  Future<void> updateExpense(Expense expense) async {
    if (expense.id == null) {
      throw ArgumentError.notNull('expense.id');
    }
    await _repository.update(expense);
    final index = _expenses.indexWhere((e) => e.id == expense.id);
    if (index >= 0) {
      _expenses[index] = expense;
    } else {
      _expenses.add(expense);
    }
    _sortExpenses();
    notifyListeners();
  }

  /// Removes the expense synchronously from memory and notifies listeners
  /// before awaiting persistence delete so [Dismissible] never asserts on a
  /// dismissed widget remaining in the tree.
  Future<Expense?> deleteExpense(int id) async {
    final index = _expenses.indexWhere((e) => e.id == id);
    if (index < 0) return null;
    final removed = _expenses.removeAt(index);
    notifyListeners();
    try {
      await _repository.delete(id);
    } catch (_) {
      _expenses.add(removed);
      _sortExpenses();
      notifyListeners();
      rethrow;
    }
    return removed;
  }

  Future<Expense> restoreExpense(Expense expense) async {
    final restored = await _repository.insert(expense);
    _expenses.removeWhere((e) => e.id == restored.id);
    _expenses.add(restored);
    _sortExpenses();
    notifyListeners();
    return restored;
  }
}
