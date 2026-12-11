# 공연 게시글 DB 설계 초안

`public.concert_posts` 한 테이블에서 공연 홍보글과 공연 밴드 모집글을 관리한다. 공연 탭과 글쓰기 폼은 `post_type`으로 구분한다. 기존 밴드 탐색 게시글은 현재 `posts` 모델을 사용한다.

```mermaid
erDiagram
    AUTH_USERS ||--o{ CONCERT_POSTS : "작성"
    AUTH_USERS ||--o{ CONCERT_POST_LIKES : "좋아요"
    CONCERT_POSTS ||--o{ CONCERT_POST_LIKES : "받음"
    CONCERT_POSTS {
        uuid id PK
        uuid user_id FK
        text post_type
        text title
        text description
        timestamptz created_at
    }
    CONCERT_POST_LIKES {
        uuid user_id PK, FK
        uuid concert_post_id PK, FK
        timestamptz liked_at
    }
```

## 공통 필드

| 필드                       | 타입          | 필수                 | 폼과 저장 규칙                                                             |
| -------------------------- | ------------- | -------------------- | -------------------------------------------------------------------------- |
| `id`                       | `uuid`        | 예                   | PK, 기본값 `gen_random_uuid()`                                             |
| `user_id`                  | `uuid`        | 예                   | `auth.users(id)` FK, 기본값 `auth.uid()`, 계정 삭제 시 함께 삭제           |
| `post_type`                | `text`        | 예                   | `promotion`은 우리 공연 홍보글, `recruitment`는 공연 밴드 모집글           |
| `title`, `description`     | `text`        | 예                   | 제목, 자세한 글. 공백만 있는 입력은 거절                                   |
| `location`                 | `text`        | 예                   | 공연장 이름 또는 모집 지역. 공백만 있는 입력은 거절                        |
| `contact`                  | `text`        | 예                   | 홍보글의 문의 방법, 모집글의 지원 방법. 공개 가능한 오픈채팅 링크나 연락처 |
| `starts_at`                | `timestamptz` | 홍보 필수, 모집 선택 | 공연 일시. 화면은 한국 시간으로 표시                                       |
| `images`                   | `text[]`      | 예                   | 첨부 이미지의 Supabase Storage 객체 경로, 기본값 빈 배열                   |
| `created_at`, `updated_at` | `timestamptz` | 예                   | 기본값 `now()`. 수정 시 서버에서 `updated_at` 갱신                         |

## 유형별 필드

| 유형 | 필드               | 타입          | 해당 유형에서 필수 | 폼과 저장 규칙                                                                                               |
| ---- | ------------------ | ------------- | ------------------ | ------------------------------------------------------------------------------------------------------------ |
| 홍보 | `venue_address`    | `text`        | 아니요             | 상세 주소                                                                                                    |
| 홍보 | `ticket_price_krw` | `integer`     | 아니요             | 0은 무료, `NULL`은 미정. 음수 거절                                                                           |
| 홍보 | `ticket_url`       | `text`        | 아니요             | 예매 URL. 입력 시 HTTPS URL 검증                                                                             |
| 모집 | `sessions`         | `text[]`      | 예                 | 모집 포지션 1개 이상. DB 연결 시 텍스트 프로토타입을 선택형 입력으로 바꾸고 앱의 `SessionEnum.name`으로 저장 |
| 모집 | `deadline_at`      | `timestamptz` | 아니요             | 모집 마감 일시. `NULL`은 상시 모집                                                                           |
| 모집 | `closed_at`        | `timestamptz` | 아니요             | 작성자가 조기 마감한 시간. 화면에서는 `closed_at`이 있거나 `deadline_at <= now()`일 때 마감 표시             |

유형별 필드와 `starts_at`은 DB 컬럼에서 `NULL`을 허용하고, 행의 `post_type`을 기준으로 `CHECK` 제약을 둔다. 홍보글은 공연 일시를 요구하고 모집 전용 필드를 비운다. 모집글은 1개 이상의 유효한 포지션을 요구하고 홍보 전용 필드를 비운다. 포지션의 허용값은 앱과 DB에 같은 값으로 유지한다.

## 조회와 권한

- 탭은 `post_type`으로 필터링하고 `created_at DESC, id DESC`로 정렬한다. 정렬을 지원하는 복합 인덱스는 `(post_type, created_at DESC, id DESC)`다.
- Supabase RLS를 켠다. 공개 게시글은 앱에서 조회할 수 있게 하고, 등록·수정·삭제는 `authenticated` 역할과 `auth.uid() = user_id` 조건을 사용한다. 수정 정책은 기존 행의 `USING`과 수정된 행의 `WITH CHECK` 양쪽에서 작성자 조건을 확인한다.
- 이미지 업로드와 삭제는 해당 작성자의 Storage 경로만 허용한다. 모집 연락처는 공개 글에 표시되므로 폼에서 공개 범위를 안내한다.

## 좋아요

`public.concert_post_likes`는 홍보글과 모집글의 좋아요를 저장한다. 좋아요를 누르면 행을 추가하고, 취소하면 해당 행을 삭제한다.

| 필드 | 타입 | 저장 규칙 |
| --- | --- | --- |
| `user_id` | `uuid` | 필수, `auth.users(id)` FK, 계정 삭제 시 함께 삭제 |
| `concert_post_id` | `uuid` | 필수, `concert_posts(id)` FK, 게시글 삭제 시 함께 삭제 |
| `liked_at` | `timestamptz` | 필수, 기본값 `now()` |

- 두 FK에 `ON DELETE CASCADE`를 적용한다. 복합 PK `(user_id, concert_post_id)`로 사용자별 게시글 좋아요를 한 건으로 제한한다.
- 내 좋아요 목록은 `user_id`로 필터링해 `concert_posts`와 조인한 뒤 `liked_at DESC, concert_post_id DESC`로 정렬한다. 목록 조회 인덱스는 `(user_id, liked_at DESC, concert_post_id DESC)`다. 게시글 삭제 시 좋아요 행 탐색에 `(concert_post_id)` 인덱스를 사용한다.
- 좋아요 행에는 RLS를 켜고 `authenticated` 역할에 본인 행의 조회·등록·삭제를 허용한다. 조회·삭제 정책은 `USING (auth.uid() = user_id)`, 등록 정책은 `WITH CHECK (auth.uid() = user_id)`를 사용한다.

필드의 필수 여부와 저장 규칙은 초안 기준이다.
