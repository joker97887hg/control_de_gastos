import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {

  static final DBHelper instance = DBHelper._internal();

  DBHelper._internal();

  Database? _database;



  // ========================
  // DATABASE GETTER
  // ========================

  Future<Database?> get database async {

    if (kIsWeb) {
      // WEB no usa SQLite
      return null;
    }

    if (_database != null) return _database!;

    _database = await _initDatabase();

    return _database!;
  }



  // ========================
  // INIT DATABASE
  // ========================

  Future<Database> _initDatabase() async {

    final dbPath = await getDatabasesPath();

    final path = join(dbPath, 'control_gastos.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );

  }



  // ========================
  // CREATE TABLE
  // ========================

  Future<void> _onCreate(Database db, int version) async {

    await db.execute('''

      CREATE TABLE expenses(

        id INTEGER PRIMARY KEY AUTOINCREMENT,

        userUid TEXT,

        description TEXT,

        amount REAL,

        date TEXT

      )

    ''');

  }



  // ========================
  // INSERT
  // ========================

  Future<int> insertExpense({

    required String userUid,

    required String description,

    required double amount,

    required DateTime date,

  }) async {

    if (kIsWeb) {

      // WEB no usa SQLite
      return 0;

    }

    final db = await database;

    return await db!.insert(

      'expenses',

      {
        'userUid': userUid,
        'description': description,
        'amount': amount,
        'date': date.toIso8601String(),
      },

    );

  }



  // ========================
  // GET EXPENSES
  // ========================

  Future<List<Map<String, dynamic>>> getExpenses(String userUid) async {

    if (kIsWeb) {

      return [];

    }

    final db = await database;

    return await db!.query(

      'expenses',

      where: 'userUid = ?',

      whereArgs: [userUid],

      orderBy: 'date DESC',

    );

  }



  // ========================
  // DELETE
  // ========================

  Future<int> deleteExpense(int id) async {

    if (kIsWeb) {

      return 0;

    }

    final db = await database;

    return await db!.delete(

      'expenses',

      where: 'id = ?',

      whereArgs: [id],

    );

  }



  // ========================
  // TOTAL
  // ========================

  Future<double> getTotal(String userUid) async {

    if (kIsWeb) {

      return 0;

    }

    final db = await database;

    final result = await db!.rawQuery(

      'SELECT SUM(amount) as total FROM expenses WHERE userUid = ?',

      [userUid],

    );

    return result.first['total'] == null

        ? 0

        : result.first['total'] as double;

  }

}