# 테스트폰 관리앱 재현 가이드 (plan.md)

> 이 문서는 Claude Code에게 전달하여 동일한 앱을 처음부터 재현하는 데 사용합니다.
> 각 단계를 순서대로 실행하고, "수동 작업" 항목은 사람이 직접 처리해야 합니다.

---

## 앱 개요

**앱 이름:** 테스트폰관리
**목적:** 회사 내 테스트용 스마트폰의 반출/반납을 관리하는 오프라인 자산 관리 앱
**플랫폼:** Flutter (iOS / Android 공통)
**아키텍처:** 로컬 SQLite DB, 외부 서버 없음, 로그인 없음
**언어:** Dart, 한국어 UI
**버전:** 1.0.0+1

---

## 1단계: 개발 환경 준비 (수동 작업)

> Claude Code가 수행할 수 없는 환경 설치 작업입니다. 사람이 직접 수행해야 합니다.

### 1.1 Flutter SDK 설치

```bash
# macOS - Homebrew 사용
brew install flutter

# 또는 공식 사이트에서 다운로드: https://flutter.dev/docs/get-started/install
```

**필요 버전:** Dart SDK `^3.10.7` 이상 (Flutter 3.32 이상 권장)

설치 확인:
```bash
flutter doctor
```

모든 항목에 체크(✓)가 되어야 합니다. 특히:
- Flutter SDK
- Android toolchain (Android Studio + SDK)
- Xcode (iOS 빌드용, macOS만)
- VS Code 또는 Android Studio

### 1.2 iOS 빌드 환경 (macOS 전용)

```bash
# Xcode 설치 (App Store에서)
# Xcode Command Line Tools
xcode-select --install

# CocoaPods 설치
sudo gem install cocoapods
```

### 1.3 Android 빌드 환경

