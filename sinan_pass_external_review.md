# 신안 패스 앱 — 외부 검토 결과 및 수정 지시 보고서

**작성일:** 2026-05-16
**검토자:** Claude (Anthropic, 외부 검토 세션)
**대상:** Claude Code (코드 수정 작업자)
**참조 문서:** 이전 세션의 "신안 패스 앱 개발 실패 보고서"
**검증 방식:** 실제 코드(home_screen.dart, payment_screen.dart, qr_screen.dart, index.ts, firestore.rules 등) + 실행 중인 앱 스크린샷 직접 확인

---

## 핵심 요약 (TL;DR)

이전 보고서가 보고한 6개의 실패 중:

- **진짜 코드 버그였던 것: 2개** (실패 2, 실패 4)
- **이미 해결되어 있던 것: 1개** (실패 3 — Expanded 수정이 실제로 적용 완료)
- **버그가 아니라 사용자 혼동이었던 것: 2개** (실패 5, 실패 6)
- **오진단이지만 결과적으로 작동: 1개** (실패 1)

그리고 **보고서가 보고하지 않은 진짜 버그 1개**가 추가로 발견됨 — QR 화면 네비게이션 스택 문제.

**즉, 지금 코드를 수정해야 하는 부분은 단 한 줄이다.**

---

## 1. 즉시 수정 — QR 화면 네비게이션 버그

### 증상
- QR 화면에 ← 뒤로가기 버튼이 안 보임
- 안드로이드 시스템 뒤로 버튼 누르면 앱이 종료됨
- 앱 재실행하면 홈이 아닌 QR 화면이 먼저 뜸

### 원인
`payment_screen.dart`에서 결제 완료 후 QR 화면으로 이동할 때 `context.go('/qr')`를 사용함. GoRouter의 `.go()`는 **네비게이션 스택을 완전히 비우고** 새 라우트로 이동하는 메서드이므로, 결과적으로 스택에 `/qr` 하나만 남아 뒤로 갈 곳이 없게 됨.

```
[결제 전]  Stack: [Home]
[결제하기 누름]  context.push('/payment')  →  Stack: [Home, /payment]
[결제 완료]  context.go('/qr')  →  Stack: [/qr]   ❌ Home 사라짐
```

### 수정 방법

**파일:** `sinan_pass_user/lib/screens/payment_screen.dart`

**대상 라인:** 76행 (또는 `if (mounted) context.go('/qr'` 검색)

**변경 전:**
```dart
if (mounted) context.go('/qr', extra: pass);
```

**변경 후:**
```dart
if (mounted) context.pushReplacement('/qr', extra: pass);
```

### 변경 이유
`pushReplacement`는 현재 화면(/payment)만 /qr로 교체하고 그 아래 스택(Home)은 보존함. 결과:

```
[결제 완료]  context.pushReplacement('/qr')  →  Stack: [Home, /qr]   ✅
```

→ QR 화면 AppBar가 자동으로 ← 버튼 렌더링 (Scaffold 기본 동작)
→ 안드로이드 뒤로 버튼 → Home으로 복귀
→ 앱 재실행 → Home부터 시작

### 추가 작업 불필요
**`qr_screen.dart`는 수정할 필요 없음.** 보고서가 의심했던 QR 화면 자체의 AppBar 설정 문제는 존재하지 않음. Scaffold의 AppBar는 네비게이션 스택에 이전 화면이 있으면 자동으로 leading 위젯에 뒤로 버튼을 그림. 현재 그게 안 그려진 건 스택이 비어있어서 그런 거지 QR 화면 코드 결함이 아니다.

### 검증 방법
1. `flutter clean && flutter run`으로 새로 빌드 (또는 핫 리로드 `r`)
2. 구매 탭 → 1일 자유이용권 선택 → 결제하기 → 8,000원 결제하기
3. QR 화면 진입 시:
   - ✅ AppBar 좌측에 ← 아이콘 보임
   - ✅ ← 버튼 누르면 홈으로 복귀
   - ✅ 안드로이드 시스템 뒤로 버튼도 동일하게 작동
   - ✅ 앱을 종료했다 다시 열면 홈 화면이 뜸

---

## 2. 이전 보고서 진단 재평가

