# 📁 Project 01: 관리자 전용 스마트폰 자산 관리 앱 (Full Package)

이 문서는 `app_01` 프로젝트의 시작부터 현재까지의 모든 개발 프롬프트, 계획, 그리고 진행 사항을 집대성한 파일입니다. 이 내용을 AI에게 제공하면 동일한 프로젝트를 처음부터 다시 재현하거나, 현재 상태를 정확히 파악할 수 있습니다.

---

## 📑 목차

1.  **[초기 기획 & 마스터 프롬프트]**: 프로젝트의 핵심 컨셉과 요구사항
2.  **[Phase 1] MVP 구현 계획**: 초기 기능 구현 상세
3.  **[Phase 2] UI 리디자인 & 리팩토링**: 디자인 개선 및 구조 변경
4.  **[Phase 3] 기능 개선 (현재 단계)**: 사용자 피드백 반영 및 기능 고도화
5.  **[부록] 각 단계별 완료 보고서 (Walkthroughs)**

---

## 1️⃣ 초기 기획 & 마스터 프롬프트 (Original Project Spec)

> **활용법**: 프로젝트를 처음 시작할 때 이 내용을 입력하여 기본 뼈대를 잡습니다.

### 🧠 AI 코딩용 풀 패키지
#### 관리자 전용 테스트용 스마트폰 관리 앱 (Flutter · 로컬DB · 최종본)

---

### 0️⃣ 시스템 컨셉 선언 (필독)

본 시스템은 **관리자 전용 관리 앱만 제공**한다.

-   반출 대상 스마트폰에는 **어떠한 애플리케이션도 설치하지 않는다.**
-   QR 코드는 **관리자 앱에서 생성**되며, 출력(인쇄) 후 실제 반출 스마트폰에 부착하는 **물리적 자산 태그**로 사용된다.
-   모든 반출/반납/조회 행위는 **관리자 앱에서만 수행**된다.
-   별도의 외부 서버나 클라우드를 사용하지 않으며, **관리자용 앱이 설치된 스마트폰의 내장 로컬 DB(SQLite)** 를 사용한다.

👉 즉, 이 시스템은 **“관리자 스마트폰 하나로 운영되는 오프라인 중심 자산 관리 앱”** 이다.

---

### 1️⃣ 개발 플랫폼

-   Framework: **Flutter**
-   Target: iOS, Android
-   단일 코드베이스, 플랫폼별 빌드

---

### 2️⃣ 시스템 구조 (서버 없음)

```
Admin Smartphone (iOS / Android)
 ├─ Flutter 관리자용 앱
 ├─ 내장 로컬 DB (SQLite)
 ├─ QR 생성 (인쇄용)
 └─ QR 스캔 (카메라)

※ 외부 서버 / API / 클라우드 사용 ❌
```

---

### 3️⃣ 프로젝트 구조 (권장)

```
lib/
 ├── db/
 │   └── schema.dart
 ├── services/
 │   ├── device_service.dart
 │   └── usage_service.dart
 ├── pages/
 │   ├── device_list_page.dart
 │   ├── device_create_page.dart
 │   ├── device_qr_page.dart
 │   ├── scan_page.dart
 │   └── usage_history_page.dart
 └── main.dart
```

---

### 4️⃣ 로컬 DB 설계 (SQLite)

#### 📌 Device

| 컬럼명 | 설명 |
| :--- | :--- |
| id | UUID |
| assetCode | 자산 코드 (QR 기준, 유니크) |
| manufacturer | 제조사 |
| modelName | 기종명 |
| phoneNumber | 휴대폰 번호 (optional) |
| status | AVAILABLE / CHECKED_OUT / OVERDUE |
| memo | 메모 |
| createdAt | 생성일 |
| updatedAt | 수정일 |

#### 📌 UsageLog

| 컬럼명 | 설명 |
| :--- | :--- |
| id | UUID |
| deviceId | Device.id |
| borrowerName | 반출자 |
| borrowerTeam | 소속 |
| action | CHECKOUT / RETURN |
| expectedReturnAt | 반납 예정일 |
| createdAt | 처리 시각 |

