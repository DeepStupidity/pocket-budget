import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/expense.dart';

/// Abstraction for reading and writing expenses so state logic can be tested
/// with an in-memory fake or real SQLite via `sqflite_common_ffi`.
abstract class ExpenseRepository {
  Future<List<Expense>> getAll();
  Future<Expense> insert(Expense expense);
  Future<void> update(Expense expense);
  Future<void> delete(int id);
  Future<List<Expense>> replaceAll(List<Expense> expenses);
}

/// Offline expense persistence backed by SQLite (`sqflite`).
class SqliteExpenseRepository implements ExpenseRepository {
  SqliteExpenseRepository({
    this._databaseFactory,
    this._databasePath,
  });

  static const String databaseName = 'pocket_budget.db';
  static const String tableName = 'expenses';
  static const int databaseVersion = 1;

  final DatabaseFactory? _databaseFactory;
  final String? _databasePath;
  Future<Database>? _dbFuture;

  Future<Database> _database() {
    final existing = _dbFuture;
    if (existing != null) return existing;
    final created = _open();
    _dbFuture = created;
    return created;
  }

  Future<Database> _open() async {
    try {
      final resolvedPath =
          _databasePath ??
          join(
            await (_databaseFactory?.getDatabasesPath() ?? getDatabasesPath()),
            databaseName,
          );
      final factory = _databaseFactory;
      if (factory != null) {
        return await factory.openDatabase(
          resolvedPath,
          options: OpenDatabaseOptions(
            version: databaseVersion,
            onCreate: _onCreate,
          ),
        );
      }
      return await openDatabase(
        resolvedPath,
        version: databaseVersion,
        onCreate: _onCreate,
      );
    } catch (_) {
      _dbFuture = null;
      rethrow;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount_minor INTEGER NOT NULL,
        category TEXT NOT NULL,
        date_ms INTEGER NOT NULL,
        note TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_expenses_date_ms ON $tableName (date_ms DESC)',
    );
  }

  @override
  Future<List<Expense>> getAll() async {
    final db = await _database();
    final rows = await db.query(tableName, orderBy: 'date_ms DESC, id DESC');
    return rows.map(Expense.fromMap).toList();
  }

  @override
  Future<Expense> insert(Expense expense) async {
    final db = await _database();
    final insertedId = await db.insert(
      tableName,
      expense.toMap(),
      conflictAlgorithm: expense.id != null
          ? ConflictAlgorithm.replace
          : ConflictAlgorithm.abort,
    );
    return expense.copyWith(id: insertedId);
  }

  @override
  Future<void> update(Expense expense) async {
    final id = expense.id;
    if (id == null) {
      throw ArgumentError.notNull('expense.id');
    }
    final db = await _database();
    await db.update(
      tableName,
      expense.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _database();
    await db.delete(tableName, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  @override
  Future<List<Expense>> replaceAll(List<Expense> expenses) async {
    final db = await _database();
    return db.transaction((txn) async {
      await txn.delete(tableName);
      final saved = <Expense>[];
      for (final expense in expenses) {
        final insertedId = await txn.insert(
          tableName,
          expense.toMap(),
          conflictAlgorithm: expense.id != null
              ? ConflictAlgorithm.replace
              : ConflictAlgorithm.abort,
        );
        saved.add(expense.copyWith(id: insertedId));
      }
      return saved;
    });
  }

  Future<void> close() async {
    final future = _dbFuture;
    _dbFuture = null;
    if (future != null) {
      final db = await future;
      if (db.isOpen) {
        await db.close();
      }
    }
  }
}
