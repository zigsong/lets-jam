# lets_jam 프로젝트

## 개요

- **앱 이름**: lets_jam ("함께할 때 더 째미난 음악!")
- **플랫폼**: Flutter (iOS 중심)
- **Bundle ID**: com.chunkybuddy.letsjam
- **Git 브랜치**: main

## 기술 스택

- Flutter SDK >=3.4.1 <4.0.0
- 상태관리: GetX (get: ^4.7.2)
- 라우팅: go_router ^14.0.0 + app_links ^6.0.0 (딥링크)
- 백엔드: Supabase (supabase_flutter: ^2.0.0)
- 인증: 카카오 로그인 (kakao_flutter_sdk: ^1.9.3)
- 환경변수: flutter_dotenv (.env 파일)
- 폰트: Pretendard (assets/fonts/Pretendard-Regular.otf)

## 프로젝트 구조 (lib/)

```
lib/
  main.dart
  screens/
    splash_screen.dart
    welcome_screen.dart
    default_navigation.dart
    terms_agreement_screen.dart / terms_detail_screen.dart
    alarm_screen.dart
    band_screen.dart
    explore_screen/
    liked_screen/
    post_detail_screen/
    profile_screen/
    settings_screen/
    upload_screen/
  models/
    post_model.dart / reply_model.dart / profile_model.dart
    session_enum.dart / region_enum.dart / level_enum.dart / age_enum.dart
  controllers/
    explore_filter_controller.dart
    session_controller.dart
  widgets/  (공통 위젯들)
  utils/    (helper, date_parser, color_seed_enum 등)
  compositions/
    scroll_tracker.dart
```

## 에셋 경로

- assets/images/
- assets/images/session_selector/
- assets/icons/
- assets/icons/bottom_nav/
- 앱 아이콘: assets/icons/app_icon.png

## iOS 빌드 / Fastlane

- **Team ID**: J262X57F7K
- **Key ID**: BHM5SMRV9F
- **Issuer ID**: f9d63cd7-3347-44d5-9b75-7ac4ddabb1db
- **Key 파일**: ios/fastlane/AuthKey_BHM5SMRV9F.p8
- **Provisioning Profile**: "match AppStore com.chunkybuddy.letsjam"

### Fastlane 레인

- `fastlane beta` - TestFlight 빌드 & 업로드
- `fastlane release` - App Store Connect 업로드 (submit_for_review: false로 설정됨)
- 빌드 흐름: flutter build ios --release --no-codesign → increment_build_number → build_app → upload

## 작업 컨벤션

새 코드는 아래 기존 패턴을 따른다. (근거: `lib/` 실제 코드 분석)

### 언어

- 코드 주석, `debugPrint` 로그, 사용자 노출 문구는 **한국어**로 작성한다.

### 상태관리 (GetX)

- 컨트롤러는 `GetxController`를 상속하고, 반응 상태는 `.obs`로 선언한다. (`var isLoggedIn = false.obs;`, `var user = Rx<ProfileModel?>(null);`)
- 상태 변경은 `.value` 할당, 복합 객체 갱신 후에는 `user.refresh()`, 리스트는 `assignAll`/`clear` 사용.
- UI에서 반응 상태 구독은 `Obx(() => ...)`로 감싼다.
- **컨트롤러 등록 (전역 vs 로컬)**:
  - **전역**: 앱 전체 수명 동안 필요한 컨트롤러(`SessionController`, `NotificationController`)만 `main.dart`에서 `Get.put`으로 등록한다.
  - **로컬**: 특정 화면 범위의 상태(`ExploreFilterController` 등)는 해당 화면에서 `Get.put`/`Get.lazyPut`으로 등록한다.
  - 접근은 항상 `Get.find<T>()`.

### 화면 이동

| 상황                                       | 방식                                                                                          |
| ------------------------------------------ | --------------------------------------------------------------------------------------------- |
| 위젯(`context` 있음)에서 일반 화면 이동    | `pushScreen(context, Screen())` (`utils/navigation.dart`, iOS는 CupertinoPageRoute 자동 적용) |
| 딥링크 / 외부 진입                         | go_router (`main.dart`의 `appRouter`: `/`, `/profiles/:id`)                                   |
| 컨트롤러 등 `context`가 없는 콜백에서 이동 | `Get.to()` (예외적 탈출구, 남용 금지)                                                         |

### Supabase

- 클라이언트는 `Supabase.instance.client` (컨트롤러에서는 `final supabase = Supabase.instance.client`).
- 쿼리: `supabase.from('table').select().eq(...)`, 스토리지 삭제는 `supabase.storage.from('images').remove([...])`, 복잡한 삭제는 RPC(`supabase.rpc('delete_user')`).
- 비동기 호출은 `try/catch`로 감싸고 실패 시 한국어 메시지로 `debugPrint` (예: `debugPrint("프로필 조회 에러: $e")`). 조용히 실패해도 되는 경우를 제외하면 사용자에게 피드백을 준다.

### 모델

- DB(snake_case) ↔ 모델(camelCase) 매핑은 `Model.fromJson(Map<String, dynamic> json)` 생성자에서 처리한다.
- enum 역직렬화는 `SessionEnum.values.byName(e)`, nullable 리스트는 `?.map(...).toList() ?? []` 패턴.

### Enum

- 도메인 enum은 `models/`에 파일 단위로 둔다 (`session_enum.dart`, `region_enum.dart` 등).
- 사용자 노출 라벨은 enum과 분리된 `Map<Enum, String>`(예: `sessionMap`)으로 관리한다.

### 공통 UI / 유틸

- 스낵바: `customSnackbar(text)` (`utils/custom_snackbar.dart`).
- 확인/알림 다이얼로그: `showModal(...)` (`widgets/modal.dart`) — confirm/cancel 텍스트와 콜백을 넘긴다.
- 로그인·프로필 보유 확인이 필요한 액션은 `requireAuthAndProfile(context, onAuthorized: ...)` (`utils/auth_guard.dart`)로 감싼다.
- 애널리틱스 이벤트는 `Analytics` 정적 메서드로 호출하고(코드 기반), 이벤트 이름은 GA4 컨벤션(snake_case). 새 이벤트는 `utils/analytics.dart`에 메서드로 추가한다.

### 커밋

- Conventional Commits 사용: `feat:`, `chore:`, `style:`, `fix:` 등. 메시지는 한국어.
- **커밋은 사용자의 명시적 허락 후에만** 수행한다.
