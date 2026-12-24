# 코드 구조

zae-labeler 앱(`lib/`)은 **기능별 폴더 + 계층** 구조입니다. 계층 규칙은 CI에서 `dart run tool/check_layers.dart`로 검사합니다.

## 계층

```
lib/
  main.dart                 실행 진입점 (Firebase 초기화 → app/)
  firebase_options.dart     FlutterFire가 만든 설정 (app/만 읽음)
  l10n/                     번역 (자동 생성)
  src/
    app/        앱 시작점·라우터·의존성 연결(Composition Root)
    features/   기능 (project, label, review, cloud, agent, ...)
    shared/ui/  공용 화면 요소: 테마, 공용 위젯, i18n 도우미
    infra/      플랫폼 구현(Adapter): 웹·데스크톱 저장소, 파일, 공유, 선택기
    core/       도메인: 모델, 규칙(core/logic), 기반 provider(core/di)
```

| 계층 | 불러올 수 있는 것 |
|---|---|
| `app` | 무엇이든 |
| `features/<기능>` | `core`, `infra`, `shared`, `l10n`, 같은 기능. 다른 기능은 그 기능의 공개 진입점만, `tool/layer_baseline.txt`에 있는 것만 |
| `shared` | `core`, `l10n` |
| `infra` | `core` |
| `core` | `core`만 (Flutter·외부 패키지는 괜찮음) |

아래 계층은 위 계층을 모릅니다. 위 계층의 설정이 필요하면 `app/bootstrap.dart`에서 provider를 override 해 넣습니다
(예: 드라이브 가져오기 설정 `driveConfigProvider`는 Firebase 설정으로 앱 시작 때 채움).

## 의존성 연결 (Riverpod)

| 파일 | 내용 |
|---|---|
| `core/di/providers.dart` | 기반 값: FirebaseAuth, SharedPreferences, 로케일, 저장소 변경 신호(`storageRevisionProvider`) |
| `infra/infra_providers.dart` | 플랫폼 구현: 저장소(`storageHelperProvider`), 파일 보관, 폴더 연결, 공유, 선택기 |
| `infra/repositories/repository_providers.dart` | 프로젝트·라벨 저장소(Repository). 두 저장소는 서로 모름 |
| `features/<기능>/application/*_di.dart` | 기능의 유스케이스 |
| `app/bootstrap.dart` | 런타임에만 만들 수 있는 것을 루트 `ProviderScope`에 override |

테스트에서는 `storageHelperProvider`(또는 `switchableStorageProvider`)만 override하면 하위 그래프가 따라옵니다.

## 라벨링 종류 (Strategy)

종류(`LabelingMode`)마다 다른 규칙은 종류별 객체에 모으고, 고르는 곳은 빠짐없는 `switch` 하나로 둡니다.
새 종류를 추가하면 아래 `switch`들이 컴파일 오류로 빈 곳을 알려 줍니다. `if (m is ...)` 사슬이나 `_ =>` 기본값으로 종류를 나누지 마세요.

| 규칙 | 위치 | 고르는 곳 |
|---|---|---|
| 도메인: 빈 라벨, 저장 형식 읽기, 완료·경고 판단, 클래스 개수, 개수 단위 | `core/modes/label_mode_spec.dart` | `labelModeSpecOf` (`mode.spec`) |
| 뷰모델 | `features/label/application/labeling_view_model_factory.dart` | `createLabelingViewModel` |
| 화면 | `features/label/presentation/labeling_mode_registry.dart` | `buildLabelingPage` |
| 에이전트·예측 결과 형식 ↔ 라벨 | `core/codec/agent_mode_codecs.dart` | `agentCodecOf` |
| 예측 결과 별칭 맞추기 | `features/review/domain/prediction_import.dart` | `_normalize` |
| API 키 자동 라벨링 지시·스키마 | `features/autolabel/data/claude_labeler.dart` | `_task`, `labelSchema` |
| 내보내기 | `features/label/application/export/label_exporter.dart` (`_filesFor`) | 형식(`ExportFormat`)별. 형식 묶음은 `export/formats/*.dart` |

`LabelModelFactory`·`LabelModelConverter`·`LabelValidator`·`classCountsOf`는 도메인 Strategy에 맡기는 얇은 진입점입니다.

## 기능 안 구조

