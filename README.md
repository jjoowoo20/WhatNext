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

## 주요 기능

- **추천:** 조건에 맞지 않는 활동을 거르고, 남은 활동을 점수로 정렬해 이유와 함께 보여줍니다.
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

## 고민과 해결

### API 키를 앱에 넣지 않기

웹앱 코드는 누구나 볼 수 있어 키를 넣으면 그대로 노출됩니다. 장소 검색은 서버가 대신 요청하고, 카카오의 오류 내용도 앱에 전달하지 않습니다.

### 비밀번호를 바꿔도 예전 로그인이 살아 있는 문제

JWT는 발급한 뒤 취소하기 어렵습니다. 토큰에 비밀번호 해시로 만든 짧은 표식을 넣고 요청마다 비교해, 비밀번호를 바꾸는 순간 다른 기기의 토큰이 모두 무효가 되게 했습니다. 토큰 목록을 따로 저장할 필요가 없습니다.

### 사진만 실패했을 때 기록이 두 번 생기는 문제

기록을 저장한 뒤 사진 업로드가 실패하면, 다시 저장할 때 같은 기록이 하나 더 생깁니다. 한 번 저장된 기록을 기억해 두고 다음에는 수정과 사진 업로드만 하도록 했습니다.

### 재시작하면 파일이 사라지는 무료 서버

사진 보관소를 같은 형태의 두 구현(폴더, DB)으로 나누고 환경 변수로 고릅니다. 두 구현이 같은 테스트를 통과하는지 확인합니다.

### 특정 DB에 묶이지 않기

배포용으로 MySQL 호환 DB를 쓰기 위해 MySQL 8 전용 문법을 걷어내고, 삭제할 때 외래 키의 연쇄 삭제에만 기대지 않게 했습니다. 서버 테스트 전체를 로컬 MySQL과 TiDB에서 모두 돌려 확인했습니다.

### 체험 계정을 여럿이 같이 쓰면 생기는 문제

계정 하나를 공유하면 누군가 기록을 지우거나 이상한 내용을 남길 수 있습니다. 체험을 시작할 때마다 기록이 채워진 임시 계정을 새로 만들고, 하루가 지난 계정은 다음 체험이 시작될 때 지웁니다. 별도의 예약 작업이 필요 없어 잠드는 무료 서버에서도 동작합니다.

### 위치 정보를 필요한 만큼만 쓰기

앱을 켜자마자 위치 권한을 묻지 않고, 사용자가 관련 기능을 누를 때 묻습니다. 날씨 서비스에는 약 10km 단위로 뭉뚱그린 위치만 보냅니다.

## 테스트

앱 63개, 서버 39개의 테스트가 있습니다. 예를 들면 이런 것을 확인합니다.

- 고를 수 있는 모든 조건 조합에서 추천이 하나 이상 나오는지
- 룰렛의 모든 칸이 고르게 나오고, 화살표가 가리킨 칸과 결과가 같은지
- 다른 사람의 기록과 사진을 보거나 바꿀 수 없는지
- 탈퇴하면 그 사용자의 데이터만 모두 지워지는지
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

기획은 직접 했고, 개발은 [Claude Code](https://claude.com/claude-code)와 함께 했습니다.