---

### 5️⃣ 상태 처리 로직

```
- 기기 등록 시: AVAILABLE
- 반출 시: CHECKED_OUT
- 오늘 날짜 > expectedReturnAt → OVERDUE
- 반납 시: AVAILABLE
```

---

### 6️⃣ 화면 요구사항 (관리자 전용)

#### 6.1 기기 목록
-   테이블 형태
-   제조사 / 기종 / 번호 / 상태 / 반납 예정일
-   상태 필터: 전체 / AVAILABLE / CHECKED_OUT / OVERDUE

#### 6.2 기기 등록
-   제조사, 기종명, 휴대폰 번호 (optional), 메모
-   등록 완료 후 QR 생성 화면으로 이동

#### 6.3 QR 생성 화면 (인쇄용)
-   실제 출력 크기: **4mm × 4mm**
-   흰 배경, 다크모드 없음
-   내용: Samsung / Galaxy S7, 010-1234-5678, AST-XXXX

#### 6.4 QR 스캔 (관리자용)
-   관리자 스마트폰 카메라 사용
-   QR 스캔 → 기기 식별 → 반출 / 반납 버튼 제공

#### 6.5 반출입 이력 조회
-   관리자 로컬 DB 기준
-   필터: 기간, 반출자 이름, 소속 팀, 상태

---

### 7️⃣ 반출 / 반납 흐름

#### 반출
1.  QR 스캔
2.  반출자 정보 입력
3.  반출 처리
4.  UsageLog 저장

#### 반납
1.  QR 스캔
2.  반납 처리
3.  상태 AVAILABLE 변경

---

### 8️⃣ AntiGravity / AI 코딩 실행 프롬프트 (Initial Trigger)

```
이 문서를 기준으로 Flutter 기반 관리자 전용 모바일 앱을 구현해줘.

조건:
- iOS / Android 지원
- 외부 서버 없음
- SQLite 기반 로컬 DB 사용
- 모든 데이터는 관리자 스마트폰에만 저장

기능:
- 스마트폰 자산 등록
- assetCode 기반 QR 생성 (4mm x 4mm, 인쇄용)
- QR 재발급 기능
- QR 스캔을 통한 반출 / 반납 처리
- 반출입 이력 조회 (기간, 반출자, 팀 필터)
- 상태 자동 관리 (AVAILABLE, CHECKED_OUT, OVERDUE)
```

---

## 2️⃣ [Phase 1] MVP 구현 계획 (Implementation Details)

> **활용법**: 초기 MVP 단계에서 구체적으로 어떤 라이브러리와 로직을 사용했는지 확인합니다.

### Dependencies
-   `sqflite`, `path`, `path_provider`: 로컬 DB 및 파일 관리
-   `qr_flutter`: QR 코드 생성
-   `mobile_scanner`: QR 코드 스캔
-   `permission_handler`, `intl`, `uuid`: 유틸리티

### Database Layer
-   `schema.dart`: 테이블 상수 정의
-   `database_helper.dart`: Singleton 패턴의 SQLite 헬퍼

### Services
-   `device_service.dart`: 기기 CRUD 및 상태 변경
-   `usage_service.dart`: 이력 저장 및 조회

### UI Flow
-   **DeviceList**: 메인 홈, 상태별 필터링
-   **DeviceCreate**: 기기 정보 입력 -> DB 저장 -> QR 페이지 이동
-   **ScanPage**: 카메라 스캔 -> 기기 상태 확인 -> 반출/반납 다이얼로그
-   **History**: 전체 이력 조회

---

## 3️⃣ [Phase 2] UI 리디자인 & 리팩토링 (Follow-up Prompt)

> **활용법**: MVP 이후 UI를 현대적으로 개선하고 코드를 리팩토링한 단계입니다.