```
features/<기능>/
  <기능>.dart     공개 진입점(Facade): 다른 기능이 쓸 이름만 export ... show
  presentation/   화면·위젯·대화상자
  application/    provider, 유스케이스, 뷰모델, 다른 기능과의 연결(Observer 훅)
  data/           저장소·서버·플랫폼 입출력(Firestore, 브릿지, 파일, API)
  domain/         순수 모델·규칙(Flutter·Riverpod 없이 테스트할 수 있는 것)
```

- 폴더 방향: `presentation` → `application` → `data` → `domain`. 아래 폴더는 위 폴더를 모릅니다(검사기가 확인).
- 필요 없는 폴더는 만들지 않습니다(예: `locale`은 `application/`만).
- **공개 진입점**: 다른 기능은 `features/<기능>/<기능>.dart`만 불러옵니다. 내부 파일을 직접 부르면 검사기가 실패합니다.
  밖에 새 이름이 필요하면 진입점의 `show` 목록에 추가하세요. 테스트는 내부 파일을 직접 불러도 됩니다.

## 기능 간 의존

화면(`presentation/` 폴더)을 뺀 코드(모델·로직·provider·유스케이스)는 기능 사이에 **순환이 없습니다**. 검사기가 순환을 찾으면 실패합니다.
아래 기능은 위 기능을 모릅니다(화면 밖 코드 기준).

```
autolabel · admin      자동 라벨링(API 키), 관리자
agent                  PC 에이전트(MCP) 연결
review                 검수·통계·예측 결과 가져오기
label                  라벨링 화면 상태, 내보내기
cloud                  클라우드 동기화(sync) + 공동 작업(collab)
project                프로젝트 목록·편집
activity               작업 이력·진행 추이
auth · datasource · settings  로그인, 데이터 읽기·가져오기, 설정 값
```

- 화면은 다른 기능의 화면을 열 수 있습니다(목록 → 라벨링 → 검수). 화면끼리의 순환은 허용합니다.
- 아래 기능이 위 기능에게 일을 시켜야 하면 **Observer**로 뒤집습니다. 예: 로그아웃할 때 할 일은 auth가
  `SessionHook`(`features/auth/application/session_hooks.dart`)으로 정하고, cloud·autolabel이 구현해
  `app/session_hooks.dart`에서 등록합니다.
- 여러 기능이 같이 쓰는 순수 계산·형식은 `core`로 내립니다. 예: 진행 요약 `core/logic/labeling_summary.dart`,
  밖에서 들어오는 라벨 형식 `core/codec/`.

`tool/layer_baseline.txt`는 지금 있는 기능 간 의존 목록입니다(화면 포함).

- 새 의존을 더하지 마세요. 꼭 필요하면 위 순서를 지키는 방향으로만 목록에 추가하고 PR에 이유를 적습니다.
- 의존이 없어지면 검사기가 "지워도 되는 의존"으로 알려 줍니다. 목록에서 지우세요.

## 리팩토링 계획

| 단계 | 내용 | 상태 |
|---|---|---|
| 0 | 계층 검사기 + 이 문서 | 완료 |
| 1 | 뼈대 정리: `app`·`shared`·`infra`·`core` 분리, 의존성 연결 나누기 | 완료 |
| 2 | 라벨링 종류 Strategy: 종류별 검증·MCP 변환·내보내기·예측 가져오기·통계를 종류별 객체로 모으기 (위 "라벨링 종류") | 완료 |
| 3 | 큰 파일 나누기: 프로젝트 설정·검수·에이전트 연결 화면, 내보내기, 라벨링 기본 화면 (모두 620줄 이하) | 완료 |
| 4 | 기능 간 순환 끊기: 저장소를 infra로, 로그아웃 처리는 Observer(`SessionHook`), 공동 작업·동기화를 `cloud` 하나로, 공용 계산·형식은 core로. 화면 밖 순환 0, 기능 간 의존 56 → 48 | 완료 |
| 4.5 | 기능 공개 진입점(Facade) 13개, `project_providers` 나누기, 분석 경고 48 → 2(남은 2개는 자동 생성 번역), CI에서 경고가 있으면 실패 | 완료 |
| 5 | 기능 폴더 이름 통일: `domain` · `data` · `application` · `presentation`, 기능 안 폴더 방향 검사, `data` 기능 → `datasource` | 완료 |
