import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocket_budget/data/expense_repository.dart';
import 'package:pocket_budget/models/expense.dart';
import 'package:pocket_budget/models/expense_category.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SqliteExpenseRepository', () {
    late Directory tempDir;
    late String dbPath;
    late SqliteExpenseRepository repository;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocket_budget_sqlite_');
      dbPath = p.join(tempDir.path, SqliteExpenseRepository.databaseName);
      repository = SqliteExpenseRepository(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
    });

    tearDown(() async {
      await repository.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('creates expenses table and date index on first access', () async {
      expect(await repository.getAll(), isEmpty);

      final db = await databaseFactoryFfi.openDatabase(dbPath);
      addTearDown(db.close);

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
        <Object?>[SqliteExpenseRepository.tableName],
      );
      expect(tables, hasLength(1));

      final indexes = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name = ?",
        <Object?>['idx_expenses_date_ms'],
      );
      expect(indexes, hasLength(1));
    });

    test('inserts expenses with auto-increment IDs and returns newest-first', () async {
      final oldest = await repository.insert(
        Expense(
          amountMinor: 1250,
          category: ExpenseCategory.food,
          date: DateTime(2026, 4, 1, 9, 0),
          note: 'Coffee',
        ),
      );
      final sameDayFirst = await repository.insert(
        Expense(
          amountMinor: 3400,
          category: ExpenseCategory.transport,
          date: DateTime(2026, 4, 10, 12, 30),
          note: 'Taxi',
        ),
      );
      final sameDaySecond = await repository.insert(
        Expense(
          amountMinor: 9900,
          category: ExpenseCategory.shopping,
          date: DateTime(2026, 4, 10, 12, 30),
          note: 'Shirt',
        ),
      );
      final newest = await repository.insert(
        Expense(
          amountMinor: 25000,
          category: ExpenseCategory.bills,
          date: DateTime(2026, 4, 15, 8, 15),
          note: 'Internet',
        ),
      );

      expect(oldest.id, 1);
      expect(sameDayFirst.id, 2);
      expect(sameDaySecond.id, 3);
      expect(newest.id, 4);

      final loaded = await repository.getAll();
      expect(
        loaded.map((e) => e.id).toList(),
        <int?>[4, 3, 2, 1],
      );
      expect(loaded.first, newest);
      expect(loaded.last, oldest);
    });

    test('updates existing expense and rejects update without id', () async {
      final saved = await repository.insert(
        Expense(
          amountMinor: 1500,
          category: ExpenseCategory.food,
          date: DateTime(2026, 4, 5),
          note: 'Lunch',
        ),
      );

      final updated = saved.copyWith(
        amountMinor: 2250,
        category: ExpenseCategory.health,
        date: DateTime(2026, 4, 6),
        note: 'Pharmacy',
      );
      await repository.update(updated);

      final loaded = await repository.getAll();
      expect(loaded, <Expense>[updated]);

      await expectLater(
        () => repository.update(
          Expense(
            amountMinor: 100,
            category: ExpenseCategory.other,
            date: DateTime(2026, 4, 6),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('deletes expense by id and restores with preserved id', () async {
      final first = await repository.insert(
        Expense(
          amountMinor: 1000,
          category: ExpenseCategory.food,
          date: DateTime(2026, 4, 2),
          note: 'Breakfast',
        ),
      );
      final second = await repository.insert(
        Expense(
          amountMinor: 5000,
          category: ExpenseCategory.bills,
          date: DateTime(2026, 4, 3),
          note: 'Water',
        ),
      );

      await repository.delete(first.id!);
      var loaded = await repository.getAll();
      expect(loaded, <Expense>[second]);

      // Restore with explicit original ID.
      final restored = await repository.insert(first);
      expect(restored.id, first.id);

      loaded = await repository.getAll();
      expect(loaded, <Expense>[second, first]);
    });

    test('persists exact integer amount_minor for USD and IQD across reopen', () async {
      const largeIqd = 150000000;
      const largeUsdCents = 123456789;

      final iqdExpense = await repository.insert(
        Expense(
          amountMinor: largeIqd,
          category: ExpenseCategory.other,
          date: DateTime(2026, 4, 12),
          note: 'IQD whole dinars',
        ),
      );
      final usdExpense = await repository.insert(
        Expense(
          amountMinor: largeUsdCents,
          category: ExpenseCategory.shopping,
          date: DateTime(2026, 4, 13),
          note: 'USD cents',
        ),
      );

      await repository.close();

      final reopenedRepo = SqliteExpenseRepository(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      addTearDown(reopenedRepo.close);

      final loaded = await reopenedRepo.getAll();
      expect(loaded, <Expense>[usdExpense, iqdExpense]);
      expect(loaded[0].amountMinor, isA<int>());
      expect(loaded[0].amountMinor, largeUsdCents);
      expect(loaded[1].amountMinor, isA<int>());
      expect(loaded[1].amountMinor, largeIqd);
    });

    test('falls back to ExpenseCategory.other for unknown category key', () async {
      expect(await repository.getAll(), isEmpty);

      final db = await databaseFactoryFfi.openDatabase(dbPath);
      addTearDown(db.close);
      await db.insert(SqliteExpenseRepository.tableName, <String, Object?>{
        'amount_minor': 750,
        'category': 'legacy_unknown_category',
        'date_ms': DateTime(2026, 4, 4).millisecondsSinceEpoch,
        'note': 'Legacy item',
      });

      final loaded = await repository.getAll();
      expect(loaded, hasLength(1));
      expect(loaded.single.category, ExpenseCategory.other);
      expect(loaded.single.amountMinor, 750);
    });
  });
}