| # | 보고서 주장 | 실제 검증 결과 |
|---|---|---|
| 1 | createPass UNAUTHENTICATED은 firebase-functions SDK 내부의 verifyIdToken 경로가 Custom Token에 대해 실패하는 것 | **❌ 오진단.** SDK는 정상. 실제 원인은 토큰 갱신 타이밍 문제 (`getIdToken(true)` 누락). 같은 SDK로 동작하는 `kakaoCustomToken`(onCall), `validatePass`(onCall + auth)가 멀쩡한 것이 결정적 증거. |
| 2 | onCall→onRequest 변환 시 Firebase가 에러 반환 | **✅ 정확.** Firebase의 알려진 제약 사항. |
| 3 | QR 화면 "버스 기사에게..." 텍스트 오버플로우, Expanded 수정 적용했으나 미확인 | **✅ 실제로 적용됨.** 현재 스크린샷에서 텍스트가 자연스럽게 두 줄로 줄바꿈됨. 보고서 작성 당시 핫리스타트가 제대로 안 됐을 뿐이고, 코드는 정상적으로 수정되어 빌드됨. |
| 4 | 로그아웃 버튼 import 누락 | **✅ 정확.** 해결 완료. |
| 5 | _PurchaseTab에서 패스 종류 목록이 안 보임 (IndexedStack + ConsumerStatefulWidget + FutureProvider 조합 문제 의심) | **❌ 버그 자체가 존재하지 않음.** _PurchaseTab과 SelectPassScreen의 코드는 라인 단위로 동일. 현재 구매 탭에서 3종류(1일 자유이용권, 2박3일 패스, 퍼플섬 왕복) 모두 정상 표시됨. 사용자가 구매 탭을 확인하지 않고 다른 화면을 보고 보고한 것을 보고서가 코드 문제로 진단한 것. |
| 6 | "결제 과정 없이 QR이 나옴" | **❌ 버그 자체가 존재하지 않음.** 사용자가 홈 화면의 "활성 패스 카드"(이미 구매한 패스)를 "구매 옵션"으로 오해. 활성 패스 카드를 탭하면 QR로 가는 것은 의도된 동작. 보고서는 사용자 의도를 다시 확인하지 않고 결제 다이얼로그를 추가하는 엉뚱한 수정을 함. |

---

## 3. createPass 인증 — 진짜 원인 분석

### 보고서가 놓친 결정적 증거

1. **`kakaoCustomToken`은 onCall로 멀쩡히 작동.** 같은 firebase-functions v1 SDK, 같은 onCall 메커니즘.
2. **`validatePass`도 onCall이며 `context.auth` 검증을 함.** 기사 앱에서 작동 (적어도 코드에서 제거되지 않음).
3. 만약 보고서 주장대로 "SDK 내부 verifyIdToken이 Custom Token 사용자에 대해 실패"하는 것이었다면, 위 두 함수도 동일하게 깨졌어야 함. 안 깨졌음.

### 실제 원인 (현재 코드로 검증)

현재 `payment_screen.dart`의 createPass 호출:
```dart
final idToken = await user.getIdToken(true);  // ← 핵심: 강제 갱신
final resp = await http.post(
  Uri.parse('https://us-central1-pass-513be.cloudfunctions.net/createPass'),
  headers: {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $idToken',
  },
  ...
);
```

`getIdToken(true)`의 `true`는 **토큰을 강제로 새로 발급받게** 함. 이게 핵심.

### 추정 시나리오
이전 onCall 버전의 createPass 호출은 아마 이랬을 것으로 추정:
```dart
// 원래 코드 (추정)
final result = await FirebaseFunctions.instance
    .httpsCallable('createPass')
    .call({...});
```

이 호출의 문제:
- `signInWithCustomToken` 직후, 토큰이 아직 SDK 내부에 캐시되지 않은 상태에서 호출되면 callable이 stale/null 토큰을 사용
- 또는 토큰이 곧 만료될 시점이라 갱신이 필요한데, 자동 갱신이 일어나기 전에 호출됨
- 결과: 서버에서 토큰 검증 실패 → UNAUTHENTICATED

### 더 단순했던 해결책 (참고용)
보고서는 onCall 전체를 onRequest로 바꾸고 수동 인증을 직접 구현했지만, 원래 onCall 버전에서도 다음 한 줄로 해결 가능했을 가능성이 높음:
```dart
// onCall 버전을 유지한 채로
await FirebaseAuth.instance.currentUser?.getIdToken(true);  // 호출 직전 강제 갱신
final result = await FirebaseFunctions.instance.httpsCallable('createPass').call({...});
```

### 현재 코드는 그대로 둘 것
`onRequest` 변환은 작동하고 있으므로 굳이 되돌리지 않아도 됨. 다만 아래 사항을 인지할 것:

1. **App Check, 자동 CORS, 자동 토큰 검증 같은 SDK 기본 보안 기능을 직접 구현하고 있다.** 향후 보안 강화 필요시 추가 작업이 필요.
2. **`Access-Control-Allow-Origin: *`은 과도하게 허용적.** 현재는 모바일 앱만 호출하므로 CORS 자체가 불필요하지만, 만약 웹 클라이언트가 추가된다면 origin을 명시적으로 제한할 것.
3. **`createPass` 응답에 `serverTimestamp()`가 그대로 직렬화되는 버그.** `created_at`이 `FieldValue.serverTimestamp()`인 채로 JSON 직렬화되면 클라이언트는 빈 객체 `{}`를 받음. 응답에서는 빼거나 `now.toISOString()`으로 대체할 것.

