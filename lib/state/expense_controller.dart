import 'package:flutter/foundation.dart';

import '../data/expense_repository.dart';
import '../models/budget_status.dart';
import '../models/category_breakdown.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';

/// Manages logged expenses in memory backed by an [ExpenseRepository].
class ExpenseController extends ChangeNotifier {
  ExpenseController({
    required this._repository,
    DateTime Function()? now,
    DateTime Function()? clock,
  }) : _now = now ?? clock ?? DateTime.now {
    _selectedMonth = _normalizeMonth(_now());
  }

  final ExpenseRepository _repository;
  final DateTime Function() _now;
  final List<Expense> _expenses = <Expense>[];
  late DateTime _selectedMonth;
  bool _isLoaded = false;

  static DateTime _normalizeMonth(DateTime date) =>
      DateTime(date.year, date.month);

  static bool _isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  static bool _isAfterMonth(DateTime a, DateTime b) =>
      a.year > b.year || (a.year == b.year && a.month > b.month);

  static bool _isBeforeMonth(DateTime a, DateTime b) =>
      a.year < b.year || (a.year == b.year && a.month < b.month);

  DateTime get _currentMonth => _normalizeMonth(_now());

  DateTime get currentDate => _now();

  bool get isLoaded => _isLoaded;

  List<Expense> get expenses => List<Expense>.unmodifiable(_expenses);

  DateTime get selectedMonth => _selectedMonth;

  bool get isSelectedMonthCurrent =>
      _isSameMonth(_selectedMonth, _currentMonth);

  bool get canGoNextMonth => _isBeforeMonth(_selectedMonth, _currentMonth);

  List<Expense> get selectedMonthExpenses {
    return List<Expense>.unmodifiable(
      _expenses.where(
        (expense) =>
            expense.date.year == _selectedMonth.year &&
            expense.date.month == _selectedMonth.month,
      ),
    );
  }

  int get selectedMonthTotalMinor =>
      selectedMonthExpenses.fold<int>(0, (sum, e) => sum + e.amountMinor);

  int get selectedMonthCount => selectedMonthExpenses.length;

  int totalMinorForMonth(DateTime month) {
    final normalized = _normalizeMonth(month);
    return _expenses
        .where(
          (expense) =>
              expense.date.year == normalized.year &&
              expense.date.month == normalized.month,
        )
        .fold<int>(0, (sum, e) => sum + e.amountMinor);
  }

  BudgetSummary budgetSummaryForMonth(DateTime month, int? monthlyBudgetMinor) {
    return BudgetSummary.evaluate(
      spentMinor: totalMinorForMonth(month),
      budgetMinor: monthlyBudgetMinor,
    );
  }

  BudgetSummary selectedMonthBudgetSummary(int? monthlyBudgetMinor) =>
      budgetSummaryForMonth(_selectedMonth, monthlyBudgetMinor);

  List<CategoryBreakdownItem> get selectedMonthCategoryBreakdown =>
      categoryBreakdownForMonth(_selectedMonth);

  List<CategoryBreakdownItem> categoryBreakdownForMonth(DateTime month) {
    final normalized = _normalizeMonth(month);
    final totalsByCategory = <ExpenseCategory, BigInt>{};
    final countsByCategory = <ExpenseCategory, int>{};
    var grandTotal = BigInt.zero;

    for (final expense in _expenses) {
      if (expense.date.year != normalized.year ||
          expense.date.month != normalized.month) {
        continue;
      }
      if (expense.amountMinor <= 0) {
        continue;
      }
      final amount = BigInt.from(expense.amountMinor);
      totalsByCategory[expense.category] =
          (totalsByCategory[expense.category] ?? BigInt.zero) + amount;
      countsByCategory[expense.category] =
          (countsByCategory[expense.category] ?? 0) + 1;
      grandTotal += amount;
    }

    if (grandTotal <= BigInt.zero) {
      return List<CategoryBreakdownItem>.unmodifiable(
        const <CategoryBreakdownItem>[],
      );
    }

    final sortedEntries = totalsByCategory.entries
        .where((entry) => entry.value > BigInt.zero)
        .toList()
      ..sort((a, b) {
        final totalComparison = b.value.compareTo(a.value);
        if (totalComparison != 0) return totalComparison;
        return a.key.index.compareTo(b.key.index);
      });

    final halfTotal = grandTotal >> 1;
    final hundred = BigInt.from(100);
    final million = BigInt.from(1000000);

    final items = <CategoryBreakdownItem>[
      for (final entry in sortedEntries)
        CategoryBreakdownItem(
          category: entry.key,
          totalMinor: entry.value.toInt(),
          count: countsByCategory[entry.key]!,
          percentOfTotal:
              (((entry.value * hundred) + halfTotal) ~/ grandTotal)
                  .toInt()
                  .clamp(0, 100),
          shareFraction: ((entry.value * million) ~/ grandTotal)
                  .toInt()
                  .clamp(0, 1000000) /
              1000000.0,
        ),
    ];

    return List<CategoryBreakdownItem>.unmodifiable(items);
  }

  BudgetLevel? crossedThreshold({
    required BudgetLevel before,
    required BudgetLevel after,
  }) =>
      BudgetSummary.crossedThreshold(before: before, after: after);

  void selectMonth(DateTime month) {
    final normalized = _normalizeMonth(month);
    final current = _currentMonth;
    final clamped = _isAfterMonth(normalized, current) ? current : normalized;
    if (_isSameMonth(clamped, _selectedMonth)) {
      return;
    }
    _selectedMonth = clamped;
    notifyListeners();
  }

  void goToPreviousMonth() {
    selectMonth(DateTime(_selectedMonth.year, _selectedMonth.month - 1));
  }

  void goToNextMonth() {
    if (!canGoNextMonth) return;
    selectMonth(DateTime(_selectedMonth.year, _selectedMonth.month + 1));
  }

  List<Expense> get currentMonthExpenses {
    final now = _now();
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

  /// Replaces all stored expenses inside a single repository transaction.
  ///
  /// In-memory state is updated only after the transaction commits.
  Future<void> replaceAllExpenses(List<Expense> expenses) async {
    final saved = await _repository.replaceAll(expenses);
    _expenses
      ..clear()
      ..addAll(saved);
    _sortExpenses();
    _isLoaded = true;
    notifyListeners();
  }
}
