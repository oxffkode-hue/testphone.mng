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
    String? deviceId,
    String? manufacturer,
    String? borrowerName,
    String? borrowerTeam,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await dbHelper.database;

    String query =
        '''
      SELECT 
        ${UsageLogTable.tableName}.*, 
        ${DeviceTable.tableName}.${DeviceTable.modelName} as device_modelName,
        ${DeviceTable.tableName}.${DeviceTable.assetCode} as device_assetCode,
        ${DeviceTable.tableName}.${DeviceTable.manufacturer} as device_manufacturer
      FROM ${UsageLogTable.tableName}
      LEFT JOIN ${DeviceTable.tableName} 
      ON ${UsageLogTable.tableName}.${UsageLogTable.deviceId} = ${DeviceTable.tableName}.${DeviceTable.id}
    ''';

    List<String> conditions = [];
    List<dynamic> args = [];

    if (deviceId != null && deviceId.isNotEmpty) {
      conditions.add(
        '${UsageLogTable.tableName}.${UsageLogTable.deviceId} = ?',
      );
      args.add(deviceId);
    }

    if (manufacturer != null && manufacturer.isNotEmpty) {
      conditions.add(
        '${DeviceTable.tableName}.${DeviceTable.manufacturer} = ?',
      );
      args.add(manufacturer);
    }

    if (borrowerName != null && borrowerName.isNotEmpty) {
      conditions.add(
        '${UsageLogTable.tableName}.${UsageLogTable.borrowerName} LIKE ?',
      );
      args.add('%$borrowerName%');
    }

    if (borrowerTeam != null && borrowerTeam.isNotEmpty) {
      conditions.add(
        '${UsageLogTable.tableName}.${UsageLogTable.borrowerTeam} LIKE ?',
      );
      args.add('%$borrowerTeam%');
    }

    if (startDate != null) {
      conditions.add(
        '${UsageLogTable.tableName}.${UsageLogTable.createdAt} >= ?',
      );
      args.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      conditions.add(
        '${UsageLogTable.tableName}.${UsageLogTable.createdAt} <= ?',
      );
      // End date should include the entire day, so we might want to ensure it's at 23:59:59 if passed as pure date
      // Assuming caller handles time part or we compare strings if YYYY-MM-DD
      args.add(endDate.toIso8601String());
    }

    if (conditions.isNotEmpty) {
      query += ' WHERE ${conditions.join(' AND ')}';
    }

    query +=
        ' ORDER BY ${UsageLogTable.tableName}.${UsageLogTable.createdAt} DESC';

    final result = await db.rawQuery(query, args);
    return result.map((json) => UsageLog.fromMap(json)).toList();
  }
}
