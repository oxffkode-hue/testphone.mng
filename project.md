# 🧠 AI 코딩용 풀 패키지
## 관리자 전용 테스트용 스마트폰 관리 앱 (Flutter · 로컬DB · 최종본)

---

## 0️⃣ 시스템 컨셉 선언 (필독)

본 시스템은 **관리자 전용 관리 앱만 제공**한다.

- 반출 대상 스마트폰에는 **어떠한 애플리케이션도 설치하지 않는다.**
- QR 코드는 **관리자 앱에서 생성**되며, 출력(인쇄) 후
  실제 반출 스마트폰에 부착하는 **물리적 자산 태그**로 사용된다.
- 모든 반출/반납/조회 행위는 **관리자 앱에서만 수행**된다.
- 별도의 외부 서버나 클라우드를 사용하지 않으며,
  **관리자용 앱이 설치된 스마트폰의 내장 로컬 DB(SQLite)** 를 사용한다.

👉 즉, 이 시스템은
**“관리자 스마트폰 하나로 운영되는 오프라인 중심 자산 관리 앱”** 이다.

---

## 1️⃣ 개발 플랫폼

- Framework: **Flutter**
- Target:
  - iOS
  - Android
- 단일 코드베이스, 플랫폼별 빌드

---

## 2️⃣ 시스템 구조 (서버 없음)

```
Admin Smartphone (iOS / Android)
 ├─ Flutter 관리자용 앱
 ├─ 내장 로컬 DB (SQLite)
 ├─ QR 생성 (인쇄용)
 └─ QR 스캔 (카메라)

※ 외부 서버 / API / 클라우드 사용 ❌
```

---

## 3️⃣ 프로젝트 구조 (권장)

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

## 4️⃣ 로컬 DB 설계 (SQLite)

### 📌 Device

| 컬럼명 | 설명 |
|---|---|
| id | UUID |
| assetCode | 자산 코드 (QR 기준, 유니크) |
| manufacturer | 제조사 |
| modelName | 기종명 |
| phoneNumber | 휴대폰 번호 (optional) |
| status | AVAILABLE / CHECKED_OUT / OVERDUE |
| memo | 메모 |
| createdAt | 생성일 |
| updatedAt | 수정일 |

---

### 📌 UsageLog

| 컬럼명 | 설명 |
|---|---|
| id | UUID |
| deviceId | Device.id |
| borrowerName | 반출자 |
| borrowerTeam | 소속 |
| action | CHECKOUT / RETURN |
| expectedReturnAt | 반납 예정일 |
| createdAt | 처리 시각 |

---

## 5️⃣ 상태 처리 로직

```
- 기기 등록 시: AVAILABLE
- 반출 시: CHECKED_OUT
- 오늘 날짜 > expectedReturnAt → OVERDUE
- 반납 시: AVAILABLE
```

---

## 6️⃣ 화면 요구사항 (관리자 전용)

### 6.1 기기 목록
- 테이블 형태
- 제조사 / 기종 / 번호 / 상태 / 반납 예정일
- 상태 필터: 전체 / AVAILABLE / CHECKED_OUT / OVERDUE

---

### 6.2 기기 등록
- 제조사
- 기종명
- 휴대폰 번호 (optional)
- 메모

→ 등록 완료 후 QR 생성 화면으로 이동

---

### 6.3 QR 생성 화면 (인쇄용)

```
[ 4mm x 4mm QR ]

Samsung / Galaxy S7
010-1234-5678
AST-XXXX
```

- 실제 출력 크기: **4mm × 4mm**
- 흰 배경
- 다크모드 없음
- 캡처 후 인쇄 전제
- QR 훼손 시 **재발급 가능**

---

### 6.4 QR 스캔 (관리자용)
- 관리자 스마트폰 카메라 사용
- QR 스캔 → 기기 식별
- 반출 / 반납 버튼 제공

---

### 6.5 반출입 이력 조회

- 관리자 로컬 DB 기준
- 필터:
  - 기간 (From ~ To)
  - 반출자 이름
  - 소속 팀
  - 상태

- 리스트 항목:
  - 기기명
  - 자산코드
  - 반출자
  - 반출일
  - 반납일
  - 상태

---

## 7️⃣ 반출 / 반납 흐름

### 반출
1. QR 스캔
2. 반출자 정보 입력
3. 반출 처리
4. UsageLog 저장

### 반납
1. QR 스캔
2. 반납 처리
3. 상태 AVAILABLE 변경

---

## 8️⃣ AntiGravity / AI 코딩 실행 프롬프트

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

이 앱은 관리자만 사용하며,
반출 대상 스마트폰에는 앱을 설치하지 않는다.
```

---

## 9️⃣ Definition of Done

- 관리자 앱 하나로 전체 운영 가능
- QR 스티커만으로 기기 식별
- 서버 / 로그인 / 계정 개념 없음
- OVERDUE 기기 즉시 확인 가능

---

## 🎯 PM 최종 코멘트

이 문서는 **AntiGravity / Cursor / ChatGPT**에
그대로 입력해도 구조가 틀어지지 않는
**실행 중심 Flutter MVP 스펙**이다.
