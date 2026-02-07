import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'schema.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('app_01.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute(DeviceTable.createQuery);
    await db.execute(UsageLogTable.createQuery);
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new columns for version 2
      await db.execute(
        'ALTER TABLE ${DeviceTable.tableName} ADD COLUMN ${DeviceTable.serialNumber} TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DeviceTable.tableName} ADD COLUMN ${DeviceTable.borrower} TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DeviceTable.tableName} ADD COLUMN ${DeviceTable.department} TEXT',
      );
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
