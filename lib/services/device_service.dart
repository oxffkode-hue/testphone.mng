// import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../db/schema.dart';

class Device {
  final String id;
  final String assetCode;
  final String manufacturer;
  final String modelName;
  final String? phoneNumber;
  final String? serialNumber;
  final String? borrower;
  final String? department;
  final String status; // AVAILABLE, CHECKED_OUT, OVERDUE
  final String? memo;
  final DateTime createdAt;
  final DateTime updatedAt;

  Device({
    required this.id,
    required this.assetCode,
    required this.manufacturer,
    required this.modelName,
    this.phoneNumber,
    this.serialNumber,
    this.borrower,
    this.department,
    required this.status,
    this.memo,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      DeviceTable.id: id,
      DeviceTable.assetCode: assetCode,
      DeviceTable.manufacturer: manufacturer,
      DeviceTable.modelName: modelName,
      DeviceTable.phoneNumber: phoneNumber,
      DeviceTable.serialNumber: serialNumber,
      DeviceTable.borrower: borrower,
      DeviceTable.department: department,
      DeviceTable.status: status,
      DeviceTable.memo: memo,
      DeviceTable.createdAt: createdAt.toIso8601String(),
      DeviceTable.updatedAt: updatedAt.toIso8601String(),
    };
  }

  factory Device.fromMap(Map<String, dynamic> map) {
    return Device(
      id: map[DeviceTable.id],
      assetCode: map[DeviceTable.assetCode],
      manufacturer: map[DeviceTable.manufacturer],
      modelName: map[DeviceTable.modelName],
      phoneNumber: map[DeviceTable.phoneNumber],
      serialNumber: map[DeviceTable.serialNumber],
      borrower: map[DeviceTable.borrower],
      department: map[DeviceTable.department],
      status: map[DeviceTable.status],
      memo: map[DeviceTable.memo],
      createdAt: DateTime.parse(map[DeviceTable.createdAt]),
      updatedAt: DateTime.parse(map[DeviceTable.updatedAt]),
    );
  }
}

class DeviceService {
  final dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<Device> createDevice({
    required String manufacturer,
    required String modelName,
    String? phoneNumber,
    String? serialNumber,
    String? borrower,
    String? department,
    String? memo,
  }) async {
    final db = await dbHelper.database;
    // Generate simple asset code or UUID. Using UUID part for uniqueness or a custom logic.
    // For this project, let's use AST-{short-uuid}
    final id = _uuid.v4();
    final assetCode = 'AST-${id.substring(0, 8).toUpperCase()}';
    final now = DateTime.now();

    final device = Device(
      id: id,
      assetCode: assetCode,
      manufacturer: manufacturer,
      modelName: modelName,
      phoneNumber: phoneNumber,
      serialNumber: serialNumber,
      borrower: borrower,
      department: department,
      status: 'AVAILABLE',
      memo: memo,
      createdAt: now,
      updatedAt: now,
    );

    await db.insert(DeviceTable.tableName, device.toMap());
    return device;
  }

  Future<List<Device>> getAllDevices() async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    // 1. Update status to OVERDUE for devices whose expectedReturnAt has passed
    // We look at the latest CHECKOUT log for each device
    await db.execute(
      '''
      UPDATE ${DeviceTable.tableName}
      SET ${DeviceTable.status} = 'OVERDUE'
      WHERE ${DeviceTable.id} IN (
        SELECT ${UsageLogTable.deviceId}
        FROM ${UsageLogTable.tableName}
        WHERE ${UsageLogTable.action} = 'CHECKOUT'
        AND ${UsageLogTable.expectedReturnAt} < ?
      )
      AND ${DeviceTable.status} = 'CHECKED_OUT'
    ''',
      [now],
    );

    // 2. Query all devices
    final orderBy = '${DeviceTable.createdAt} DESC';
    final result = await db.query(DeviceTable.tableName, orderBy: orderBy);
    return result.map((json) => Device.fromMap(json)).toList();
  }

  Future<Device?> getDeviceByAssetCode(String assetCode) async {
    final db = await dbHelper.database;
    final result = await db.query(
      DeviceTable.tableName,
      where: '${DeviceTable.assetCode} = ?',
      whereArgs: [assetCode],
    );

    if (result.isNotEmpty) {
      return Device.fromMap(result.first);
    }
    return null;
  }

  Future<int> updateDeviceStatus(String id, String status) async {
    final db = await dbHelper.database;
    final row = {
      DeviceTable.status: status,
      DeviceTable.updatedAt: DateTime.now().toIso8601String(),
    };
    return await db.update(
      DeviceTable.tableName,
      row,
      where: '${DeviceTable.id} = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteDevice(String id) async {
    final db = await dbHelper.database;
    await db.transaction((txn) async {
      // 1. Delete associated usage logs
      await txn.delete(
        UsageLogTable.tableName,
        where: '${UsageLogTable.deviceId} = ?',
        whereArgs: [id],
      );
      // 2. Delete the device
      await txn.delete(
        DeviceTable.tableName,
        where: '${DeviceTable.id} = ?',
        whereArgs: [id],
      );
    });
  }

  // Method to check for OVERDUE devices would be needed, but logic is effectively:
  // IF status == CHECKED_OUT AND today > expectedReturnAt THEN OVERDUE.
  // However, Device table doesn't have expectedReturnAt, UsageLog does.
  // So 'OVERDUE' status in Device table is a derived state or needs to be synced.
  // For simplicity, we can update it when fetching or via a periodic check.
  // Or, we can just rely on the UI to calculate it?
  // User Prompt says: "status | AVAILABLE / CHECKED_OUT / OVERDUE" in Device table.
  // So we should update this status explicitly.
}
