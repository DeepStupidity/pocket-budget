import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/state/expense_controller.dart';

import 'fakes/fake_expense_repository.dart';

class _ControlledDeleteRepository extends FakeExpenseRepository {
  _ControlledDeleteRepository({super.initialExpenses});

  Completer<void>? pendingDeleteCompleter;
  Object? deleteError;

  @override
  Future<void> delete(int id) async {
    if (deleteError != null) {
      throw deleteError!;
    }
    final completer = pendingDeleteCompleter;
    if (completer != null) {
      await completer.future;
    }
    await super.delete(id);
  }
}

void main() {
  group('ExpenseController', () {
    test('load populates expenses sorted newest-first and sets isLoaded', () async {
      final repo = FakeExpenseRepository(
        initialExpenses: <Expense>[
          Expense(
            id: 1,
            amountMinor: 1000,
            category: ExpenseCategory.food,
            date: DateTime(2026, 4, 1, 8, 0),
          ),
          Expense(
            id: 2,
            amountMinor: 2500,
            category: ExpenseCategory.transport,
            date: DateTime(2026, 4, 10, 12, 0),
          ),
          Expense(
            id: 3,
            amountMinor: 3500,
            category: ExpenseCategory.bills,
            date: DateTime(2026, 4, 10, 12, 0),
          ),
        ],
      );
      final controller = ExpenseController(
        repository: repo,
        clock: () => DateTime(2026, 4, 15),
      );

      var notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.isLoaded, isFalse);
      expect(controller.expenses, isEmpty);

      await controller.load();

      expect(controller.isLoaded, isTrue);
      expect(notifications, 1);
      expect(
        controller.expenses.map((e) => e.id).toList(),
        <int?>[3, 2, 1],
      );
    });

    test('addExpense inserts, sorts newest-first, and updates currentMonthTotalMinor', () async {
      final repo = FakeExpenseRepository();
      final controller = ExpenseController(
        repository: repo,
        clock: () => DateTime(2026, 4, 20),
      );
      await controller.load();

      var notifications = 0;
      controller.addListener(() => notifications++);

      final older = await controller.addExpense(
        amountMinor: 1250,
        category: ExpenseCategory.food,
        date: DateTime(2026, 4, 5),
        note: 'Lunch',
      );
      final newer = await controller.addExpense(
        amountMinor: 25000,
        category: ExpenseCategory.bills,
        date: DateTime(2026, 4, 18),
        note: 'Internet',
      );
      final previousMonth = await controller.addExpense(
        amountMinor: 9999,
        category: ExpenseCategory.shopping,
        date: DateTime(2026, 3, 28),
        note: 'Last month',
      );

      expect(notifications, 3);
      expect(
        controller.expenses.map((e) => e.id).toList(),
        <int?>[newer.id, older.id, previousMonth.id],
      );
      expect(controller.currentMonthExpenses, <Expense>[newer, older]);
      expect(controller.currentMonthTotalMinor, 26250);
      expect((await repo.getAll()).length, 3);
    });

    test('updateExpense updates repository, re-sorts, and rejects missing id', () async {
      final repo = FakeExpenseRepository(
        initialExpenses: <Expense>[
          Expense(
            id: 1,
            amountMinor: 1000,
            category: ExpenseCategory.food,
            date: DateTime(2026, 4, 5),
            note: 'Coffee',
          ),
          Expense(
            id: 2,
            amountMinor: 2000,
            category: ExpenseCategory.transport,
            date: DateTime(2026, 4, 10),
            note: 'Taxi',
          ),
        ],
      );
      final controller = ExpenseController(
        repository: repo,
        clock: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      final updated = controller.expenses.last.copyWith(
        amountMinor: 4500,
        category: ExpenseCategory.health,
        date: DateTime(2026, 4, 14),
        note: 'Clinic',
      );
      await controller.updateExpense(updated);

      expect(controller.expenses.first, updated);
      expect(controller.currentMonthTotalMinor, 6500);
      expect((await repo.getAll()).first, updated);

      await expectLater(
        () => controller.updateExpense(
          Expense(
            amountMinor: 500,
            category: ExpenseCategory.other,
            date: DateTime(2026, 4, 15),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('deleteExpense removes synchronously before await and restoreExpense restores with same id', () async {
      final initial = Expense(
        id: 7,
        amountMinor: 1850,
        category: ExpenseCategory.food,
        date: DateTime(2026, 4, 12),
        note: 'Dinner',
      );
      final repo = _ControlledDeleteRepository(
        initialExpenses: <Expense>[initial],
      );
      final completer = Completer<void>();
      repo.pendingDeleteCompleter = completer;

      final controller = ExpenseController(
        repository: repo,
        clock: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      var notifications = 0;
      controller.addListener(() => notifications++);

      final deleteFuture = controller.deleteExpense(7);

      // Synchronously removed from memory and listeners notified before await finishes.
      expect(controller.expenses, isEmpty);
      expect(controller.currentMonthTotalMinor, 0);
      expect(notifications, 1);

      completer.complete();
      final deleted = await deleteFuture;
      expect(deleted, initial);
      expect(await repo.getAll(), isEmpty);

      // Deleting unknown id returns null without notifying.
      expect(await controller.deleteExpense(999), isNull);
      expect(notifications, 1);

      // Undo via restoreExpense preserves ID and recalculates total.
      final restored = await controller.restoreExpense(deleted!);
      expect(restored, initial);
      expect(controller.expenses, <Expense>[initial]);
      expect(controller.currentMonthTotalMinor, 1850);
      expect(await repo.getAll(), <Expense>[initial]);
    });

    test('deleteExpense rolls back and rethrows when repository delete fails', () async {
      final first = Expense(
        id: 1,
        amountMinor: 1000,
        category: ExpenseCategory.food,
        date: DateTime(2026, 4, 5),
      );
      final second = Expense(
        id: 2,
        amountMinor: 2500,
        category: ExpenseCategory.transport,
        date: DateTime(2026, 4, 10),
      );
      final repo = _ControlledDeleteRepository(
        initialExpenses: <Expense>[first, second],
      );
      final controller = ExpenseController(
        repository: repo,
        clock: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      var notifications = 0;
      controller.addListener(() => notifications++);

      repo.deleteError = StateError('disk failure');

      await expectLater(() => controller.deleteExpense(2), throwsStateError);
      expect(controller.expenses, <Expense>[second, first]);
      expect(controller.currentMonthTotalMinor, 3500);
      // 1 notification for optimistic removal + 1 notification for rollback.
      expect(notifications, 2);
    });

    test('currentMonthExpenses filters accurately across month and year boundaries', () async {
      var now = DateTime(2026, 4, 30, 23, 59);
      final repo = FakeExpenseRepository(
        initialExpenses: <Expense>[
          Expense(
            id: 1,
            amountMinor: 50000,
            category: ExpenseCategory.food,
            date: DateTime(2025, 4, 15),
            note: 'Same month previous year',
          ),
          Expense(
            id: 2,
            amountMinor: 15000,
            category: ExpenseCategory.bills,
            date: DateTime(2026, 3, 31, 23, 59),
            note: 'End of March',
          ),
          Expense(
            id: 3,
            amountMinor: 20000,
            category: ExpenseCategory.food,
            date: DateTime(2026, 4, 1, 0, 0),
            note: 'Start of April',
          ),
          Expense(
            id: 4,
            amountMinor: 35000,
            category: ExpenseCategory.shopping,
            date: DateTime(2026, 4, 30, 23, 59),
            note: 'End of April',
          ),
          Expense(
            id: 5,
            amountMinor: 12000,
            category: ExpenseCategory.transport,
            date: DateTime(2026, 5, 1, 0, 0),
            note: 'Start of May',
          ),
        ],
      );

      final controller = ExpenseController(
        repository: repo,
        clock: () => now,
      );
      await controller.load();

      expect(
        controller.currentMonthExpenses.map((e) => e.id).toList(),
        <int?>[4, 3],
      );
      expect(controller.currentMonthTotalMinor, 55000);

      now = DateTime(2026, 5, 2);
      expect(
        controller.currentMonthExpenses.map((e) => e.id).toList(),
        <int?>[5],
      );
      expect(controller.currentMonthTotalMinor, 12000);
    });
  });
}