- Android Studio 설치 (https://developer.android.com/studio)
- Android SDK 설치 (API Level 21 이상)
- Android Studio에서: SDK Manager → Android SDK → SDK Tools → Android SDK Build-Tools 체크

---

## 2단계: 프로젝트 생성 (Claude Code 수행)

```bash
# 새 Flutter 프로젝트 생성
flutter create --org com.yourcompany app_01
cd app_01

# 불필요한 기본 파일 정리
# lib/main.dart 는 덮어씁니다
```

---

## 3단계: 의존성 설정 (Claude Code 수행)

`pubspec.yaml` 을 아래 내용으로 교체합니다:

```yaml
name: app_01
description: "테스트폰 관리 앱"
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ^3.10.7

dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter

  cupertino_icons: ^1.0.8
  sqflite: ^2.4.2
  path: ^1.9.1
  path_provider: ^2.1.5
  qr_flutter: ^4.1.0
  mobile_scanner: ^7.1.4
  permission_handler: ^12.0.1
  intl: ^0.20.2
  uuid: ^4.5.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  flutter_launcher_icons: ^0.14.4

flutter:
  uses-material-design: true
  assets:
    - assets/images/splash_logo.png
```

의존성 설치:
```bash
flutter pub get
```

---

## 4단계: 에셋 디렉토리 준비 (수동 작업)

> 이미지 파일은 Claude Code가 직접 생성할 수 없습니다. 아래 경로에 파일을 직접 추가해야 합니다.

```
assets/
└── images/
    ├── splash_logo.png   ← 스플래시 화면에 표시될 로고 (어두운 배경에 맞게 제작)
    └── app_icon.png      ← 앱 아이콘 (1024×1024px 정사각형 PNG)
```

**요구사항:**
- `splash_logo.png`: 앱 로고, 배경 #1E1E22 (어두운 회색)에 맞는 밝은 색 또는 투명 배경
- `app_icon.png`: 1024×1024px, 아이콘 주변 여백 10% 이상 권장

---

## 5단계: 플랫폼 설정 (Claude Code 수행)

### 5.1 iOS - Info.plist 수정

파일: `ios/Runner/Info.plist`

`<dict>` 태그 내에 아래 항목들을 추가합니다:

```xml
<!-- 앱 표시 이름 -->
<key>CFBundleDisplayName</key>
<string>테스트폰관리</string>

<!-- 카메라 권한 요청 메시지 -->
<key>NSCameraUsageDescription</key>
<string>이 앱은 기기 QR 코드를 스캔하기 위해 카메라 권한이 필요합니다.</string>

<!-- iPhone 전용 -->
<key>LSRequiresIPhoneOS</key>
<true/>
```

### 5.2 Android - AndroidManifest.xml 수정

파일: `android/app/src/main/AndroidManifest.xml`

`<manifest>` 태그 아래에 카메라 권한 추가:
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

`<application>` 태그의 `android:label` 값 변경:
```xml
<application
    android:label="테스트폰관리"
    ...>
```

---

## 6단계: 소스 코드 작성 (Claude Code 수행)

아래 파일들을 순서대로 생성합니다.

### 파일 구조

```
lib/
├── db/
│   ├── schema.dart
│   └── database_helper.dart
├── services/
│   ├── device_service.dart
│   └── usage_service.dart
├── pages/
│   ├── splash_page.dart
│   ├── device_list_page.dart
│   ├── device_create_page.dart
│   ├── device_qr_page.dart
│   ├── scan_page.dart
│   └── usage_history_page.dart
├── widgets/
│   └── device_action_dialogs.dart
└── main.dart
```

---

### 6.1 파일: `lib/db/schema.dart`

```dart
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

  static const String createQuery = '''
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

  static const String createQuery = '''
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
```

---

### 6.2 파일: `lib/db/database_helper.dart`

```dart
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
```

---

### 6.3 파일: `lib/services/device_service.dart`

```dart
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
    final id = _uuid.v4();
    // 자산코드: AST-{UUID 앞 8자리 대문자}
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

    // 반납 예정일이 지난 CHECKED_OUT 기기를 자동으로 OVERDUE 처리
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
      // 1. 연관된 사용 로그 먼저 삭제
      await txn.delete(
        UsageLogTable.tableName,
        where: '${UsageLogTable.deviceId} = ?',
        whereArgs: [id],
      );
      // 2. 기기 삭제
      await txn.delete(
        DeviceTable.tableName,
        where: '${DeviceTable.id} = ?',
        whereArgs: [id],
      );
    });
  }
}
```

---

### 6.4 파일: `lib/services/usage_service.dart`

```dart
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

  // JOIN으로 가져오는 필드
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
      deviceName: map['device_modelName'],
      assetCode: map['device_assetCode'],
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
    required String action, // 'CHECKOUT' 또는 'RETURN'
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

    String query = '''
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
      conditions.add('${UsageLogTable.tableName}.${UsageLogTable.deviceId} = ?');
      args.add(deviceId);
    }

    if (manufacturer != null && manufacturer.isNotEmpty) {
      conditions.add('${DeviceTable.tableName}.${DeviceTable.manufacturer} = ?');
      args.add(manufacturer);
    }

    if (borrowerName != null && borrowerName.isNotEmpty) {
      conditions.add('${UsageLogTable.tableName}.${UsageLogTable.borrowerName} LIKE ?');
      args.add('%$borrowerName%');
    }

    if (borrowerTeam != null && borrowerTeam.isNotEmpty) {
      conditions.add('${UsageLogTable.tableName}.${UsageLogTable.borrowerTeam} LIKE ?');
      args.add('%$borrowerTeam%');
    }

    if (startDate != null) {
      conditions.add('${UsageLogTable.tableName}.${UsageLogTable.createdAt} >= ?');
      args.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      conditions.add('${UsageLogTable.tableName}.${UsageLogTable.createdAt} <= ?');
      args.add(endDate.toIso8601String());
    }

    if (conditions.isNotEmpty) {
      query += ' WHERE ${conditions.join(' AND ')}';
    }

    query += ' ORDER BY ${UsageLogTable.tableName}.${UsageLogTable.createdAt} DESC';

    final result = await db.rawQuery(query, args);
    return result.map((json) => UsageLog.fromMap(json)).toList();
  }
}
```

---

### 6.5 파일: `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'pages/device_list_page.dart';
import 'pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // 상태바 투명화 및 아이콘 색상 설정
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '자산 관리 (Admin)',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3270A1),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
        ),
      ),
      home: const SplashPage(),
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko', 'KR')],
      locale: const Locale('ko', 'KR'),
    );
  }
}
```

---

### 6.6 파일: `lib/pages/splash_page.dart`

```dart
import 'package:flutter/material.dart';
import 'device_list_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  _navigateToHome() async {
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DeviceListPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E22),
      body: Center(
        child: Image.asset(
          'assets/images/splash_logo.png',
          width: screenWidth * 0.5,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
```

---

### 6.7 파일: `lib/pages/device_list_page.dart`

```dart
import 'package:flutter/material.dart';
import '../services/device_service.dart';
import 'device_create_page.dart';
import 'scan_page.dart';
import 'usage_history_page.dart';
import '../widgets/device_action_dialogs.dart';

class DeviceListPage extends StatefulWidget {
  const DeviceListPage({super.key});

  @override
  State<DeviceListPage> createState() => _DeviceListPageState();
}

class _DeviceListPageState extends State<DeviceListPage> {
  final DeviceService _deviceService = DeviceService();
  List<Device> _devices = [];
  bool _isLoading = true;
  String _filterStatus = 'ALL'; // ALL, AVAILABLE, CHECKED_OUT, OVERDUE
  final TextEditingController _searchController = TextEditingController();
  String _appliedSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearch() {
    setState(() {
      _appliedSearchQuery = _searchController.text.toLowerCase().trim();
    });
  }

  Future<void> _loadDevices() async {
    setState(() => _isLoading = true);
    final devices = await _deviceService.getAllDevices();
    setState(() {
      _devices = devices;
      _isLoading = false;
    });
  }

  List<Device> get _filteredDevices {
    List<Device> filtered = _devices;

    if (_filterStatus != 'ALL') {
      filtered = filtered.where((d) => d.status == _filterStatus).toList();
    }

    if (_appliedSearchQuery.isNotEmpty) {
      filtered = filtered.where((d) {
        final model = d.modelName.toLowerCase();
        final manufacturer = d.manufacturer.toLowerCase();
        final assetCode = d.assetCode.toLowerCase();
        final phone = (d.phoneNumber ?? '').toLowerCase();
        return model.contains(_appliedSearchQuery) ||
            manufacturer.contains(_appliedSearchQuery) ||
            assetCode.contains(_appliedSearchQuery) ||
            phone.contains(_appliedSearchQuery);
      }).toList();
    }

    return filtered;
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'AVAILABLE': return '반출가능';
      case 'CHECKED_OUT': return '반출';
      case 'OVERDUE': return '연체';
      default: return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'AVAILABLE': return Colors.green;
      case 'CHECKED_OUT': return const Color(0xFFFF9800);
      case 'OVERDUE': return Colors.red;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, int> counts = {
      'ALL': _devices.length,
      'AVAILABLE': _devices.where((d) => d.status == 'AVAILABLE').length,
      'CHECKED_OUT': _devices.where((d) => d.status == 'CHECKED_OUT').length,
      'OVERDUE': _devices.where((d) => d.status == 'OVERDUE').length,
    };

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E22),
      appBar: AppBar(
        title: const Text(
          '테스트용 스마트폰 관리앱',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white70),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UsageHistoryPage(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white70),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ScanPage()),
              );
              _loadDevices();
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2C2C32), Color(0xFF1E1E22)],
          ),
        ),
        child: Column(
          children: [
            // 검색바
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _handleSearch(),
                decoration: InputDecoration(
                  hintText: '기기명, 제조사, 자산코드, 전화번호 검색',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white54),
                          onPressed: () {
                            _searchController.clear();
                            _handleSearch();
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.arrow_forward, color: Colors.blue),
                        onPressed: _handleSearch,
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: const Color(0xFF333338).withOpacity(0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
            // 상태 필터 카드 행
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildFilterCard('전체', 'ALL', counts['ALL']!),
                  _buildFilterCard('반출가능', 'AVAILABLE', counts['AVAILABLE']!),
                  _buildFilterCard('반출', 'CHECKED_OUT', counts['CHECKED_OUT']!),
                  _buildFilterCard('연체', 'OVERDUE', counts['OVERDUE']!),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.blue))
                  : _filteredDevices.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: _filteredDevices.length,
                      itemBuilder: (context, index) {
                        return _buildDeviceCard(_filteredDevices[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildFilterCard(String label, String status, int count) {
    final isSelected = _filterStatus == status;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: GestureDetector(
          onTap: () => setState(() => _filterStatus = status),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: isSelected
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3270A1), Color(0xFF1E4B7A)],
                    )
                  : null,
              color: isSelected ? null : const Color(0xFF333338),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceCard(Device device) {
    final isCheckedOut = device.status == 'CHECKED_OUT';
    final isOverdue = device.status == 'OVERDUE';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isOverdue
            ? Colors.red.withOpacity(0.05)
            : isCheckedOut
            ? const Color(0xFF3270A1).withOpacity(0.05)
            : const Color(0xFF333338).withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverdue
              ? Colors.red.withOpacity(0.3)
              : isCheckedOut
              ? const Color(0xFF3270A1).withOpacity(0.3)
              : Colors.white.withOpacity(0.05),
          width: isCheckedOut || isOverdue ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _getStatusColor(device.status).withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isCheckedOut || isOverdue ? Icons.lock_outline : Icons.phone_android,
            color: _getStatusColor(device.status),
          ),
        ),
        title: Text(
          '${device.manufacturer} ${device.modelName}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            device.assetCode,
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(device.status).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getStatusLabel(device.status),
                style: TextStyle(
                  color: _getStatusColor(device.status),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.info_outline, size: 20, color: Colors.white.withOpacity(0.4)),
              onPressed: () => _showDeviceDetailDialog(device),
            ),
          ],
        ),
        onTap: () {
          DeviceActionDialogs.showProcessDialog(context, device, () => _loadDevices());
        },
      ),
    );
  }

  void _showDeviceDetailDialog(Device device) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('기기 상세 정보'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('제조사', device.manufacturer),
            _buildDetailRow('모델명', device.modelName),
            _buildDetailRow('자산코드', device.assetCode),
            _buildDetailRow('전화번호', device.phoneNumber ?? '미등록'),
            _buildDetailRow('시리얼번호', device.serialNumber ?? '미등록'),
            _buildDetailRow('현재상태', _getStatusLabel(device.status)),
            if (device.memo != null && device.memo!.isNotEmpty)
              _buildDetailRow('메모', device.memo!),
          ],
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () async {
                  final confirmed = await _showDeleteConfirmationDialog();
                  if (confirmed == true && context.mounted) {
                    Navigator.pop(context);
                    await _deviceService.deleteDevice(device.id);
                    _loadDevices();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('기기가 삭제되었습니다.')),
                      );
                    }
                  }
                },
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                child: const Text('기기 삭제'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('확인'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirmationDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('기기 삭제 확인'),
        content: const Text('이 기기를 정말 삭제하시겠습니까?\n삭제된 데이터는 복구할 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('정말 삭제'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: const Color(0xFF333338).withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.unarchive_outlined, size: 80, color: Colors.white.withOpacity(0.2)),
          ),
          const SizedBox(height: 24),
          const Text(
            '등록된 기기가 없습니다.',
            style: TextStyle(color: Colors.white54, fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3270A1), Color(0xFF1E4B7A)]),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DeviceCreatePage()),
          );
          _loadDevices();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
        icon: const Icon(Icons.add_circle_outline, color: Colors.white),
        label: const Text('기기 등록', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
```

---

### 6.8 파일: `lib/pages/device_create_page.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../services/device_service.dart';
import 'device_qr_page.dart';

class DeviceCreatePage extends StatefulWidget {
  const DeviceCreatePage({super.key});

  @override
  State<DeviceCreatePage> createState() => _DeviceCreatePageState();
}

class _DeviceCreatePageState extends State<DeviceCreatePage> {
  final _formKey = GlobalKey<FormState>();
  String _selectedManufacturer = '';
  final _modelNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _memoController = TextEditingController();

  final DeviceService _deviceService = DeviceService();
  bool _isSaving = false;

  Future<void> _saveDevice() async {
    if (_selectedManufacturer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('제조사를 선택해주세요.')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final device = await _deviceService.createDevice(
        manufacturer: _selectedManufacturer,
        modelName: _modelNameController.text,
        phoneNumber: _phoneController.text.isNotEmpty ? _phoneController.text : null,
        serialNumber: _serialNumberController.text.isNotEmpty ? _serialNumberController.text : null,
        memo: _memoController.text.isNotEmpty ? _memoController.text : null,
      );

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => DeviceQRPage(device: device)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('오류 발생: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('새 기기 등록')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('제조사 선택', style: TextStyle(fontSize: 14, color: Colors.white70)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildManufacturerOption('아이폰', Icons.apple),
                  const SizedBox(width: 8),
                  _buildManufacturerOption('갤럭시', null, isSamsung: true),
                  const SizedBox(width: 8),
                  _buildManufacturerOption('기타', Icons.devices_other),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _modelNameController,
                decoration: const InputDecoration(labelText: '모델명 (예: Galaxy S24)'),
                validator: (value) => value == null || value.isEmpty ? '필수 입력입니다.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: '전화번호 (선택)'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _serialNumberController,
                decoration: const InputDecoration(labelText: '시리얼번호 (선택)'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _memoController,
                decoration: const InputDecoration(labelText: '메모 (선택)'),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveDevice,
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: _isSaving
                      ? const CircularProgressIndicator()
                      : const Text('등록 및 QR 생성'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManufacturerOption(String label, dynamic icon, {bool isSamsung = false}) {
    final isSelected = _selectedManufacturer == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedManufacturer = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF3270A1).withOpacity(0.2)
                : const Color(0xFF333338).withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF3270A1)
                  : (_selectedManufacturer.isEmpty
                      ? Colors.red.withOpacity(0.3)
                      : Colors.white12),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              if (isSamsung)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0C4DA2),
                    borderRadius: BorderRadius.all(Radius.elliptical(30, 20)),
                  ),
                  child: const Text(
                    'SAMSUNG',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 6,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                )
              else if (icon is IconData)
                Icon(icon, size: 20, color: isSelected ? Colors.white : Colors.white70),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

### 6.9 파일: `lib/pages/device_qr_page.dart`

```dart
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/device_service.dart';

class DeviceQRPage extends StatelessWidget {
  final Device device;

  const DeviceQRPage({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR 코드 생성')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('아래 QR 코드를 인쇄하여 기기에 부착하세요.', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrImageView(
                    data: device.assetCode,
                    version: QrVersions.auto,
                    size: 200.0,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    device.assetCode,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  Text('${device.manufacturer} ${device.modelName}'),
                  if (device.phoneNumber != null) Text(device.phoneNumber!),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('실제 인쇄 크기: 4mm x 4mm (QR만 해당)', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('닫기'),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

### 6.10 파일: `lib/pages/scan_page.dart`

```dart
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/device_service.dart';
import '../widgets/device_action_dialogs.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final DeviceService _deviceService = DeviceService();
  bool _isProcessing = false;

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? code = barcodes.first.rawValue;
    if (code == null) return;

    setState(() => _isProcessing = true);

    try {
      final device = await _deviceService.getDeviceByAssetCode(code);
      if (!mounted) return;

      if (device == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('등록되지 않은 자산입니다.')),
        );
        setState(() => _isProcessing = false);
        return;
      }

      await DeviceActionDialogs.showProcessDialog(context, device, () {
        if (mounted) Navigator.pop(context);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('오류: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR 스캔')),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              onDetect: _onDetect,
              errorBuilder: (context, error) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 16),
                      Text('카메라 오류: ${error.errorCode.name}', style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('뒤로 가기'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5)),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code_scanner, color: Colors.blue),
                SizedBox(width: 12),
                Text('기기의 QR 코드를 스캐너 중앙에 놓아주세요.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

---

### 6.11 파일: `lib/pages/usage_history_page.dart`

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/usage_service.dart';

class UsageHistoryPage extends StatefulWidget {
  const UsageHistoryPage({super.key});

  @override
  State<UsageHistoryPage> createState() => _UsageHistoryPageState();
}

class _UsageHistoryPageState extends State<UsageHistoryPage> {
  final UsageService _usageService = UsageService();
  List<UsageLog> _logs = [];
  bool _isLoading = true;

  String? _selectedManufacturer;
  final TextEditingController _borrowerController = TextEditingController();
  final TextEditingController _teamController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isFilterExpanded = false;

  final List<String> _manufacturers = ['전체', '아이폰', '갤럭시', '기타'];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  @override
  void dispose() {
    _borrowerController.dispose();
    _teamController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);

    DateTime? adjustedEndDate;
    if (_endDate != null) {
      adjustedEndDate = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
    }

    final logs = await _usageService.getLogs(
      manufacturer: _selectedManufacturer == '전체' ? null : _selectedManufacturer,
      borrowerName: _borrowerController.text.isEmpty ? null : _borrowerController.text,
      borrowerTeam: _teamController.text.isEmpty ? null : _teamController.text,
      startDate: _startDate,
      endDate: adjustedEndDate,
    );

    setState(() {
      _logs = logs;
      _isLoading = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedManufacturer = null;
      _borrowerController.clear();
      _teamController.clear();
      _startDate = null;
      _endDate = null;
    });
    _loadLogs();
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      locale: const Locale('ko', 'KR'),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('반출입 이력')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(8.0),
            child: ExpansionTile(
              title: const Text('검색 필터', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: _isFilterExpanded,
              onExpansionChanged: (expanded) => setState(() => _isFilterExpanded = expanded),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              decoration: const InputDecoration(labelText: '제조사'),
                              value: _selectedManufacturer ?? '전체',
                              items: _manufacturers.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                              onChanged: (val) => setState(() => _selectedManufacturer = val),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextField(
                              controller: _teamController,
                              decoration: const InputDecoration(labelText: '소속 팀'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _borrowerController,
                              decoration: const InputDecoration(labelText: '반출자 이름'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InkWell(
                              onTap: _selectDateRange,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: '기간 선택',
                                  suffixIcon: Icon(Icons.calendar_today),
                                ),
                                child: Text(
                                  _startDate != null && _endDate != null
                                      ? '${DateFormat('MM/dd').format(_startDate!)} ~ ${DateFormat('MM/dd').format(_endDate!)}'
                                      : '전체 기간',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: _resetFilters, child: const Text('초기화')),
                          const SizedBox(width: 8),
                          ElevatedButton(onPressed: _loadLogs, child: const Text('검색 적용')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                ? const Center(child: Text('조건에 맞는 이력이 없습니다.'))
                : ListView.builder(
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      final log = _logs[index];
                      final isCheckout = log.action == 'CHECKOUT';
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCheckout
                              ? Colors.orange.withOpacity(0.2)
                              : Colors.green.withOpacity(0.2),
                          child: Icon(
                            isCheckout ? Icons.autorenew : Icons.assignment_turned_in,
                            color: isCheckout ? Colors.orange : Colors.green,
                          ),
                        ),
                        title: Text(
                          '${log.deviceName ?? 'Unknown'} (${log.assetCode ?? '-'})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.person, size: 14, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text('${log.borrowerName} (${log.borrowerTeam})'),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text(DateFormat('yyyy-MM-dd HH:mm').format(log.createdAt)),
                              ],
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isCheckout ? Colors.orange : Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isCheckout ? '반출' : '반납',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12),
                          ),
                        ),
                        isThreeLine: true,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
```

---

### 6.12 파일: `lib/widgets/device_action_dialogs.dart`

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/device_service.dart';
import '../services/usage_service.dart';

class DeviceActionDialogs {
  static final DeviceService _deviceService = DeviceService();
  static final UsageService _usageService = UsageService();

  static Future<void> showProcessDialog(
    BuildContext context,
    Device device,
    VoidCallback onComplete,
  ) async {
    if (device.status == 'AVAILABLE') {
      await showCheckoutDialog(context, device, onComplete);
    } else if (device.status == 'CHECKED_OUT' || device.status == 'OVERDUE') {
      await showReturnDialog(context, device, onComplete);
    }
  }

  static Future<void> showCheckoutDialog(
    BuildContext context,
    Device device,
    VoidCallback onComplete,
  ) async {
    final nameController = TextEditingController();
    final teamController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('${device.modelName} 반출'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: '반출자 이름', hintText: '이름을 입력하세요'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: teamController,
                decoration: const InputDecoration(labelText: '소속 팀', hintText: '팀명을 입력하세요'),
              ),
              const SizedBox(height: 20),
              const Text('반납 예정일', style: TextStyle(fontSize: 12, color: Colors.white70)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => selectedDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 16, color: Colors.blue),
                      const SizedBox(width: 12),
                      Text(DateFormat('yyyy년 MM월 dd일').format(selectedDate), style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty || teamController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('이름과 팀명을 모두 입력해주세요.')),
                  );
                  return;
                }
                Navigator.pop(context);

                await _usageService.addLog(
                  deviceId: device.id,
                  borrowerName: nameController.text,
                  borrowerTeam: teamController.text,
                  action: 'CHECKOUT',
                  expectedReturnAt: selectedDate,
                );
                await _deviceService.updateDeviceStatus(device.id, 'CHECKED_OUT');

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('반출 처리가 완료되었습니다.')),
                  );
                  onComplete();
                }
              },
              child: const Text('반출 확정'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showReturnDialog(
    BuildContext context,
    Device device,
    VoidCallback onComplete,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('${device.modelName} 반납'),
        content: Text('현재 상태: ${device.status == 'OVERDUE' ? '연체' : '반출'}\n반납 처리하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              final logs = await _usageService.getLogs(deviceId: device.id);
              String borrowerName = 'Unknown';
              String borrowerTeam = 'Unknown';

              if (logs.isNotEmpty && logs.first.action == 'CHECKOUT') {
                borrowerName = logs.first.borrowerName;
                borrowerTeam = logs.first.borrowerTeam;
              }

              await _usageService.addLog(
                deviceId: device.id,
                borrowerName: borrowerName,
                borrowerTeam: borrowerTeam,
                action: 'RETURN',
              );
              await _deviceService.updateDeviceStatus(device.id, 'AVAILABLE');

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('반납 처리가 완료되었습니다.')),
                );
                onComplete();
              }
            },
            child: const Text('반납 확정'),
          ),
        ],
      ),
    );
  }
}
```

---

## 7단계: 앱 아이콘 생성 (수동 작업)

> `flutter_launcher_icons` 패키지를 사용하지만, 이미지 파일 준비는 수동으로 해야 합니다.

### 7.1 아이콘 이미지 준비

`assets/images/app_icon.png` 파일을 준비합니다:
- 크기: **1024 × 1024 px**
- 형식: PNG, 투명 배경 가능
- 내용: 스마트폰 또는 앱을 대표하는 아이콘

### 7.2 `flutter_launcher_icons.yaml` 파일 생성

프로젝트 루트에 아래 내용으로 생성합니다:

```yaml
dev_dependencies:
  flutter_launcher_icons: "^0.14.4"

flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/images/app_icon.png"
  min_sdk_android: 21
  web:
    generate: true
    image_path: "assets/images/app_icon.png"
    background_color: "#1E1E22"
    theme_color: "#3270A1"
  windows:
    generate: true
    image_path: "assets/images/app_icon.png"
    icon_size: 48
  macos:
    generate: true
    image_path: "assets/images/app_icon.png"
```

### 7.3 아이콘 생성 명령어 (Claude Code 수행)

```bash
flutter pub run flutter_launcher_icons
```

---

## 8단계: 빌드 및 실행 (수동 작업 포함)

### 8.1 개발 모드 실행 (시뮬레이터/에뮬레이터)

```bash
# 연결된 기기 목록 확인
flutter devices

# 특정 기기로 실행
flutter run -d <device_id>

# 또는 기기 선택 메뉴 표시
flutter run
```

### 8.2 iOS 빌드 (수동 작업 포함)

**사전 조건:** macOS + Xcode 설치 필수

```bash
# iOS 시뮬레이터 실행
flutter run -d ios

# IPA 파일 빌드 (배포용)
flutter build ios --release
```

> **주의 (수동 작업):** iOS 실제 기기 배포를 위해 Xcode에서 다음 작업이 필요합니다:
> 1. `ios/Runner.xcworkspace`를 Xcode로 열기
> 2. Runner 타겟 선택 → Signing & Capabilities
> 3. Team 설정 (Apple Developer 계정 필요)
> 4. Bundle Identifier 설정 (고유 값, 예: `com.yourcompany.testphonemanager`)
> 5. "Automatically manage signing" 체크

### 8.3 Android 빌드

```bash
# APK 빌드 (테스트 배포용)
flutter build apk --release

# App Bundle 빌드 (Play Store 배포용)
flutter build appbundle --release
```

> **빌드 파일 위치:**
> - APK: `build/app/outputs/flutter-apk/app-release.apk`
> - AAB: `build/app/outputs/bundle/release/app-release.aab`

> **주의 (수동 작업):** Play Store 배포를 위해서는:
> 1. 키스토어(keystore) 파일 생성이 필요합니다
> 2. `android/app/build.gradle`에 서명 설정 추가
> 3. Google Play Console에 앱 등록

---

## 9단계: 문제 해결 가이드

### 카메라 권한이 동작하지 않을 때

**iOS:**
- `Info.plist`에 `NSCameraUsageDescription` 키가 있는지 확인
- 시뮬레이터에서는 카메라 QR 스캔이 동작하지 않음 → 실제 기기에서 테스트

**Android:**
- `AndroidManifest.xml`에 `CAMERA` 권한이 있는지 확인
- 설정 → 앱 → 권한에서 카메라 권한 직접 허용

### `flutter pub get` 실패 시

```bash
flutter clean
flutter pub cache repair
flutter pub get
```

### iOS CocoaPods 오류 시

```bash
cd ios
pod install
cd ..
flutter run
```

### Android 빌드 오류 시

```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter build apk
```

---

## 10단계: Claude Code에 이 문서를 넘길 때 지시사항

Claude Code에게 이 파일을 전달할 때 아래 프롬프트를 사용하세요:

```
이 plan.md 문서를 참고하여 테스트폰 관리 Flutter 앱을 처음부터 만들어주세요.

수행 순서:
1. 새 Flutter 프로젝트 생성
2. pubspec.yaml 교체
3. 각 섹션의 소스 코드를 순서대로 파일로 저장
4. 플랫폼 설정 파일 수정 (Info.plist, AndroidManifest.xml)
5. flutter_launcher_icons.yaml 생성

단, "수동 작업" 표시가 있는 항목(이미지 파일 준비, iOS 서명, keystore 생성 등)은
나에게 직접 알려주고 내가 준비한 뒤 다음 단계를 진행해주세요.
```

---

## 부록: 색상 팔레트 및 디자인 규칙

| 용도 | 색상 코드 |
|------|-----------|
| 배경 (기본) | `#1E1E22` |
| 배경 (그라디언트 시작) | `#2C2C32` |
| 카드 배경 | `#333338` (투명도 50%) |
| 포인트 컬러 (파랑) | `#3270A1` |
| 포인트 컬러 (진파랑) | `#1E4B7A` |
| AVAILABLE 상태 | `Colors.green` |
| CHECKED_OUT 상태 | `#FF9800` (주황) |
| OVERDUE 상태 | `Colors.red` |
| 삼성 브랜드 | `#0C4DA2` |
| 텍스트 (기본) | `Colors.white` |
| 텍스트 (보조) | `Colors.white70` |
| 텍스트 (힌트) | `Colors.white54` |

## 부록: 데이터베이스 상태 전이도

```
[기기 등록] → AVAILABLE (초록)
     ↓
[반출 처리] → CHECKED_OUT (주황)
     ↓                ↓
[반납 처리]    [반납일 초과 자동]
     ↓                ↓
 AVAILABLE      OVERDUE (빨강)
                      ↓
               [반납 처리]
                      ↓
                 AVAILABLE
```

## 부록: 파일 의존성 그래프

```
main.dart
  └── pages/splash_page.dart
        └── pages/device_list_page.dart
              ├── services/device_service.dart
              │     └── db/database_helper.dart
              │           └── db/schema.dart
              ├── pages/device_create_page.dart
              │     ├── services/device_service.dart
              │     └── pages/device_qr_page.dart
              ├── pages/scan_page.dart
              │     ├── services/device_service.dart
              │     └── widgets/device_action_dialogs.dart
              ├── pages/usage_history_page.dart
              │     └── services/usage_service.dart
              │           └── db/database_helper.dart
              └── widgets/device_action_dialogs.dart
                    ├── services/device_service.dart
                    └── services/usage_service.dart
```
