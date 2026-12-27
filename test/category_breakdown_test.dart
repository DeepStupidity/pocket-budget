import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_budget/models/category_breakdown.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/state/expense_controller.dart';

import 'fakes/fake_expense_repository.dart';

void main() {
  group('CategoryBreakdownItem', () {
    test('supports value equality and hashCode', () {
      const a = CategoryBreakdownItem(
        category: ExpenseCategory.food,
        totalMinor: 25000,
        count: 2,
        percentOfTotal: 50,
        shareFraction: 0.5,
      );
      const b = CategoryBreakdownItem(
        category: ExpenseCategory.food,
        totalMinor: 25000,
        count: 2,
        percentOfTotal: 50,
        shareFraction: 0.5,
      );
      const c = CategoryBreakdownItem(
        category: ExpenseCategory.bills,
        totalMinor: 25000,
        count: 2,
        percentOfTotal: 50,
        shareFraction: 0.5,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('ExpenseController category breakdown', () {
    test('empty month returns an unmodifiable empty list', () async {
      final controller = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 15000,
              category: ExpenseCategory.food,
              date: DateTime(2026, 3, 10),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      final selected = controller.selectedMonthCategoryBreakdown;
      final forJan = controller.categoryBreakdownForMonth(DateTime(2026, 1, 20));

      expect(selected, isEmpty);
      expect(forJan, isEmpty);
      expect(
        () => selected.add(
          const CategoryBreakdownItem(
            category: ExpenseCategory.food,
            totalMinor: 1,
            count: 1,
            percentOfTotal: 100,
            shareFraction: 1.0,
          ),
        ),
        throwsUnsupportedError,
      );
      expect(
        () => forJan.add(
          const CategoryBreakdownItem(
            category: ExpenseCategory.other,
            totalMinor: 1,
            count: 1,
            percentOfTotal: 100,
            shareFraction: 1.0,
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('skips zero-amount and non-positive expenses', () async {
      final controller = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 0,
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 2),
            ),
            Expense(
              id: 2,
              amountMinor: -500,
              category: ExpenseCategory.bills,
              date: DateTime(2026, 4, 3),
            ),
            Expense(
              id: 3,
              amountMinor: 0,
              category: ExpenseCategory.transport,
              date: DateTime(2026, 3, 10),
            ),
            Expense(
              id: 4,
              amountMinor: 4000,
              category: ExpenseCategory.transport,
              date: DateTime(2026, 3, 12),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      // April contains only 0 and negative amounts -> empty breakdown.
      expect(controller.selectedMonthCategoryBreakdown, isEmpty);

      // March skips the 0-amount transport expense in both sum and count.
      final marchBreakdown = controller.categoryBreakdownForMonth(
        DateTime(2026, 3, 25),
      );
      expect(marchBreakdown, hasLength(1));
      expect(marchBreakdown.single.category, ExpenseCategory.transport);
      expect(marchBreakdown.single.totalMinor, 4000);
      expect(marchBreakdown.single.count, 1);
      expect(marchBreakdown.single.percentOfTotal, 100);
      expect(marchBreakdown.single.shareFraction, 1.0);
    });

    test('groups by ExpenseCategory, sums totalMinor, counts items, and sorts descending', () async {
      final controller = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 1000,
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 1),
            ),
            Expense(
              id: 2,
              amountMinor: 2000,
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 5),
            ),
            Expense(
              id: 3,
              amountMinor: 6000,
              category: ExpenseCategory.bills,
              date: DateTime(2026, 4, 8),
            ),
            Expense(
              id: 4,
              amountMinor: 1000,
              category: ExpenseCategory.health,
              date: DateTime(2026, 4, 12),
            ),
            // Different month should not affect April.
            Expense(
              id: 5,
              amountMinor: 99999,
              category: ExpenseCategory.shopping,
              date: DateTime(2026, 3, 30),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 20),
      );
      await controller.load();

      final breakdown = controller.selectedMonthCategoryBreakdown;
      expect(breakdown.map((e) => e.category).toList(), <ExpenseCategory>[
        ExpenseCategory.bills,
        ExpenseCategory.food,
        ExpenseCategory.health,
      ]);

      expect(
        breakdown,
        const <CategoryBreakdownItem>[
          CategoryBreakdownItem(
            category: ExpenseCategory.bills,
            totalMinor: 6000,
            count: 1,
            percentOfTotal: 60,
            shareFraction: 0.6,
          ),
          CategoryBreakdownItem(
            category: ExpenseCategory.food,
            totalMinor: 3000,
            count: 2,
            percentOfTotal: 30,
            shareFraction: 0.3,
          ),
          CategoryBreakdownItem(
            category: ExpenseCategory.health,
            totalMinor: 1000,
            count: 1,
            percentOfTotal: 10,
            shareFraction: 0.1,
          ),
        ],
      );
    });

    test('breaks equal totalMinor ties deterministically by ExpenseCategory.index ascending', () async {
      // Insert in reverse enum order to verify sorting does not depend on insertion order.
      final controller = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 5000,
              category: ExpenseCategory.other,
              date: DateTime(2026, 4, 2),
            ),
            Expense(
              id: 2,
              amountMinor: 2500,
              category: ExpenseCategory.health,
              date: DateTime(2026, 4, 3),
            ),
            Expense(
              id: 3,
              amountMinor: 2500,
              category: ExpenseCategory.health,
              date: DateTime(2026, 4, 4),
            ),
            Expense(
              id: 4,
              amountMinor: 5000,
              category: ExpenseCategory.bills,
              date: DateTime(2026, 4, 5),
            ),
            Expense(
              id: 5,
              amountMinor: 5000,
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 6),
            ),
            Expense(
              id: 6,
              amountMinor: 9000,
              category: ExpenseCategory.shopping,
              date: DateTime(2026, 4, 7),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await controller.load();

      final breakdown = controller.selectedMonthCategoryBreakdown;
      expect(
        breakdown.map((e) => e.category).toList(),
        <ExpenseCategory>[
          ExpenseCategory.shopping, // 9000
          ExpenseCategory.food, // 5000, index 0
          ExpenseCategory.bills, // 5000, index 2
          ExpenseCategory.health, // 5000, index 4
          ExpenseCategory.other, // 5000, index 5
        ],
      );
      for (final item in breakdown.skip(1)) {
        expect(item.totalMinor, 5000);
      }
    });

    test('computes BigInt percentOfTotal accurately with half-up rounding and zero int64 overflow', () async {
      // 1. Multi-billion IQD totals (100,000,000,000+ IQD)
      final billionController = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 120000000000, // 120B IQD
              category: ExpenseCategory.bills,
              date: DateTime(2026, 4, 1),
            ),
            Expense(
              id: 2,
              amountMinor: 80000000000, // 80B IQD
              category: ExpenseCategory.shopping,
              date: DateTime(2026, 4, 2),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await billionController.load();

      final billionBreakdown = billionController.selectedMonthCategoryBreakdown;
      expect(billionBreakdown[0].category, ExpenseCategory.bills);
      expect(billionBreakdown[0].totalMinor, 120000000000);
      expect(billionBreakdown[0].percentOfTotal, 60);
      expect(billionBreakdown[0].shareFraction, 0.6);
      expect(billionBreakdown[1].category, ExpenseCategory.shopping);
      expect(billionBreakdown[1].totalMinor, 80000000000);
      expect(billionBreakdown[1].percentOfTotal, 40);
      expect(billionBreakdown[1].shareFraction, 0.4);

      // 2. 1 << 60 scale across 4 categories (each < 2^63, grandTotal = 2^62, catTotal * 100 > int64)
      const quarterLarge = 1 << 60;
      final sixtyBitController = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: quarterLarge * 2, // 50% (2^61 < 2^63)
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 1),
            ),
            Expense(
              id: 2,
              amountMinor: quarterLarge, // 25%
              category: ExpenseCategory.transport,
              date: DateTime(2026, 4, 2),
            ),
            Expense(
              id: 3,
              amountMinor: quarterLarge, // 25%
              category: ExpenseCategory.bills,
              date: DateTime(2026, 4, 3),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await sixtyBitController.load();

      final sixtyBitBreakdown =
          sixtyBitController.selectedMonthCategoryBreakdown;
      expect(sixtyBitBreakdown, hasLength(3));
      expect(sixtyBitBreakdown[0].percentOfTotal, 50);
      expect(sixtyBitBreakdown[0].shareFraction, 0.5);
      expect(sixtyBitBreakdown[1].percentOfTotal, 25);
      expect(sixtyBitBreakdown[1].shareFraction, 0.25);
      expect(sixtyBitBreakdown[2].percentOfTotal, 25);
      expect(sixtyBitBreakdown[2].shareFraction, 0.25);

      // 3. Half-up rounding & small non-zero slices: 0.5% -> 1%, 0.1% -> 0% with positive shareFraction.
      // Grand total = 1000: 994 (99.4% -> 99), 5 (0.5% -> 1), 1 (0.1% -> 0, shareFraction = 0.001).
      final roundingController = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 994,
              category: ExpenseCategory.bills,
              date: DateTime(2026, 4, 1),
            ),
            Expense(
              id: 2,
              amountMinor: 5,
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 2),
            ),
            Expense(
              id: 3,
              amountMinor: 1,
              category: ExpenseCategory.other,
              date: DateTime(2026, 4, 3),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await roundingController.load();

      final roundingBreakdown =
          roundingController.selectedMonthCategoryBreakdown;
      expect(roundingBreakdown[0].percentOfTotal, 99);
      expect(roundingBreakdown[1].percentOfTotal, 1);
      expect(roundingBreakdown[2].percentOfTotal, 0);
      expect(roundingBreakdown[2].shareFraction, greaterThan(0.0));
      expect(roundingBreakdown[2].shareFraction, 0.001);

      // Also verify 1/3 -> 33% and 2/3 -> 67%.
      final thirdsController = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[
            Expense(
              id: 1,
              amountMinor: 2,
              category: ExpenseCategory.food,
              date: DateTime(2026, 4, 1),
            ),
            Expense(
              id: 2,
              amountMinor: 1,
              category: ExpenseCategory.transport,
              date: DateTime(2026, 4, 2),
            ),
          ],
        ),
        now: () => DateTime(2026, 4, 15),
      );
      await thirdsController.load();
      final thirdsBreakdown = thirdsController.selectedMonthCategoryBreakdown;
      expect(thirdsBreakdown[0].percentOfTotal, 67);
      expect(thirdsBreakdown[1].percentOfTotal, 33);
    });

    test('switching selectedMonth and CRUD mutations update breakdown accurately', () async {
      final febFood = Expense(
        id: 1,
        amountMinor: 3000,
        category: ExpenseCategory.food,
        date: DateTime(2026, 2, 10),
      );
      final marBills = Expense(
        id: 2,
        amountMinor: 7000,
        category: ExpenseCategory.bills,
        date: DateTime(2026, 3, 12),
      );
      final aprTransport = Expense(
        id: 3,
        amountMinor: 5000,
        category: ExpenseCategory.transport,
        date: DateTime(2026, 4, 8),
      );

      final controller = ExpenseController(
        repository: FakeExpenseRepository(
          initialExpenses: <Expense>[febFood, marBills, aprTransport],
        ),
        now: () => DateTime(2026, 4, 20),
      );
      await controller.load();

      // Initially April.
      expect(controller.selectedMonthCategoryBreakdown.single.category,
          ExpenseCategory.transport);

      // goToPreviousMonth -> March.
      controller.goToPreviousMonth();
      expect(controller.selectedMonth, DateTime(2026, 3));
      expect(controller.selectedMonthCategoryBreakdown.single.category,
          ExpenseCategory.bills);

      // selectMonth -> February.
      controller.selectMonth(DateTime(2026, 2, 18));
      expect(controller.selectedMonth, DateTime(2026, 2));
      expect(controller.selectedMonthCategoryBreakdown.single.category,
          ExpenseCategory.food);

      // addExpense in February changes order and percentages.
      final addedFebShopping = await controller.addExpense(
        amountMinor: 9000,
        category: ExpenseCategory.shopping,
        date: DateTime(2026, 2, 22),
      );
      expect(
        controller.selectedMonthCategoryBreakdown.map((e) => e.category),
        <ExpenseCategory>[ExpenseCategory.shopping, ExpenseCategory.food],
      );
      expect(controller.selectedMonthCategoryBreakdown[0].percentOfTotal, 75);
      expect(controller.selectedMonthCategoryBreakdown[1].percentOfTotal, 25);

      // updateExpense moving febFood from Feb -> March updates both months.
      await controller.updateExpense(
        febFood.copyWith(date: DateTime(2026, 3, 15)),
      );
      expect(
        controller.selectedMonthCategoryBreakdown.single.category,
        ExpenseCategory.shopping,
      );
      expect(controller.selectedMonthCategoryBreakdown.single.percentOfTotal, 100);
      expect(
        controller
            .categoryBreakdownForMonth(DateTime(2026, 3))
            .map((e) => e.category),
        <ExpenseCategory>[ExpenseCategory.bills, ExpenseCategory.food],
      );

      // deleteExpense removes from breakdown and restoreExpense puts it back.
      final deleted = await controller.deleteExpense(addedFebShopping.id!);
      expect(controller.selectedMonthCategoryBreakdown, isEmpty);

      await controller.restoreExpense(deleted!);
      expect(controller.selectedMonthCategoryBreakdown, hasLength(1));
      expect(
        controller.selectedMonthCategoryBreakdown.single.category,
        ExpenseCategory.shopping,
      );

      // goToNextMonth -> March.
      controller.goToNextMonth();
      expect(controller.selectedMonth, DateTime(2026, 3));
      expect(controller.selectedMonthCategoryBreakdown, hasLength(2));
    });
  });
}
