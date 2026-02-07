// import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../db/schema.dart';

class UsageLog {
  final String id;
  final String deviceId;
  final String borrowerName;
  final String borrowerTeam;
  final String action; // CHECKOUT, RETURN
  final DateTime? expectedReturnAt;
  final DateTime createdAt;

  // Additional fields for joining (Optional, but useful for UI)
  final String? deviceName;
  final String? assetCode;

  UsageLog({
    required this.id,
    required this.deviceId,
    required this.borrowerName,
    required this.borrowerTeam,
    required this.action,
    this.expectedReturnAt,
    required this.createdAt,
    this.deviceName,
    this.assetCode,
  });

  Map<String, dynamic> toMap() {
    return {
      UsageLogTable.id: id,
      UsageLogTable.deviceId: deviceId,
      UsageLogTable.borrowerName: borrowerName,
      UsageLogTable.borrowerTeam: borrowerTeam,
      UsageLogTable.action: action,
      UsageLogTable.expectedReturnAt: expectedReturnAt?.toIso8601String(),
      UsageLogTable.createdAt: createdAt.toIso8601String(),
    };
  }

  factory UsageLog.fromMap(Map<String, dynamic> map) {
    return UsageLog(
      id: map[UsageLogTable.id],
      deviceId: map[UsageLogTable.deviceId],
      borrowerName: map[UsageLogTable.borrowerName],
      borrowerTeam: map[UsageLogTable.borrowerTeam],
      action: map[UsageLogTable.action],
      expectedReturnAt: map[UsageLogTable.expectedReturnAt] != null
          ? DateTime.parse(map[UsageLogTable.expectedReturnAt])
          : null,
      createdAt: DateTime.parse(map[UsageLogTable.createdAt]),
      deviceName: map['device_modelName'], // Joined column
      assetCode: map['device_assetCode'], // Joined column
    );
  }
}

class UsageService {
  final dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<UsageLog> addLog({
    required String deviceId,
    required String borrowerName,
    required String borrowerTeam,
    required String action, // CHECKOUT or RETURN
    DateTime? expectedReturnAt,
  }) async {
    final db = await dbHelper.database;
    final id = _uuid.v4();
    final now = DateTime.now();

    final log = UsageLog(
      id: id,
      deviceId: deviceId,
      borrowerName: borrowerName,
      borrowerTeam: borrowerTeam,
      action: action,
      expectedReturnAt: expectedReturnAt,
      createdAt: now,
    );

    await db.insert(UsageLogTable.tableName, log.toMap());
    return log;
  }

  Future<List<UsageLog>> getLogs({
    String? deviceId, // Filter by specific device
  }) async {
    final db = await dbHelper.database;

    // Join with Device table to get device details
    // "SELECT UsageLog.*, Device.modelName as device_modelName, Device.assetCode as device_assetCode FROM UsageLog LEFT JOIN Device ON UsageLog.deviceId = Device.id ..."

    String query =
        '''
      SELECT 
        ${UsageLogTable.tableName}.*, 
        ${DeviceTable.tableName}.${DeviceTable.modelName} as device_modelName,
        ${DeviceTable.tableName}.${DeviceTable.assetCode} as device_assetCode
      FROM ${UsageLogTable.tableName}
      LEFT JOIN ${DeviceTable.tableName} 
      ON ${UsageLogTable.tableName}.${UsageLogTable.deviceId} = ${DeviceTable.tableName}.${DeviceTable.id}
    ''';

    List<String> whereArgs = [];
    if (deviceId != null) {
      query +=
          ' WHERE ${UsageLogTable.tableName}.${UsageLogTable.deviceId} = ?';
      whereArgs.add(deviceId);
    }

    query +=
        ' ORDER BY ${UsageLogTable.tableName}.${UsageLogTable.createdAt} DESC';

    final result = await db.rawQuery(query, whereArgs);
    return result.map((json) => UsageLog.fromMap(json)).toList();
  }
}