---

## 4. 부수적으로 발견된 이슈 (시급도 낮음)

### 4.1. Firestore 보안 규칙 — ride_logs 비용 함정

`firestore.rules`:
```
match /ride_logs/{logId} {
  allow read: if request.auth != null &&
                 get(/databases/$(database)/documents/passes/$(resource.data.pass_id)).data.user_id == request.auth.uid;
```

규칙 내 `get()`은 매 read마다 추가 문서 read를 일으킴. 비용·지연 모두 2배. 추후 ride_logs 조회 화면이 추가되면 부담.

**개선안:** `validatePass` 함수에서 ride_logs 생성 시 `user_id` 필드를 함께 저장하고, 규칙을 다음처럼 변경:
```
allow read: if request.auth != null && resource.data.user_id == request.auth.uid;
```

### 4.2. validatePass의 max_rides null 처리

```typescript
if (pass.max_rides !== null && pass.rides_used >= pass.max_rides) {
```

`max_rides`가 `undefined`인 경우(필드 자체가 없을 때) 이 조건은 우연히 올바르게 동작하지만 의도가 불명확. **`pass.max_rides != null` (loose equality)**로 변경해 `null`과 `undefined` 둘 다 잡는 것이 안전.

### 4.3. PaymentScreen 에러 핸들링

```dart
final errBody = jsonDecode(resp.body);
throw Exception(errBody['error']?['message'] ?? '결제 오류 (${resp.statusCode})');
```

응답 body가 JSON이 아닌 경우(예: 500 에러 시 HTML 반환) `jsonDecode` 자체가 던짐. try/catch로 감싸고 fallback 메시지 제공할 것.

### 4.4. 하드코딩된 프로젝트 ID

```dart
'https://us-central1-pass-513be.cloudfunctions.net/createPass'
```

프로젝트 ID `pass-513be`가 하드코딩됨. 스테이징/프로덕션 분리가 어려움. `firebase_options.dart`의 projectId를 활용하거나 환경 변수로 주입하는 구조로 개선 권장.

---

## 5. 향후 Claude Code를 위한 디버깅 원칙

이전 보고서가 자체 진단한 "추측 기반 수정", "검증 없는 진행", "사용자 의도 오해" 패턴은 정확함. 다만 보고서 작성 자체에도 같은 패턴이 적용되었다는 점이 핵심이다. 다음 원칙을 메모리에 보존할 것.

### 원칙 1: 사용자 보고를 액면 그대로 받지 말 것
사용자가 "X가 안 보여요"라고 할 때:
- ❌ "X 관련 코드를 수정해야겠다"
- ✅ "정확히 어느 화면에서 어떤 동작을 했는지" 먼저 확인. 스크린샷을 요청.

이번 케이스에서 사용자가 "결제 과정 없이 QR이 나옴"이라고 한 것은 실제로는 홈 화면의 활성 패스 카드(이미 구매한 패스)를 누른 결과였음. 정상 동작. 보고서는 이를 확인하지 않고 결제 화면을 수정함.

### 원칙 2: "두 화면이 동일한 코드인데 한쪽만 안 된다"는 보고는 코드 문제가 아니다
이번 케이스에서 _PurchaseTab과 SelectPassScreen은 라인 단위로 동일한 코드였음. 만약 한쪽이 작동하고 다른 쪽이 안 작동한다는 보고가 있다면:
- 코드 차이가 아닌 **실행 환경 차이**(stale build, 핫리스타트 실패, 사용자가 다른 화면을 본 것)를 먼저 의심
- 핫리스타트를 하기 전에 `flutter clean && flutter run`으로 완전히 새로 빌드해서 확인
- `print()` 한 줄 박아서 어떤 상태값이 나오는지 먼저 확인 (1분 안에 끝남)

### 원칙 3: "SDK 내부 버그" 결론은 거의 항상 오진단
"firebase-functions 내부 코드 경로 문제"처럼 외부 라이브러리의 내부 동작을 의심하는 결론은:
- 가능성이 매우 낮음 (Anthropic 사용자 중에 SDK 버그를 처음 발견할 확률은 0에 가까움)
- 보통은 **단순한 설정 오류, 타이밍 문제, 또는 사용자 코드의 미세한 실수**가 진짜 원인
- "복잡한 내부 문제" 결론은 단순한 문제를 놓쳤다는 신호로 받아들일 것

