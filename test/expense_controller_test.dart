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

    test('now injection normalizes selectedMonth to DateTime(year, month) and defaults to current month', () {
      final nowController = ExpenseController(
        repository: FakeExpenseRepository(),
        now: () => DateTime(2026, 12, 27, 14, 30, 45),
      );

      expect(nowController.selectedMonth, DateTime(2026, 12));
      expect(nowController.selectedMonth.day, 1);
      expect(nowController.selectedMonth.hour, 0);
      expect(nowController.isSelectedMonthCurrent, isTrue);
      expect(nowController.canGoNextMonth, isFalse);

      final clockController = ExpenseController(
        repository: FakeExpenseRepository(),
        clock: () => DateTime(2026, 7, 19, 9, 15),
      );
      expect(clockController.selectedMonth, DateTime(2026, 7));
      expect(clockController.isSelectedMonthCurrent, isTrue);
    });

    test('month navigation moves across months/years, clamps future months, and notifies only on change', () {
      final controller = ExpenseController(
        repository: FakeExpenseRepository(),
        now: () => DateTime(2026, 2, 18),
      );

      var notifications = 0;
      controller.addListener(() => notifications++);

      // Already on current month: goToNextMonth is a no-op and does not notify.
      expect(controller.canGoNextMonth, isFalse);
      controller.goToNextMonth();
      expect(controller.selectedMonth, DateTime(2026, 2));
      expect(notifications, 0);

      // Selecting same month (with non-1st day) does not notify.
      controller.selectMonth(DateTime(2026, 2, 28, 23, 59));
      expect(controller.selectedMonth, DateTime(2026, 2));
      expect(notifications, 0);

      // Selecting future month clamps to current month (already current -> no notify).
      controller.selectMonth(DateTime(2027, 8, 5));
      expect(controller.selectedMonth, DateTime(2026, 2));
      expect(notifications, 0);

      // Navigate backwards across year boundary: Feb 2026 -> Jan 2026 -> Dec 2025.
      controller.goToPreviousMonth();
      expect(controller.selectedMonth, DateTime(2026, 1));
      expect(controller.isSelectedMonthCurrent, isFalse);
      expect(controller.canGoNextMonth, isTrue);
      expect(notifications, 1);

      controller.goToPreviousMonth();
      expect(controller.selectedMonth, DateTime(2025, 12));
      expect(controller.canGoNextMonth, isTrue);
      expect(notifications, 2);

      // Selecting a future month from a past month clamps to current month and notifies once.
      controller.selectMonth(DateTime(2026, 9, 10));
      expect(controller.selectedMonth, DateTime(2026, 2));
      expect(controller.isSelectedMonthCurrent, isTrue);
      expect(controller.canGoNextMonth, isFalse);
      expect(notifications, 3);

      // Navigating back then forward returns to current month.
      controller.goToPreviousMonth();
      expect(controller.selectedMonth, DateTime(2026, 1));
      controller.goToNextMonth();
      expect(controller.selectedMonth, DateTime(2026, 2));
      expect(controller.canGoNextMonth, isFalse);
      expect(notifications, 5);
    });

    test('selectedMonthExpenses, selectedMonthTotalMinor, and selectedMonthCount support large exact sums', () async {
      final repo = FakeExpenseRepository(
        initialExpenses: <Expense>[
          Expense(
            id: 1,
            amountMinor: 5000000000,
            category: ExpenseCategory.bills,
            date: DateTime(2026, 3, 5, 9, 0),
          ),
          Expense(
            id: 2,
            amountMinor: 7345678900,
            category: ExpenseCategory.shopping,
            date: DateTime(2026, 3, 21, 18, 30),
          ),
          Expense(
            id: 3,
            amountMinor: 1234567890,
            category: ExpenseCategory.food,
            date: DateTime(2026, 4, 4, 12, 0),
          ),
        ],
      );

      final controller = ExpenseController(
        repository: repo,
        now: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      expect(controller.selectedMonth, DateTime(2026, 4));
      expect(controller.selectedMonthCount, 1);
      expect(controller.selectedMonthTotalMinor, 1234567890);

      controller.goToPreviousMonth();
      expect(controller.selectedMonth, DateTime(2026, 3));
      expect(controller.selectedMonthCount, 2);
      expect(
        controller.selectedMonthExpenses.map((e) => e.id).toList(),
        <int?>[2, 1],
      );
      expect(controller.selectedMonthTotalMinor, 12345678900);
      expect(
        () => controller.selectedMonthExpenses.add(
          Expense(
            amountMinor: 100,
            category: ExpenseCategory.other,
            date: DateTime(2026, 3, 1),
          ),
        ),
        throwsUnsupportedError,
      );

      // Compatibility getters remain anchored to current month even while viewing March.
      expect(controller.currentMonthExpenses.map((e) => e.id).toList(), <int?>[3]);
      expect(controller.currentMonthTotalMinor, 1234567890);

      controller.selectMonth(DateTime(2026, 1));
      expect(controller.selectedMonthExpenses, isEmpty);
      expect(controller.selectedMonthTotalMinor, 0);
      expect(controller.selectedMonthCount, 0);
    });

    test('CRUD updates selectedMonth getters accurately for selected and non-selected months', () async {
      final marchExpense = Expense(
        id: 10,
        amountMinor: 4000,
        category: ExpenseCategory.food,
        date: DateTime(2026, 3, 12),
        note: 'March meal',
      );
      final aprilExpense = Expense(
        id: 11,
        amountMinor: 7500,
        category: ExpenseCategory.transport,
        date: DateTime(2026, 4, 8),
        note: 'April ride',
      );

      final repo = FakeExpenseRepository(
        initialExpenses: <Expense>[marchExpense, aprilExpense],
      );
      final controller = ExpenseController(
        repository: repo,
        now: () => DateTime(2026, 4, 20),
      );
      await controller.load();

      // View March 2026.
      controller.selectMonth(DateTime(2026, 3));
      expect(controller.selectedMonthTotalMinor, 4000);
      expect(controller.selectedMonthCount, 1);

      // Adding to selected month updates selectedMonth* immediately, leaving currentMonth* untouched.
      final addedInMarch = await controller.addExpense(
        amountMinor: 2500,
        category: ExpenseCategory.bills,
        date: DateTime(2026, 3, 25),
        note: 'March utility',
      );
      expect(controller.selectedMonthCount, 2);
      expect(controller.selectedMonthTotalMinor, 6500);
      expect(
        controller.selectedMonthExpenses.map((e) => e.id).toList(),
        <int?>[addedInMarch.id, marchExpense.id],
      );
      expect(controller.currentMonthTotalMinor, 7500);

      // Adding to non-selected month (April) leaves March selectedMonth* unchanged.
      final addedInApril = await controller.addExpense(
        amountMinor: 3000,
        category: ExpenseCategory.food,
        date: DateTime(2026, 4, 15),
        note: 'April lunch',
      );
      expect(controller.selectedMonthCount, 2);
      expect(controller.selectedMonthTotalMinor, 6500);
      expect(controller.currentMonthTotalMinor, 10500);

      // Updating a selected-month expense to another month removes it from selectedMonth*.
      await controller.updateExpense(
        addedInMarch.copyWith(date: DateTime(2026, 4, 19)),
      );
      expect(controller.selectedMonthCount, 1);
      expect(controller.selectedMonthTotalMinor, 4000);
      expect(controller.currentMonthTotalMinor, 13000);

      // Deleting from non-selected month leaves selectedMonth* unchanged; deleting from selected month updates it.
      await controller.deleteExpense(addedInApril.id!);
      expect(controller.selectedMonthCount, 1);
      expect(controller.selectedMonthTotalMinor, 4000);
      expect(controller.currentMonthTotalMinor, 10000);

      final deletedMarch = await controller.deleteExpense(marchExpense.id!);
      expect(controller.selectedMonthCount, 0);
      expect(controller.selectedMonthTotalMinor, 0);

      await controller.restoreExpense(deletedMarch!);
      expect(controller.selectedMonthCount, 1);
      expect(controller.selectedMonthTotalMinor, 4000);
    });
  });
}
