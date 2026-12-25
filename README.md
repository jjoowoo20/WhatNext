# WhatNext — 지금 뭐 하지?

### 👉 [가입 없이 바로 체험하기](https://whatnext-ani2.onrender.com/?demo)

기록과 통계가 채워진 임시 계정으로 시작합니다. 직접 가입해서 쓰려면 [whatnext-ani2.onrender.com](https://whatnext-ani2.onrender.com)으로 들어가세요.

> 고민은 짧게, 즐거움은 길게.

남은 시간, 예산, 같이 있는 사람, 기분, 날씨를 바탕으로 **지금 하기 좋은 활동을 점수로 추천하는** 앱입니다.
설치 없이 폰이나 PC 브라우저에서 열립니다. 무료 서버라 한동안 접속이 없었다면 첫 화면이 뜨는 데 1분쯤 걸릴 수 있습니다.

<table>
  <tr>
    <td align="center"><img src="docs/images/home.png" width="230" alt="시간, 예산, 동행, 기분을 고르는 홈 화면"><br><b>상황 고르기</b></td>
    <td align="center"><img src="docs/images/result.png" width="230" alt="적합도와 이유를 보여주는 추천 결과"><br><b>점수와 이유로 추천</b></td>
    <td align="center"><img src="docs/images/roulette.gif" width="230" alt="추천 활동이 담긴 룰렛이 도는 모습"><br><b>못 고르겠으면 룰렛</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/places.jpg" width="230" alt="주변 노래방을 지도와 목록으로 보여주는 화면"><br><b>가까운 장소 찾기</b></td>
    <td align="center"><img src="docs/images/stats.png" width="230" alt="활동 통계와 취향 분석 화면"><br><b>취향 분석과 통계</b></td>
    <td align="center"><img src="docs/images/explore.png" width="230" alt="활동을 분류와 이름으로 찾는 탐색 화면"><br><b>활동 둘러보기</b></td>
  </tr>
</table>

**목차:** [주요 기능](#주요-기능) · [추천 알고리즘](#추천-알고리즘) · [구조](#구조) · [트러블슈팅](#트러블슈팅) · [설계하면서 고민한 점](#설계하면서-고민한-점) · [테스트](#테스트) · [실행하기](#실행하기)

## 주요 기능

- **추천:** 활동 30개 중 조건에 맞지 않는 것을 거르고, 남은 활동을 점수로 정렬해 이유와 함께 보여줍니다.
- **취향 학습:** 별점과 즐겨찾기를 분석해 해보지 않은 활동의 점수에도 반영합니다.
- **날씨 반영:** 비, 눈, 추위, 더위에는 실내를, 맑은 날에는 야외를 먼저 추천합니다.
- **룰렛:** 추천받은 활동이 자동으로 들어가고, 직접 항목을 넣을 수도 있습니다.
- **주변 장소:** 내 위치에서 5km 안의 장소를 거리순 목록과 지도로 보여줍니다.
- **기록과 통계:** 별점, 후기, 사진, 시간, 지출을 남기고 그래프로 봅니다.
- **체험:** 가입하지 않아도 기록이 채워진 임시 계정으로 모든 기능을 써볼 수 있습니다.
- **계정:** 가입, 로그인, 비밀번호 변경, 회원 탈퇴를 지원합니다. 추천, 룰렛, 탐색은 로그인 없이도 됩니다.

## 추천 알고리즘

외부 AI 없이, 왜 추천했는지 설명할 수 있는 가중치 방식을 썼습니다. 코드는 [recommender.dart](lib/services/recommender.dart)와 [taste_profile.dart](lib/services/taste_profile.dart)에 있습니다.

**1단계, 거르기.** 시간이나 예산을 넘거나 인원, 실내외 조건이 맞지 않으면 제외합니다. 점수만으로 정렬하면 예산이 0원인 사람에게도 유료 활동이 높은 점수로 나올 수 있기 때문입니다.

**2단계, 점수.** 남은 활동을 다섯 항목으로 평가합니다.

| 항목 | 배점 | 기준 |
|---|:-:|---|
| 시간 | 25 | 남은 시간을 알차게 쓸수록 높음 |
| 기분 | 20 | 고른 기분에 어울리면 만점 |
| 취향 | 20 | 별점과 즐겨찾기로 학습한 선호도 |
| 예산 | 15 | 예산에 여유가 남을수록 높음 |
| 날씨 | 10 | 궂으면 실내, 맑으면 야외가 높음 |

취향이나 날씨를 모르면 그 항목을 빼고 나머지를 100점으로 환산합니다. 그래서 처음 온 사용자도, 날씨 서비스가 멈춰도 추천은 동작합니다.

**취향 계산.** 별점 3점을 보통으로 보고 활동 자체와 특징(기분, 실내외)의 선호도를 -1~1로 구합니다. 기록 한두 개로 단정하지 않도록 "보통" 기록이 몇 개 더 있다고 가정해 평균을 냅니다. 직접 해본 활동의 평가는 비슷한 활동에서 짐작한 값보다 두 배 중요하게 봅니다.

## 구조

```mermaid
flowchart TB
  app["Flutter 웹앱"]
  subgraph render["Render"]
    api["Node.js · Express<br/>API + 웹앱 제공"]
  end
  db[("TiDB Cloud<br/>MySQL 호환")]
  kakao["카카오 로컬 API<br/>장소 검색"]
  meteo["Open-Meteo<br/>날씨"]
  osm["OpenStreetMap<br/>지도"]

  app -->|"로그인 · 기록 · 사진"| api
  app -->|"장소 검색"| api
  api --> db
  api -->|"API 키는 서버에만"| kakao
  app -->|"키가 필요 없는 요청"| meteo
  app --> osm
```

| 영역 | 기술 | 고른 이유 |
|---|---|---|
| 앱 | Flutter, Dart | 웹으로 먼저 배포하고, 같은 코드로 모바일 앱까지 넓힐 수 있음 |
| 서버 | Node.js, Express | 앱과 DB, 외부 API 사이의 얇은 계층으로 충분 |
| DB | MySQL (배포는 TiDB Cloud) | 사용자, 기록, 사진의 관계가 뚜렷한 데이터 |
| 배포 | GitHub Actions, Render | `main`에 푸시하면 앱 테스트를 거쳐 자동 배포 |

상태 관리 패키지는 쓰지 않았습니다. 화면을 넘어 공유하는 상태가 로그인, 기록, 즐겨찾기, 날씨뿐이라 Flutter의 `ChangeNotifier`로 충분했습니다.

<details>
<summary>DB 구조</summary>

```mermaid
erDiagram
  users ||--o{ activity_records : "기록한다"
  users ||--o{ favorites : "즐겨찾기한다"
  activity_records ||--o| record_photos : "사진을 붙인다"
  users {
    int id PK
    varchar email UK
    char password_hash
    varchar nickname
  }
  activity_records {
    int id PK
    int user_id FK
    varchar activity_id "직접 만든 활동은 NULL"
    varchar activity_name
    tinyint rating
    varchar comment
    smallint duration_minutes
    int cost
    date done_on
  }
  favorites {
    int user_id PK
    varchar activity_id PK
  }
  record_photos {
    int record_id PK
    char file_name
    varchar content_type
  }
```

</details>

<details>
<summary>API 목록</summary>

| 요청 | 하는 일 | 로그인 |
|---|---|:-:|
| `POST /auth/signup`, `/auth/login` | 가입, 로그인 | |
| `POST /auth/demo` | 체험 계정 만들기 | |
| `GET /me` | 내 정보 | 필요 |
| `PUT /me/password` | 비밀번호 변경 | 필요 |
| `POST /me/deletion` | 회원 탈퇴 | 필요 |
| `GET`, `POST /records` | 기록 목록, 새 기록 | 필요 |
| `PUT`, `DELETE /records/:id` | 기록 수정, 삭제 | 필요 |
| `GET`, `PUT`, `DELETE /records/:id/photo` | 사진 보기, 올리기, 빼기 | 필요 |
| `GET /favorites` | 즐겨찾기 목록 | 필요 |
| `PUT`, `DELETE /favorites/:activityId` | 즐겨찾기 추가, 해제 | 필요 |
| `GET /places` | 주변 장소 검색 | |

</details>

## 트러블슈팅

만들면서 실제로 막혔던 문제들을 정리했다.

### 1. 로그인을 누르면 엉뚱한 서버가 대답했다

- **문제:** 로그인 기능을 다 만들었는데 앱에서 서버에 연결이 안 됐다. 서버는 분명히 켜져 있었는데, 요청을 보내면 내가 만든 적 없는 `Not Found`라는 답이 왔다.
- **원인:** 다른 프로젝트 서버가 이미 3000번 포트를 쓰고 있었다. 신기한 건 내 서버도 오류 없이 켜졌다는 점이다. 내 서버는 `127.0.0.1`(IPv4)에서, 다른 서버는 `::`(IPv6)에서 기다리고 있어서 둘 다 3000번을 쓸 수 있었다. 그런데 앱은 `localhost`로 접속했고, `localhost`가 IPv6 쪽으로 먼저 연결되면서 다른 서버로 갔다.
- **해결:** 포트를 겹치지 않는 4100번으로 바꾸고, 앱이 접속하는 주소도 `localhost` 대신 `127.0.0.1`로 정확하게 적었다.
- **배운 점:** `localhost`와 `127.0.0.1`은 항상 같은 게 아니었다. 그리고 "서버가 켜졌다"와 "내 요청이 그 서버로 간다"는 다른 얘기라서, 이상할 때는 어떤 프로그램이 그 포트를 쓰는지부터 확인해야 한다.

### 2. 테스트는 다 통과했는데 사진 추가가 안 됐다

- **문제:** 사진 기능을 만들고 테스트 59개가 전부 통과했다. 그런데 웹에서 직접 "사진 추가"를 눌러 보니 아무 일도 일어나지 않았다. 화면에는 오류도 안 나오고, 개발자 도구 콘솔에만 오류가 찍혀 있었다.
- **원인:** 두 가지가 겹쳤다. 첫째, 이전 빌드 캐시가 남아 있어서 새로 추가한 사진 플러그인이 웹 빌드에 빠져 있었다. 둘째, 테스트에서는 진짜 사진 선택창 대신 가짜 객체를 썼기 때문에 플러그인이 빠진 걸 알 수 없었다.
- **해결:** 캐시를 지우고 다시 빌드해서 고쳤다. 그리고 어떤 이유로든 사진을 못 가져오면 "사진을 가져오지 못했어요"라고 꼭 알려 주도록 바꿨다.
- **배운 점:** 테스트 통과가 "잘 된다"는 뜻은 아니다. 테스트에서 가짜로 바꿔 놓은 부분은 직접 눌러 봐야 한다. 오류가 났는데 아무 말도 안 하는 앱이 제일 고치기 어렵다는 것도 알았다.

### 3. 5점 준 활동이랑 비슷하기만 한 활동의 점수가 똑같았다

- **문제:** 취향 점수를 만들 때, 달리기에 별점 5점을 두 번 줬으면 달리기 점수가 제일 높아야 한다고 생각했다. 그런데 테스트를 돌려 보니 한 번도 안 해 본 자전거와 똑같이 0.75가 나왔다.
- **원인:** 기록이 적을 때 점수가 확 튀지 않게 하려고 "보통 점수인 기록 2개"를 섞어서 평균을 냈다. 문제는 **직접 준 별점**과 **비슷한 활동으로 짐작한 점수**에 똑같이 2개씩 섞었다는 것이다. 그래서 직접 해 봤다는 정보가 아무 차이도 만들지 못했다.
- **해결:** 직접 준 별점은 더 믿을 만하니까 1개만 섞고, 짐작한 점수에는 그대로 2개를 섞었다.

  ```dart
  static const _ownNeutralCount = 1;   // 직접 해 본 활동
  static const _traitNeutralCount = 2; // 비슷한 활동으로 짐작한 값
  ```

- **배운 점:** 계산식은 그럴듯해 보여도 틀릴 수 있다. "이런 경우엔 이게 더 커야 한다"를 먼저 테스트로 적어 두니까 눈으로는 못 찾았을 실수를 바로 잡을 수 있었다.

### 4. 웹에서 한글이 전부 네모(□)로 보였다

- **문제:** 웹으로 앱을 열면 처음 몇 초 동안 한글이 전부 네모로 나왔다. 인터넷이 느릴수록 오래 갔다.
- **원인:** Flutter 웹은 글자를 브라우저가 아니라 직접 그린다. 그래서 컴퓨터에 깔린 한글 글꼴을 쓰지 않고, 필요한 글꼴을 인터넷에서 받아 온다. 다 받기 전까지는 그릴 글자가 없어서 네모가 나온 것이다.
- **해결:** 무료로 쓸 수 있는 Pretendard 글꼴을 앱 안에 넣었다. 이제 한글 글꼴을 따로 받지 않아서 첫 화면부터 제대로 나온다.
- **배운 점:** 내 컴퓨터에서 빨리 뜬다고 다른 사람도 그런 건 아니다. 첫 화면에 꼭 필요한 건 앱에 넣어 두는 게 안전하다.

### 5. 폰으로 보니 홈 화면 아래가 텅 비어 있었다

- **문제:** 개발할 때 보던 화면 크기에서는 괜찮았는데, 세로로 긴 폰 크기로 보니 선택 칸 아래에 빈 공간이 크게 남았다.
- **원인:** 선택 칸의 높이가 내용에 맞게 고정되어 있어서, 화면이 길어지면 남는 공간이 전부 아래로 몰렸다.
- **해결:** 화면이 길면 선택 칸들이 남는 높이를 나눠 갖고, 화면이 짧으면 스크롤되게 바꿨다. 태블릿에서 칸이 너무 커지지 않게 최대 높이도 정했다. 긴 화면(390×845)과 짧은 화면(320×480)을 둘 다 테스트에 넣었다.
- **배운 점:** 한 가지 크기로만 보고 만들면 안 된다. 폰은 길이가 제각각이라, "공간이 남을 때"와 "모자랄 때"를 둘 다 생각해야 한다.

### 6. 푸시해도 사이트가 저절로 바뀌지 않는 구조였다

- **문제:** 코드를 고쳐서 푸시하면 사이트도 자동으로 바뀌게 하고 싶었다. 그런데 Render에 가입한 GitHub 계정과 레포가 있는 계정이 달라서 레포가 목록에 나오지 않았다.
- **원인:** 어쩔 수 없이 공개 레포 주소로 연결했는데, 이렇게 하면 Render가 새 푸시를 스스로 알아차리지 못한다.
- **해결:** GitHub Actions가 테스트와 빌드를 끝내면 Render의 Deploy Hook 주소를 호출해서 "다시 배포해 줘"라고 직접 알리게 했다. 이 주소를 아는 사람은 누구나 배포를 시킬 수 있어서 코드에 적지 않고 GitHub 시크릿에 넣었다. 정말 바뀌었는지 확인할 수 있게 서버가 지금 어떤 버전인지 알려 주는 주소(`/healthz`)도 만들었다.
- **배운 점:** 자동 배포는 마법이 아니라 "누가 누구에게 언제 알려 주느냐"의 문제였다. 빌드가 끝난 뒤에 알리는 순서라서, 테스트가 실패하면 망가진 코드가 사이트에 올라가지도 않는다.

## 설계하면서 고민한 점

문제가 생기기 전에 미리 생각해서 정한 것들이다.

| 고민 | 결정 |
|---|---|
| 웹앱 코드는 누구나 볼 수 있는데 API 키를 어디에 둘까? | 키는 서버에만 두고, 장소 검색은 서버가 대신 요청한다. |
| 비밀번호를 바꿔도 다른 기기의 로그인이 살아 있으면? | 로그인 토큰에 비밀번호 해시로 만든 표식을 넣고 요청마다 비교한다. 비밀번호를 바꾸면 예전 토큰은 바로 못 쓰게 된다. |
| 기록은 저장됐는데 사진만 실패하면? | 저장된 기록을 기억해 뒀다가, 다시 누르면 새로 만들지 않고 사진만 다시 올린다. |
| 무료 서버는 재시작하면 파일이 지워지는데 사진은? | 사진 보관소를 폴더용과 DB용 두 가지로 만들고 설정으로 고른다. 둘 다 같은 테스트를 통과해야 한다. |
| 체험 계정 하나를 여러 명이 같이 쓰면? | 누를 때마다 임시 계정을 새로 만들고 하루 뒤에 지운다. 그래서 서로의 기록을 망칠 수 없다. |
| 위치 정보는 얼마나 써야 할까? | 관련 기능을 누를 때만 권한을 묻고, 날씨 서비스에는 약 10km 단위로 뭉뚱그린 위치만 보낸다. |

## 테스트

앱 63개, 서버 39개의 테스트가 있습니다. 예를 들면 이런 것을 확인합니다.

- 고를 수 있는 모든 조건 조합에서 추천이 하나 이상 나오는지
- 룰렛의 모든 칸이 고르게 나오고, 화살표가 가리킨 칸과 결과가 같은지
- 다른 사람의 기록과 사진을 보거나 바꿀 수 없는지
- 탈퇴하면 그 사용자의 데이터만 모두 지워지는지
- 체험하는 사람끼리 서로의 기록에 영향을 주지 않는지
- 늦게 도착한 이전 요청이 새 결과를 덮어쓰지 않는지

## 실행하기

Flutter 3.41, Node.js 22 이상, MySQL 8이 필요합니다.

```sh
# 서버
cd server
npm install
npm run setup                                      # .env와 DB 설정 SQL 생성
mysql -u root -p -e "source db/setup.local.sql"    # 처음 한 번만
npm run dev

# 앱 (다른 터미널, 프로젝트 폴더에서)
flutter run -d chrome
```

추천, 룰렛, 탐색은 서버 없이도 동작합니다. 주변 장소를 찾으려면 [카카오 개발자 사이트](https://developers.kakao.com)의 REST API 키를 `server/.env`의 `KAKAO_REST_API_KEY`에 넣습니다.

<details>
<summary>그 밖의 실행 방법</summary>

**테스트:** 앱은 `flutter test`, 서버는 `server` 폴더에서 `npm test`로 실행합니다. 서버 테스트는 별도의 `whatnext_test` DB를 씁니다.

**평소 쓰는 브라우저에서 열기:** 웹앱을 빌드하고 서버를 켠 뒤 http://127.0.0.1:4100 에 접속합니다.

```sh
flutter build web --no-web-resources-cdn
```

**실제 폰에서 서버에 연결하기:** `server/.env`의 `HOST`를 `0.0.0.0`으로 바꾸고 PC 주소를 지정합니다.

```sh
flutter run --dart-define=API_BASE_URL=http://PC주소:4100
```

</details>

<details>
<summary>배포 방법</summary>

`main`에 푸시하면 GitHub Actions가 앱을 검사하고 빌드해 `deploy` 브랜치에 올린 뒤, Render에 다시 배포하라고 알립니다. `/healthz`의 `version`으로 어떤 배포가 떠 있는지 알 수 있습니다.

1. [TiDB Cloud](https://tidbcloud.com)에서 Starter 인스턴스를 만들고 접속 정보를 확인합니다.
2. [Render](https://render.com)에서 New > Blueprint로 이 레포를 연결합니다. 설정은 [render.yaml](render.yaml)에 있습니다.
3. `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `KAKAO_REST_API_KEY`를 Render 화면에 입력합니다.
4. Render 서비스의 Settings > Deploy Hook 주소를 GitHub 레포의 Actions 시크릿 `RENDER_DEPLOY_HOOK_URL`에 넣습니다.

</details>

<details>
<summary>폴더 구조</summary>

```
assets/          활동 데이터(JSON), 글꼴
lib/
  core/          테마, 서버 주소 등 공통 설정
  models/        활동, 상황, 기록, 날씨, 장소
  data/          서버 통신, 위치, 사진 등 외부와 닿는 부분
  services/      추천 점수, 취향 분석, 통계 계산
  features/      화면별 코드
  widgets/       공용 위젯
server/
  src/           API
  db/            테이블 정의
  test/          서버 테스트
```

</details>

## 앞으로

- 가까이에 할 곳이 있는 활동에 위치 점수 더하기
- 비밀번호 찾기
- Android 앱으로 배포하기

## 사용한 것

- 날씨: [Open-Meteo](https://open-meteo.com) (CC BY 4.0)
- 지도: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors
- 장소 검색: [카카오 로컬 API](https://developers.kakao.com)
- 글꼴: [Pretendard](https://github.com/orioncactus/pretendard) (SIL OFL 1.1)

---

포트폴리오로 만든 개인 프로젝트입니다. 기획은 직접 했고, 개발은 [Claude Code](https://claude.com/claude-code)와 함께 했습니다.