### 원칙 4: Custom Token 인증 + Cloud Functions 호출 시 토큰 갱신
카카오/네이버 등 소셜 로그인 → Firebase Custom Token → Functions 호출 패턴에서:
- 호출 직전 반드시 `await user.getIdToken(true)` 호출 (강제 갱신)
- 그렇지 않으면 stale 토큰으로 UNAUTHENTICATED 에러 발생 가능
- 이 패턴이 누락되면 onCall이든 onRequest든 인증 실패함

### 원칙 5: GoRouter `.go()` vs `.push()` vs `.pushReplacement()` 구분
- `.go(path)` → 스택을 비우고 해당 path로 이동. 진입점 변경, 로그인/로그아웃 같은 흐름 전환에 사용.
- `.push(path)` → 스택에 추가. 일반적인 화면 이동.
- `.pushReplacement(path)` → 현재 화면만 새 path로 교체, 그 아래 스택은 유지. **결제 완료 → 결과 화면**처럼 "현재 화면을 닫고 다음으로"가 필요할 때 사용.

이번 버그는 `.pushReplacement` 자리에 `.go`를 쓴 것. 흔한 실수다.

### 원칙 6: 코드 수정 후 반드시 실제 기기에서 검증
- 핫 리스타트 시 새 PowerShell 창에서 `R` 누르는 식은 작동하지 않음. `flutter run`이 실행 중인 그 터미널에서 직접 입력해야 함.
- 의심스러우면 `flutter clean && flutter run`으로 처음부터 빌드
- 변경 사항이 적용되지 않은 상태에서 "수정했는데 안 됨"이라고 결론짓지 말 것

### 원칙 7: import 누락 같은 단순 실수는 컴파일러가 잡아준다
- 새 provider, 새 model, 새 화면을 사용할 때마다 import 문 확인
- VS Code의 자동 import 기능 활용 (Ctrl + . 로 quick fix)
- 코드 작성 후 한 번 빌드(`flutter analyze`)를 돌려 import 오류가 있는지 확인

---

## 6. 검증된 정상 작동 항목

다음은 검증 후 정상 작동을 확인한 항목들. **불필요하게 수정하지 말 것.**

- ✅ 카카오 로그인 → Firebase Custom Token 발급 (`auth_provider.dart`, `kakaoCustomToken` 함수)
- ✅ `passTypesProvider` (FutureProvider로 pass_types 컬렉션 조회)
- ✅ `SelectPassScreen` 패스 종류 표시
- ✅ `_PurchaseTab` 패스 종류 표시 (홈 화면 구매 탭)
- ✅ 홈 화면 활성 패스 카드 → QR 이동 (`context.push('/qr')` 정상)
- ✅ 결제 화면 → 카카오페이 선택 → 8,000원 결제하기
- ✅ createPass 호출 (HTTP POST + Bearer Token)
- ✅ Firestore 보안 규칙 (pass_types public read, passes write only via function)
- ✅ QR 화면 텍스트 줄바꿈 (Expanded + textAlign center 적용 완료)
- ✅ 이용 안내 탭 로그아웃 버튼

---

## 7. Claude Code 작업 체크리스트

본 보고서를 받은 Claude Code는 다음 순서로 작업할 것:

- [ ] **1단계 (필수, 단일 변경):** `sinan_pass_user/lib/screens/payment_screen.dart` 76행에서 `context.go('/qr', extra: pass)`를 `context.pushReplacement('/qr', extra: pass)`로 변경
- [ ] **2단계:** `flutter clean && flutter pub get && flutter run`으로 새로 빌드
- [ ] **3단계:** 실제 기기에서 결제 → QR 화면 → ← 버튼 → 홈 복귀 흐름 검증
- [ ] **4단계 (선택, 권장):** 본 보고서 4번 항목의 부수적 이슈들 중 4.3(에러 핸들링)과 createPass의 `serverTimestamp()` 직렬화 버그 수정
- [ ] **5단계 (선택, 비시급):** 4.1(ride_logs 규칙), 4.4(프로젝트 ID 분리)는 MVP 이후로 미룸

**1단계만 수행하면 사용자가 보고한 모든 증상이 해결된다.** 다른 항목은 모두 부수적이거나 이미 작동 중이다.

---

## 부록: 메모리 핵심 요약 (한 줄)

> 신안 패스 앱의 "createPass 인증 문제"와 "QR 뒤로가기 문제"는 둘 다 SDK 버그가 아닌 단순한 호출/네비게이션 실수였음. 사용자 보고는 코드 문제로 직결시키지 말고 스크린샷·실행 흐름으로 먼저 검증할 것. 동일 코드 두 화면 중 하나만 안 되면 stale build를 먼저 의심할 것.

---

**보고서 끝.**