### 🎨 Design Updates
-   **App Title**: "테스트용 스마트폰 관리앱"으로 변경
-   **Theme**: Dark Theme 적용, Blue Gradient 포인트 컬러
-   **Filter UI**: 상단 카드 형태 (Status Count 포함)
-   **Empty State**: 다크 테마에 맞는 아이콘 및 텍스트

### 🛠 Refactoring
-   **DeviceActionDialogs**: 반출/반납 로직을 공통 위젯으로 분리하여 재사용성 증대
-   **Routing**: DeviceList에서 아이템 클릭 시 QR 스캔 없이 바로 반출/반납 테스트 가능하도록 수정

### 📱 Platform Specifics
-   **iOS**: `Info.plist`에 카메라 권한 메시지 추가
-   **Android**: `AndroidManifest.xml`에 카메라 권한 및 투명 상태바 적용

---

## 4️⃣ [Phase 3] 기능 개선 및 고도화 (Latest Prompt)

> **활용법**: 사용자 피드백을 반영하여 디테일을 잡는 현재 단계입니다.

### ✅ Mandatory Manufacturer Selection
-   기기 등록 시 제조사 선택 강제 (유효성 검사 추가)
-   미선택 시 저장 불가 및 스낵바 경고

### 🏷 UI Status Labels (Korean)
-   상태 표시 한글화: `AVAILABLE` -> '반출가능', `CHECKED_OUT` -> '반출', `OVERDUE` -> '연체'
-   '반출' 상태 색상 강조 (Vibrant Orange 등)

### ℹ️ Device Detail View
-   목록에 정보(i) 아이콘 추가
-   클릭 시 상세 정보 다이얼로그 표시 (제조사, 모델, 상세 스펙 등)

### 📅 Return Date Picker
-   반출 시 '반납 예정일' 선택 기능 추가 (`showDatePicker`)
-   과거 날짜 선택 방지

### ⚠️ Overdue Logic
-   앱 실행 또는 목록 조회 시 자동 검사
-   `CHECKED_OUT` 상태이면서 `expectedReturnAt`이 지난 경우 `OVERDUE`로 자동 업데이트

---

## 5️⃣ 부록: 단계별 완료 보고서 (Walkthroughs)

### Phase 1 Walkthrough
-   기본적인 CRUD 생성 완료
-   DB 스키마 및 서비스 레이어 구축
-   QR 생성 및 스캔 기본 동작 확인

### Phase 2 Walkthrough
-   **UI 대폭 개선**: 다크 모드, 그라데이션 버튼, 카드형 필터
-   **안정성 확보**: 카메라 권한 이슈 해결, iOS/Android 빌드 설정 완료
-   **사용성 개선**: 리스트에서 바로 반출/반납 테스트 가능

### Phase 3 Walkthrough (iOS Build Info)
-   **Build**: Xcode를 통한 실기기 빌드 가이드 제공
-   **Troubleshooting**: "Development Team" 서명 필요성, "신뢰하지 않는 개발자" 해결법 안내
-   **Debug vs Release**: 케이블 연결 필요 여부에 따른 모드 설명

---

## 🚀 How to Recreate (재현 방법)

이 프로젝트를 처음부터 다시 만들고 싶다면:

1.  **초기 세팅**: Flutter 프로젝트 생성 (`flutter create app_01`)
2.  **프롬프트 입력 1**: **"1️⃣ 초기 기획 & 마스터 프롬프트"** 내용을 AI에게 입력하여 기본 구조 생성
3.  **프롬프트 입력 2**: **"2️⃣ Phase 1"** 내용을 참고하여 의존성 추가 및 기본 로직 구현 요청
4.  **프롬프트 입력 3**: **"3️⃣ Phase 2"** 내용을 입력하여 디자인 업그레이드 및 리팩토링 요청
5.  **프롬프트 입력 4**: **"4️⃣ Phase 3"** 내용을 입력하여 디테일한 기능 추가 요청 (현재 상태)

이 순서대로 진행하면 현재의 `app_01`과 동일한 결과물을 얻을 수 있습니다.
