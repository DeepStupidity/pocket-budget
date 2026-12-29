import 'package:pocket_budget/data/expense_repository.dart';
import 'package:pocket_budget/models/expense.dart';

/// In-memory [ExpenseRepository] used in unit and widget tests.
class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository({
    List<Expense> initialExpenses = const <Expense>[],
  }) {
    for (final expense in initialExpenses) {
      if (expense.id != null) {
        _items[expense.id!] = expense;
        if (expense.id! >= _nextId) {
          _nextId = expense.id! + 1;
        }
      } else {
        final assignedId = _nextId++;
        _items[assignedId] = expense.copyWith(id: assignedId);
      }
    }
  }

  final Map<int, Expense> _items = <int, Expense>{};
  int _nextId = 1;

  @override
  Future<List<Expense>> getAll() async {
    final list = _items.values.toList();
    list.sort((a, b) {
      final dateComparison = b.date.millisecondsSinceEpoch.compareTo(
        a.date.millisecondsSinceEpoch,
      );
      if (dateComparison != 0) return dateComparison;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return list;
  }

  @override
  Future<Expense> insert(Expense expense) async {
    final int assignedId;
    if (expense.id != null) {
      assignedId = expense.id!;
      if (assignedId >= _nextId) {
        _nextId = assignedId + 1;
      }
    } else {
      assignedId = _nextId++;
    }
    final saved = expense.copyWith(id: assignedId);
    _items[assignedId] = saved;
    return saved;
  }

  @override
  Future<void> update(Expense expense) async {
    final id = expense.id;
    if (id == null) {
      throw ArgumentError.notNull('expense.id');
    }
    if (_items.containsKey(id)) {
      _items[id] = expense;
    }
  }

  @override
  Future<void> delete(int id) async {
    _items.remove(id);
  }

  @override
  Future<List<Expense>> replaceAll(List<Expense> expenses) async {
    final snapshot = Map<int, Expense>.from(_items);
    final previousNextId = _nextId;
    try {
      _items.clear();
      final saved = <Expense>[];
      for (final expense in expenses) {
        saved.add(await insert(expense));
      }
      return saved;
    } catch (_) {
      _items
        ..clear()
        ..addAll(snapshot);
      _nextId = previousNextId;
      rethrow;
    }
  }
}
