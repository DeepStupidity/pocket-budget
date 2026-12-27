import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_budget/data/settings_repository.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/models/budget_status.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:pocket_budget/state/expense_controller.dart';
import 'package:pocket_budget/state/settings_controller.dart';
import 'package:pocket_budget/utils/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_expense_repository.dart';
import 'fakes/fake_settings_repository.dart';

void main() {
  group('BudgetSummary.evaluate', () {
    test('returns noBudget when budgetMinor is null or <= 0', () {
      for (final invalidBudget in <int?>[null, 0, -1, -50000]) {
        final summary = BudgetSummary.evaluate(
          spentMinor: 25000,
          budgetMinor: invalidBudget,
        );
        expect(summary.spentMinor, 25000);
        expect(summary.budgetMinor, isNull);
        expect(summary.level, BudgetLevel.noBudget);
        expect(summary.remainingMinor, isNull);
        expect(summary.overBudgetMinor, isNull);
        expect(summary.percentUsed, isNull);
        expect(summary.progressFraction, 0.0);
      }
    });

    test('evaluates exact integer threshold boundaries without double rounding', () {
      final cases = <({
        String label,
        int spent,
        int budget,
        BudgetLevel level,
        int remaining,
        int over,
        int percent,
        double progress,
      })>[
        (
          label: '0%',
          spent: 0,
          budget: 1000,
          level: BudgetLevel.onTrack,
          remaining: 1000,
          over: 0,
          percent: 0,
          progress: 0.0,
        ),
        (
          label: '79% (799/1000)',
          spent: 799,
          budget: 1000,
          level: BudgetLevel.onTrack,
          remaining: 201,
          over: 0,
          percent: 79,
          progress: 0.799,
        ),
        (
          label: 'exact 80% (800/1000)',
          spent: 800,
          budget: 1000,
          level: BudgetLevel.warning80,
          remaining: 200,
          over: 0,
          percent: 80,
          progress: 0.8,
        ),
        (
          label: '99% (999/1000)',
          spent: 999,
          budget: 1000,
          level: BudgetLevel.warning80,
          remaining: 1,
          over: 0,
          percent: 99,
          progress: 0.999,
        ),
        (
          label: 'exact 100% (1000/1000)',
          spent: 1000,
          budget: 1000,
          level: BudgetLevel.exceeded100,
          remaining: 0,
          over: 0,
          percent: 100,
          progress: 1.0,
        ),
        (
          label: '125% (1250/1000)',
          spent: 1250,
          budget: 1000,
          level: BudgetLevel.exceeded100,
          remaining: -250,
          over: 250,
          percent: 125,
          progress: 1.0,
        ),
      ];

      for (final c in cases) {
        final summary = BudgetSummary.evaluate(
          spentMinor: c.spent,
          budgetMinor: c.budget,
        );
        expect(summary.level, c.level, reason: c.label);
        expect(summary.remainingMinor, c.remaining, reason: c.label);
        expect(summary.overBudgetMinor, c.over, reason: c.label);
        expect(summary.percentUsed, c.percent, reason: c.label);
        expect(summary.progressFraction, c.progress, reason: c.label);
      }
    });

    test('clamps defensive negative spentMinor safely to zero', () {
      final summary = BudgetSummary.evaluate(
        spentMinor: -500,
        budgetMinor: 1000,
      );
      expect(summary.spentMinor, -500);
      expect(summary.budgetMinor, 1000);
      expect(summary.level, BudgetLevel.onTrack);
      expect(summary.remainingMinor, 1000);
      expect(summary.overBudgetMinor, 0);
      expect(summary.percentUsed, 0);
      expect(summary.progressFraction, 0.0);
    });

    test('uses BigInt safely for multi-billion IQD and 60-bit budgets at 79%/80% boundaries', () {
      const hundredBillion = 100000000000;
      final below80Iqd = BudgetSummary.evaluate(
        spentMinor: 79999999999,
        budgetMinor: hundredBillion,
      );
      expect(below80Iqd.level, BudgetLevel.onTrack);
      expect(below80Iqd.percentUsed, 79);
      expect(below80Iqd.remainingMinor, 20000000001);
      expect(below80Iqd.overBudgetMinor, 0);

      final exact80Iqd = BudgetSummary.evaluate(
        spentMinor: 80000000000,
        budgetMinor: hundredBillion,
      );
      expect(exact80Iqd.level, BudgetLevel.warning80);
      expect(exact80Iqd.percentUsed, 80);
      expect(exact80Iqd.remainingMinor, 20000000000);
      expect(exact80Iqd.overBudgetMinor, 0);

      // 1 << 60 multiplied by 80/100 would overflow signed 64-bit int without BigInt.
      const largeBudget = 1 << 60;
      final thresholdFloor =
          (BigInt.from(largeBudget) * BigInt.from(80) ~/ BigInt.from(100))
              .toInt();

      final largeBelow80 = BudgetSummary.evaluate(
        spentMinor: thresholdFloor,
        budgetMinor: largeBudget,
      );
      expect(largeBelow80.level, BudgetLevel.onTrack);
      expect(largeBelow80.percentUsed, 79);
      expect(largeBelow80.remainingMinor, largeBudget - thresholdFloor);
      expect(largeBelow80.overBudgetMinor, 0);

      final largeAt80 = BudgetSummary.evaluate(
        spentMinor: thresholdFloor + 1,
        budgetMinor: largeBudget,
      );
      expect(largeAt80.level, BudgetLevel.warning80);
      expect(largeAt80.percentUsed, 80);
      expect(largeAt80.remainingMinor, largeBudget - (thresholdFloor + 1));
      expect(largeAt80.overBudgetMinor, 0);

      final largeAt100 = BudgetSummary.evaluate(
        spentMinor: largeBudget,
        budgetMinor: largeBudget,
      );
      expect(largeAt100.level, BudgetLevel.exceeded100);
      expect(largeAt100.percentUsed, 100);
      expect(largeAt100.remainingMinor, 0);
      expect(largeAt100.overBudgetMinor, 0);
      expect(largeAt100.progressFraction, 1.0);
    });

    test('supports value equality and hashCode', () {
      final a = BudgetSummary.evaluate(spentMinor: 800, budgetMinor: 1000);
      final b = BudgetSummary.evaluate(spentMinor: 800, budgetMinor: 1000);
      final c = BudgetSummary.evaluate(spentMinor: 801, budgetMinor: 1000);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('Budget threshold crossings', () {
    test('BudgetSummary.crossedThreshold and ExpenseController.crossedThreshold handle all transitions', () {
      final controller = ExpenseController(
        repository: FakeExpenseRepository(),
        now: () => DateTime(2026, 5, 10),
      );

      final transitions = <({
        BudgetLevel before,
        BudgetLevel after,
        BudgetLevel? expected,
      })>[
        // Upward crossings
        (
          before: BudgetLevel.onTrack,
          after: BudgetLevel.warning80,
          expected: BudgetLevel.warning80,
        ),
        (
          before: BudgetLevel.onTrack,
          after: BudgetLevel.exceeded100,
          expected: BudgetLevel.exceeded100,
        ),
        (
          before: BudgetLevel.warning80,
          after: BudgetLevel.exceeded100,
          expected: BudgetLevel.exceeded100,
        ),
        // Same-level transitions
        (
          before: BudgetLevel.noBudget,
          after: BudgetLevel.noBudget,
          expected: null,
        ),
        (
          before: BudgetLevel.onTrack,
          after: BudgetLevel.onTrack,
          expected: null,
        ),
        (
          before: BudgetLevel.warning80,
          after: BudgetLevel.warning80,
          expected: null,
        ),
        (
          before: BudgetLevel.exceeded100,
          after: BudgetLevel.exceeded100,
          expected: null,
        ),
        // Downward transitions
        (
          before: BudgetLevel.warning80,
          after: BudgetLevel.onTrack,
          expected: null,
        ),
        (
          before: BudgetLevel.exceeded100,
          after: BudgetLevel.warning80,
          expected: null,
        ),
        (
          before: BudgetLevel.exceeded100,
          after: BudgetLevel.onTrack,
          expected: null,
        ),
        // Transitions involving noBudget
        (
          before: BudgetLevel.noBudget,
          after: BudgetLevel.onTrack,
          expected: null,
        ),
        (
          before: BudgetLevel.noBudget,
          after: BudgetLevel.warning80,
          expected: null,
        ),
        (
          before: BudgetLevel.noBudget,
          after: BudgetLevel.exceeded100,
          expected: BudgetLevel.exceeded100,
        ),
        (
          before: BudgetLevel.onTrack,
          after: BudgetLevel.noBudget,
          expected: null,
        ),
        (
          before: BudgetLevel.warning80,
          after: BudgetLevel.noBudget,
          expected: null,
        ),
        (
          before: BudgetLevel.exceeded100,
          after: BudgetLevel.noBudget,
          expected: null,
        ),
      ];

      for (final t in transitions) {
        final reason = '${t.before.name} -> ${t.after.name}';
        expect(
          BudgetSummary.crossedThreshold(before: t.before, after: t.after),
          t.expected,
          reason: reason,
        );
        expect(
          controller.crossedThreshold(before: t.before, after: t.after),
          t.expected,
          reason: reason,
        );
      }
    });
  });

  group('ExpenseController budget helpers', () {
    test('exposes currentDate and computes totals and budget summaries across months', () async {
      var fakeNow = DateTime(2026, 4, 18, 9, 30);
      final repo = FakeExpenseRepository(
        initialExpenses: <Expense>[
          Expense(
            id: 1,
            amountMinor: 35000,
            category: ExpenseCategory.food,
            date: DateTime(2026, 2, 14),
          ),
          Expense(
            id: 2,
            amountMinor: 80000,
            category: ExpenseCategory.bills,
            date: DateTime(2026, 3, 20),
          ),
          Expense(
            id: 3,
            amountMinor: 60000,
            category: ExpenseCategory.transport,
            date: DateTime(2026, 4, 2),
          ),
          Expense(
            id: 4,
            amountMinor: 65000,
            category: ExpenseCategory.shopping,
            date: DateTime(2026, 4, 15),
          ),
        ],
      );

      final controller = ExpenseController(
        repository: repo,
        now: () => fakeNow,
      );
      await controller.load();

      expect(controller.currentDate, DateTime(2026, 4, 18, 9, 30));
      fakeNow = DateTime(2026, 4, 19, 12, 0);
      expect(controller.currentDate, DateTime(2026, 4, 19, 12, 0));

      expect(controller.totalMinorForMonth(DateTime(2026, 1, 15)), 0);
      expect(controller.totalMinorForMonth(DateTime(2026, 2, 28)), 35000);
      expect(controller.totalMinorForMonth(DateTime(2026, 3, 1)), 80000);
      expect(controller.totalMinorForMonth(DateTime(2026, 4, 30)), 125000);

      const budget = 100000;

      // April (125,000 / 100,000) -> exceeded100 (125%)
      final aprilSummary = controller.selectedMonthBudgetSummary(budget);
      expect(aprilSummary.level, BudgetLevel.exceeded100);
      expect(aprilSummary.spentMinor, 125000);
      expect(aprilSummary.percentUsed, 125);
      expect(aprilSummary.overBudgetMinor, 25000);
      expect(aprilSummary.remainingMinor, -25000);

      // March (80,000 / 100,000) -> warning80 (80%)
      final marchSummary = controller.budgetSummaryForMonth(
        DateTime(2026, 3, 10),
        budget,
      );
      expect(marchSummary.level, BudgetLevel.warning80);
      expect(marchSummary.percentUsed, 80);

      // February (35,000 / 100,000) -> onTrack (35%)
      controller.selectMonth(DateTime(2026, 2));
      final febSelected = controller.selectedMonthBudgetSummary(budget);
      expect(febSelected.level, BudgetLevel.onTrack);
      expect(febSelected.percentUsed, 35);
      expect(febSelected.remainingMinor, 65000);

      // No budget -> noBudget even when expenses exist
      final noBudgetSummary = controller.selectedMonthBudgetSummary(null);
      expect(noBudgetSummary.level, BudgetLevel.noBudget);
      expect(noBudgetSummary.spentMinor, 35000);
    });
  });

  group('AppCurrency.maxBudgetMinor & MoneyFormatter budget validation', () {
    test('defines expected maxBudgetMinor caps and checks isWithinBudgetCap', () {
      expect(AppCurrency.iqd.maxBudgetMinor, 100000000000);
      expect(AppCurrency.usd.maxBudgetMinor, 10000000000);

      expect(MoneyFormatter.isWithinBudgetCap(0, AppCurrency.iqd), isFalse);
      expect(MoneyFormatter.isWithinBudgetCap(-1, AppCurrency.iqd), isFalse);
      expect(
        MoneyFormatter.isWithinBudgetCap(100000000000, AppCurrency.iqd),
        isTrue,
      );
      expect(
        MoneyFormatter.isWithinBudgetCap(100000000001, AppCurrency.iqd),
        isFalse,
      );

      expect(MoneyFormatter.isWithinBudgetCap(0, AppCurrency.usd), isFalse);
      expect(
        MoneyFormatter.isWithinBudgetCap(10000000000, AppCurrency.usd),
        isTrue,
      );
      expect(
        MoneyFormatter.isWithinBudgetCap(10000000001, AppCurrency.usd),
        isFalse,
      );

      expect(
        MoneyFormatter.maxBudgetError(AppCurrency.iqd),
        'Maximum budget is 100,000,000,000 IQD',
      );
      expect(
        MoneyFormatter.maxBudgetError(AppCurrency.usd),
        r'Maximum budget is $100,000,000.00',
      );
    });

    test('validates and parses IQD budget inputs including caps and invalid forms', () {
      expect(
        MoneyFormatter.validateBudgetInput('100000000000', AppCurrency.iqd),
        isNull,
      );
      expect(
        MoneyFormatter.parseValidBudgetMinor(
          '100,000,000,000 IQD',
          AppCurrency.iqd,
        ),
        100000000000,
      );
      expect(
        MoneyFormatter.parseValidBudgetMinor('500000', AppCurrency.iqd),
        500000,
      );

      expect(
        MoneyFormatter.validateBudgetInput('100000000001', AppCurrency.iqd),
        'Maximum budget is 100,000,000,000 IQD',
      );
      expect(
        MoneyFormatter.parseValidBudgetMinor('100000000001', AppCurrency.iqd),
        isNull,
      );

      // 64-bit overflow digits with non-zero digits return maxBudgetError,
      // while all-zero overflow returns invalidExpenseError.
      expect(
        MoneyFormatter.validateBudgetInput(
          '99999999999999999999999',
          AppCurrency.iqd,
        ),
        'Maximum budget is 100,000,000,000 IQD',
      );
      expect(
        MoneyFormatter.validateBudgetInput(
          '00000000000000000000000',
          AppCurrency.iqd,
        ),
        'Enter a valid whole-dinar amount',
      );

      for (final invalid in <String>[
        '',
        '   ',
        '0',
        '-500',
        '250.5',
        '100.00',
        'abc',
      ]) {
        expect(
          MoneyFormatter.validateBudgetInput(invalid, AppCurrency.iqd),
          'Enter a valid whole-dinar amount',
          reason: 'IQD input "$invalid"',
        );
        expect(
          MoneyFormatter.parseValidBudgetMinor(invalid, AppCurrency.iqd),
          isNull,
          reason: 'IQD input "$invalid"',
        );
      }
    });

    test('validates and parses USD budget inputs including caps and invalid forms', () {
      expect(
        MoneyFormatter.validateBudgetInput('100000000.00', AppCurrency.usd),
        isNull,
      );
      expect(
        MoneyFormatter.parseValidBudgetMinor(
          r'$100,000,000.00',
          AppCurrency.usd,
        ),
        10000000000,
      );
      expect(
        MoneyFormatter.parseValidBudgetMinor('1250.5', AppCurrency.usd),
        125050,
      );

      expect(
        MoneyFormatter.validateBudgetInput('100000000.01', AppCurrency.usd),
        r'Maximum budget is $100,000,000.00',
      );
      expect(
        MoneyFormatter.parseValidBudgetMinor('100000000.01', AppCurrency.usd),
        isNull,
      );
      expect(
        MoneyFormatter.validateBudgetInput(
          '999999999999999999999.00',
          AppCurrency.usd,
        ),
        r'Maximum budget is $100,000,000.00',
      );

      for (final invalid in <String>[
        '',
        '   ',
        '0',
        '0.00',
        '-12.50',
        '12.345',
        'abc',
      ]) {
        expect(
          MoneyFormatter.validateBudgetInput(invalid, AppCurrency.usd),
          'Enter a valid amount (e.g. 12.50)',
          reason: 'USD input "$invalid"',
        );
        expect(
          MoneyFormatter.parseValidBudgetMinor(invalid, AppCurrency.usd),
          isNull,
          reason: 'USD input "$invalid"',
        );
      }
    });
  });

  group('SettingsController.clearMonthlyBudget', () {
    test('clears monthly budget in FakeSettingsRepository and persists across reloads', () async {
      final repo = FakeSettingsRepository();
      final controller = SettingsController(repository: repo);
      await controller.load();

      await controller.setMonthlyBudget(750000);
      expect(controller.monthlyBudgetMinor, 750000);

      final reloadedWithBudget = SettingsController(repository: repo);
      await reloadedWithBudget.load();
      expect(reloadedWithBudget.monthlyBudgetMinor, 750000);

      await reloadedWithBudget.clearMonthlyBudget();
      expect(reloadedWithBudget.monthlyBudgetMinor, isNull);

      final reloadedCleared = SettingsController(repository: repo);
      await reloadedCleared.load();
      expect(reloadedCleared.monthlyBudgetMinor, isNull);
    });

    test('clears monthly budget in SharedPreferencesSettingsRepository and persists across reloads', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'currency': 'USD',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesSettingsRepository(prefs);

      final controller = SettingsController(repository: repo);
      await controller.load();
      await controller.setMonthlyBudget(250000);
      expect(prefs.getInt('monthly_budget_minor'), 250000);

      final reloaded = SettingsController(
        repository: SharedPreferencesSettingsRepository(prefs),
      );
      await reloaded.load();
      expect(reloaded.monthlyBudgetMinor, 250000);

      await reloaded.clearMonthlyBudget();
      expect(reloaded.monthlyBudgetMinor, isNull);
      expect(prefs.getInt('monthly_budget_minor'), isNull);

      final reloadedAfterClear = SettingsController(
        repository: SharedPreferencesSettingsRepository(prefs),
      );
      await reloadedAfterClear.load();
      expect(reloadedAfterClear.monthlyBudgetMinor, isNull);
    });
  });
}
