## 👉 [WhatNext 바로 써보기](https://whatnext-ani2.onrender.com)

https://whatnext-ani2.onrender.com

설치 없이 폰이나 PC 브라우저에서 바로 열립니다. 한동안 접속이 없었다면 첫 화면이 뜨는 데 1분쯤 걸릴 수 있습니다.

---

# WhatNext — 지금 뭐 하지?

> 고민은 짧게, 즐거움은 길게.

남은 시간, 예산, 동행, 기분에 맞는 활동을 추천하는 Flutter 앱입니다.

## 실행

```sh
flutter pub get
flutter run
```

테스트는 `flutter test`로 실행합니다.

평소 쓰는 브라우저에서 주소로 열려면 웹앱을 한 번 빌드하고 서버를 켠 뒤 http://127.0.0.1:4100 에 접속합니다. 앱 코드를 바꾸면 다시 빌드합니다.

```sh
flutter build web --no-web-resources-cdn
```

추천과 룰렛은 서버 없이도 동작합니다. 로그인에는 아래 서버가 필요합니다.

실제 폰에서는 PC 주소를 지정해 실행하고, `server/.env`의 `HOST`를 `0.0.0.0`으로 바꿉니다.

```sh
flutter run --dart-define=API_BASE_URL=http://PC주소:4100
```

## 서버 실행

Node.js 22 이상과 MySQL 8이 필요합니다.

```sh
cd server
npm install
npm run setup    # .env와 db/setup.local.sql 생성
mysql -u root -p -e "source db/setup.local.sql"    # 처음 한 번만
npm run dev
```

주변 장소를 찾으려면 [카카오 개발자 사이트](https://developers.kakao.com)에서 받은 REST API 키를 `server/.env`의 `KAKAO_REST_API_KEY`에 넣고 서버를 다시 켭니다. 지도는 키 없이 OpenStreetMap으로 표시합니다.

후기 사진은 `server/uploads`에 저장되며 GitHub에는 올라가지 않습니다. 한 장에 5MB까지이고, 본인만 볼 수 있습니다.

테이블은 서버가 시작할 때 자동으로 만들어집니다. 테스트는 `npm test`로 실행하며, 별도의 `whatnext_test` DB를 씁니다.

## 배포

`main`에 푸시하면 GitHub Actions가 웹앱을 빌드해 `deploy` 브랜치에 올리고, Render에 다시 배포하라고 알립니다.

1. [TiDB Cloud](https://tidbcloud.com)에서 Starter 인스턴스를 만들고 접속 정보를 확인합니다. (MySQL 호환)
2. [Render](https://render.com)에서 New > Blueprint로 이 레포를 연결합니다. 설정은 `render.yaml`에 있습니다.
3. `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `KAKAO_REST_API_KEY`를 Render 화면에 입력합니다.
4. Render 서비스의 Settings > Deploy Hook 주소를 GitHub 레포의 Actions 시크릿 `RENDER_DEPLOY_HOOK_URL`에 넣습니다.

무료 서버는 15분 동안 접속이 없으면 잠들고, 다음 접속 때 깨어나는 데 1분쯤 걸립니다.

## 폴더 구조

```
assets/data/     활동 데이터(JSON)
assets/fonts/    한글 글꼴 Pretendard(SIL OFL 1.1)
lib/
  core/          테마, 서버 주소 등 공통 설정
  models/        활동, 상황, 사용자 모델
  data/          데이터 불러오기, 서버 통신
  services/      추천 점수, 통계 계산
  features/      화면별 코드 (shell, auth, account, home, weather, places, activities, result, records, favorites, explore, roulette, stats, my)
  widgets/       공용 위젯
server/          Node.js 서버와 MySQL 테이블
```

## 개발 계획

- [x] 프로젝트 틀: 하단 탭, 테마, 모델, 활동 데이터
- [x] 1차: 상황 입력, 조건별 추천, 랜덤 룰렛
- [x] 2차: 서버, 회원가입, 로그인 (Node.js, MySQL)
- [x] 2차: 활동 기록, 후기와 별점, 즐겨찾기
- [x] 2차: 사진 등록
- [x] 비밀번호 변경, 회원 탈퇴
- [x] 3차: 날씨 연동
- [x] 3차: 주변 장소 검색, 지도
- [x] 4차: 통계 그래프
- [x] 4차: 취향 분석
- [ ] 4차: 애니메이션 다듬기

## 추천 방식

예산, 시간, 인원, 실내/실외 조건에 맞지 않는 활동을 먼저 제외한 뒤 점수로 순위를 정합니다.

| 시간 | 기분 | 취향 | 예산 | 위치 | 날씨 |
|---|---|---|---|---|---|
| 25 | 20 | 20 | 15 | 10 | 10 |

취향은 별점과 즐겨찾기가 합쳐서 3개 이상일 때 반영합니다. 별점이 높은 활동과 특징(기분, 실내/실외)이 비슷한 활동의 점수가 올라갑니다.

날씨는 [Open-Meteo](https://open-meteo.com)(CC BY 4.0, 비상업적 이용 무료)에서 가져옵니다. 비나 눈이 오거나 5도 미만, 30도 이상이면 실내 활동, 맑으면 야외 활동의 점수가 올라갑니다.

위치 점수는 아직 계산하지 않습니다. 취향이나 날씨를 모를 때도 그 항목을 빼고 나머지를 100점으로 환산합니다.
