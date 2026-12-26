# ZAE Labeler — 개발 안내

이 폴더가 ZAE Labeler 앱입니다(Flutter 3.50, Riverpod 3, 웹 + Windows·macOS·Linux).
사용자용 소개는 [저장소 첫 화면 README](../README.md)와 [zae-labeler.web.app](https://zae-labeler.web.app)을 보세요.

## 실행

```bash
flutter pub get
flutter run -d chrome
```

- 데스크톱: `flutter run -d windows` / `macos` / `linux`
- 빌드 종류는 `--dart-define=FLAVOR=development` 또는 `production`으로 정합니다(`lib/src/core/env.dart`). 아무것도 안 주면 둘 다 아닌 로컬 빌드입니다.

## 검사 (CI와 같은 순서)

```bash
flutter analyze --no-fatal-infos
```

```bash
dart run tool/check_layers.dart
```

```bash
flutter test
```

- 크롬 테스트: CI는 `dart run tool/web_test_bundle.dart <묶음> 3`으로 테스트를 묶어서 `flutter test --platform=chrome test/web_bundle_test.dart`로 돌립니다.
- 파일을 읽고 쓰는 테스트는 맨 위에 `@TestOn('vm')`을 붙입니다. Windows에서는 줄바꿈이 CRLF일 수 있으니 파일 내용을 비교할 때 `\r\n`을 맞춥니다.
- 그 밖의 테스트:
  - `agent_bridge/`: `npm test`
  - `ops/daily_digest/`: `npm test`
  - `ops/site_stats/`: `npm test`
  - `rules_test/`(Firestore 보안 규칙, 에뮬레이터): `npm ci`를 먼저 하고 `npm test`

## 폴더

| 경로 | 내용 |
|---|---|
| `lib/src/app` | 앱 시작점, 라우터, 의존성 연결 |
| `lib/src/features/<기능>` | 기능별 코드(`presentation` · `application` · `data` · `domain`) |
| `lib/src/shared` | 공용 화면 요소, 테마 |
| `lib/src/infra` | 플랫폼 구현(웹·데스크톱 저장소, 파일, 폴더, 공유) |
| `lib/src/core` | 도메인 모델, 규칙, 라벨링 종류별 Strategy, 외부 형식 변환 |
| `lib/l10n/*.arb` | 번역 6개 언어(en, ko, ja, zh, es, hi) |
| `agent_bridge/` | PC 에이전트(MCP) 도우미. Node 패키지 + `.mcpb` |
| `site/` | 정적 SEO 페이지 원본(언어별 소개, FAQ·기능·형식·비교) |
| `tool/` | 계층 검사, 사이트 생성기, IndexNow, 번역 보조 도구 |
| `rules_test/` | Firestore·Storage 보안 규칙 테스트 |
| `ops/` | 하루 요약 알림, 방문수 뱃지 스크립트 |

계층 규칙, 라벨링 종류를 추가하는 방법, 기능 간 의존은 **[ARCHITECTURE.md](ARCHITECTURE.md)**에 있습니다.
코드를 고치기 전에 먼저 읽어 주세요.

## 자주 하는 일

**번역 문구 추가**
1. 6개 `lib/l10n/*.arb`에 같은 키를 넣습니다. 들여쓰기는 4칸입니다.
2. `flutter gen-l10n`을 돌립니다.
3. `dart run tool/gen_keep_words.dart`로 줄바꿈 보조 목록을 다시 만듭니다.
4. `test/l10n_completeness_test.dart`가 빠진 키와 자리표시자를 검사합니다.

**정적 SEO 페이지**
- 원본: `site/site.json`(언어별 소개), `site/pages/**.json`(콘텐츠 페이지)
- 생성: `flutter build web` 뒤에 `dart run tool/gen_site.dart`를 돌리면 `build/web`에 언어별 HTML, `sitemap.xml`, `llms.txt`, `llms-full.txt`, IndexNow 키 파일이 생깁니다.
- 새 페이지를 만들면 `tool/gen_site.dart`의 `contentPageSlugs`에 추가합니다. `test/site_gen_test.dart`가 제목 길이, 설명 길이, 언어 간 구조를 검사합니다.

**새 라벨링 종류**
- ARCHITECTURE.md의 "라벨링 종류" 표를 보세요. 빠짐없는 `switch`가 고칠 곳을 컴파일 오류로 알려 줍니다.

## 브랜치와 배포

| 브랜치 | 하는 일 |
|---|---|
| 작업 브랜치 → `dev` | PR에서 CI(테스트, 크롬, 브릿지, 보안 규칙)를 돌린 뒤 머지합니다. 머지되면 개발 사이트(zae-labeler-dev.web.app, 색인 안 됨)에 자동 배포됩니다. |
| `dev` → `main` | 운영 배포 전에 전체 테스트를 돌립니다. |
| `main` → `release` | 운영 배포입니다(`firebase_hosting_deploy.yml`). 웹 Hosting, 태그와 GitHub 릴리스, IndexNow, 데스크톱 빌드 3종을 만듭니다. |

- 버전은 `pubspec.yaml`의 `version:`이고, 운영 배포 전에 따로 PR로 올립니다.
- `main`을 바로 고치지 않습니다. 모든 변경은 `dev`를 거칩니다.
- macOS 데스크톱 빌드는 Intel 빌드 서버(`macos-15-intel`)에서 Apple 칩·Intel 겸용 앱으로 만듭니다. arm64 서버가 자주 모자라서입니다. 배포 워크플로를 바꾼 PR에서는 `desktop_build_check.yml`이 빌드를 미리 확인합니다(2027년 8월 Intel 이미지 종료 전에 다시 정해야 함).
- 데스크톱 빌드가 GitHub 빌드 서버를 못 받아 취소되면 `desktop_retry.yml`이 10분 뒤 자동으로 다시 돌립니다. 손으로 돌릴 때는 Actions → Desktop build retry → Run workflow를 누릅니다.
- Firestore 보안 규칙(`firestore.rules`)은 워크플로에서 자동으로 배포하지 않습니다. 바꿨으면 `rules_test`를 통과시킨 뒤 직접 배포합니다.

## 지키는 것

- 무료 범위를 지킵니다: Firebase Spark 요금제를 쓰고, Firestore 읽기 횟수가 늘지 않게 설계합니다.
- 데이터 파일은 서버에 올리지 않습니다. 동기화하는 건 프로젝트와 라벨뿐입니다.
- 저장소가 공개라서 사용자 개인정보(이름, 메일, 프로젝트 이름)는 이슈, 로그, 사이트 페이지, 테스트 자료에 넣지 않습니다.
