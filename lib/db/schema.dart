class DeviceTable {
  static const String tableName = 'Device';
  static const String id = 'id';
  static const String assetCode = 'assetCode';
  static const String manufacturer = 'manufacturer';
  static const String modelName = 'modelName';
  static const String phoneNumber = 'phoneNumber';
  static const String serialNumber = 'serialNumber';
  static const String borrower = 'borrower';
  static const String department = 'department';
  static const String status = 'status';
  static const String memo = 'memo';
  static const String createdAt = 'createdAt';
  static const String updatedAt = 'updatedAt';

  static const String createQuery =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $assetCode TEXT UNIQUE NOT NULL,
      $manufacturer TEXT NOT NULL,
      $modelName TEXT NOT NULL,
      $phoneNumber TEXT,
      $serialNumber TEXT,
      $borrower TEXT,
      $department TEXT,
      $status TEXT NOT NULL,
      $memo TEXT,
      $createdAt TEXT NOT NULL,
      $updatedAt TEXT NOT NULL
    )
  ''';
}

class UsageLogTable {
  static const String tableName = 'UsageLog';
  static const String id = 'id';
  static const String deviceId = 'deviceId';
  static const String borrowerName = 'borrowerName';
  static const String borrowerTeam = 'borrowerTeam';
  static const String action = 'action';
  static const String expectedReturnAt = 'expectedReturnAt';
  static const String createdAt = 'createdAt';

  static const String createQuery =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $deviceId TEXT NOT NULL,
      $borrowerName TEXT NOT NULL,
      $borrowerTeam TEXT NOT NULL,
      $action TEXT NOT NULL,
      $expectedReturnAt TEXT,
      $createdAt TEXT NOT NULL,
      FOREIGN KEY ($deviceId) REFERENCES ${DeviceTable.tableName} (${DeviceTable.id})
    )
  ''';
}
