# SEO · GEO · AEO 설계안

> 대상: 운영 사이트 `https://zae-labeler.web.app` (Firebase Hosting, Spark 무료 요금제)
> 원칙: 무료, 브라우저 중심, 사용자 개인정보는 넣지 않음, 앱 동작·주소(`/#/...`)는 그대로.

## 0. 용어

| 약어 | 뜻 | 노리는 곳 |
|---|---|---|
| SEO | 검색 엔진 최적화 | Google·Bing·Naver 검색 결과 순위 |
| GEO | 생성형 엔진 최적화 | ChatGPT·Claude·Perplexity·Gemini 답변 안에서 **인용·추천**되기 |
| AEO | 답변 엔진 최적화 | 검색의 "AI 개요"·추천 스니펫·음성 비서가 **질문에 바로 답할 때** 우리 문장 쓰기 |

세 가지는 같은 재료를 씁니다: **크롤러가 JS 없이 읽을 수 있는 정확한 글 + 구조화 데이터**. 그래서 한 번 만들어 세 목적에 같이 씁니다.

## 1. 지금 상태 (진단)

| 항목 | 현재 | 문제 |
|---|---|---|
| HTML 본문 | `<script src="main.dart.js">` 하나 | Flutter가 캔버스에 그려서 **글자가 HTML에 없음**. AI 크롤러(GPTBot·ClaudeBot·PerplexityBot)는 대부분 JS를 안 돌리므로 **빈 페이지로 봄**. Google도 렌더링이 늦고 캔버스 글자는 못 읽음 |
| `<title>` | `zae-labeler` | 무엇을 하는 앱인지 없음 |
| description·OG·Twitter 카드 | 없음 | 검색 결과 요약·공유 미리보기 없음 |
| `<html lang>` | 없음 | 언어 판별 불가 |
| robots.txt·sitemap.xml | 없음 (모든 주소가 index.html로 돌아감) | 크롤러가 받는 robots.txt가 HTML |
| manifest.json | `"description": "A new Flutter project."`, 이름 `zae_labeler` | 템플릿 기본값 그대로 |
| 구조화 데이터(JSON-LD) | 없음 | 앱·FAQ로 인식 안 됨 |
| 중복 사이트 | `zae-labeler-dev.web.app`, `zae-park.github.io/zae-labeler`도 검색 노출 가능 | 운영과 같은 내용이 세 곳 → 순위 분산 |
| 다국어 | 앱은 6개 언어지만 크롤러가 볼 수 있는 언어별 주소 없음 | 일본·스페인·인도 검색에 안 잡힘 |

## 2. 전체 구조

```
https://zae-labeler.web.app/
├─ /                      ← 앱(그대로). index.html 안에 영어 소개 본문을 정적으로 넣음(앱이 뜨면 가려짐)
├─ /ko/ /ja/ /zh/ /es/ /hi/   ← 언어별 소개 페이지(정적 HTML, 가벼움) → "앱 열기" 버튼은 /?lang=ko
├─ /{lang}/features/<기능>/    ← 기능별 페이지: 이미지 분류, 바운딩 박스, 폴리곤, 키포인트, 세그멘테이션, 시계열 구간, 공동 작업, AI 초벌
├─ /{lang}/formats/<형식>/     ← 내보내기 형식: COCO, YOLO, Pascal VOC, CSV/JSON …
├─ /{lang}/faq/                ← 질문·답 모음 (AEO 핵심)
├─ /{lang}/compare/            ← 다른 도구와의 차이(사실만, 표)
├─ /robots.txt  /sitemap.xml  /llms.txt  /llms-full.txt
└─ /og/*.png                   ← 공유 미리보기 그림(언어별)
```

- 앱 라우트가 해시(`/#/labeling`)라서 `/ko/`, `/faq/` 같은 경로는 비어 있습니다. Firebase Hosting은 **실제 파일이 있으면 rewrite보다 먼저 내줌**. 설정 변경 없이 정적 페이지를 함께 둘 수 있습니다.
- 정적 페이지는 Flutter를 싣지 않으므로 매우 빠릅니다(LCP·Core Web Vitals 유리). 디자인은 앱과 같은 색·로고, CSS 한 파일.

### 생성 방식: `tool/gen_site.dart`

- 입력:
  - `site/content/<lang>/*.md`: 앞머리(front matter)에 title, description, faq 목록.
  - 앱 `lib/l10n/*.arb`의 기능 이름과 문구. 이미 번역된 것은 재사용.
- 출력: `build/web/` 아래에 정적 HTML, sitemap.xml, llms.txt를 생성.
- `flutter build web` 다음 단계로 배포 workflow에 한 줄 추가. 운영·dev 둘 다 같은 생성기를 쓰고, dev는 noindex로 출력.
- 검사 테스트:
  - 모든 언어에 같은 페이지가 있는지.
  - 깨진 내부 링크가 없는지.
  - title 60자·description 160자 이하인지.
  - JSON-LD가 올바른 JSON인지.

## 3. SEO (검색 엔진)

### 3-1. 기술 기반 (1단계, 작음)

- `index.template.html`:
  - `<html lang="en">`.
  - 제목 `ZAE Labeler — Free browser-based data labeling tool`.
  - meta description, canonical, `theme-color`.
  - OG·Twitter 카드(1200×630 그림).
  - `hreflang` 대체 링크 6개 + `x-default`.
- `<body>` 안 정적 소개:
  - h1, 한 줄 설명, 지원 라벨링 종류, "데이터는 기기 안에" 같은 핵심 사실 5~7줄, 언어별 페이지 링크.
  - Flutter가 첫 프레임을 그리면 숨김(`flutter-first-frame` 이벤트). 사람 눈에는 지금과 같고, 크롤러는 글을 읽습니다.
- `robots.txt`: 운영은 전체 허용 + sitemap 주소. AI 크롤러도 명시적으로 허용(아래 GEO).
- `sitemap.xml`: 정적 페이지 전부, 언어 대체 링크(`xhtml:link`) 포함. 배포 때 `lastmod` 자동.
- `manifest.json`: 이름 `ZAE Labeler`, 실제 설명, 테마 색을 앱 색(#4F46E5 계열)으로.
- 중복 막기:
  - `zae-labeler-dev.web.app`: `firebase.json`의 dev 타깃에 `X-Robots-Tag: noindex` 헤더를 넣고, robots.txt는 `Disallow: /`.
  - GitHub Pages(nightly): 헤더를 못 넣으므로 FLAVOR=development 빌드일 때 `<meta name="robots" content="noindex">`를 주입하고 canonical은 운영 주소로.

### 3-2. 콘텐츠 (2단계)

검색어를 기능·형식·상황으로 나눠 페이지 하나가 질문 하나에 답하게 합니다.

| 묶음 | 예시 검색어 | 페이지 |
|---|---|---|
| 도구 찾기 | free image labeling tool, 무료 라벨링 툴, アノテーションツール 無料 | 언어별 소개 |
| 기능 | bounding box annotation online, polygon annotation browser | /features/* |
| 형식 | export COCO json, YOLO format labeling | /formats/* |
| 상황 | 설치 없이, 오프라인, 개인정보(데이터 업로드 안 함), 팀 라벨링·일치도(kappa) | 소개·FAQ |
| 비교 | CVAT alternative, Label Studio alternative | /compare/ |

- 각 페이지 구성:
  - h1 = 질문형 또는 기능명.
  - 첫 문단에 40~60단어 요약 답.
  - 그다음 단계별 설명과 스크린샷(webp, `alt` 포함).
  - 마지막에 "앱 열기" 버튼.
- 스크린샷은 지금 쓰는 Playwright 스크립트로 언어별 자동 생성(앱 화면이 바뀌어도 다시 찍기 쉬움).
- 내부 링크: 소개 → 기능 → 형식 → FAQ 서로 연결.

### 3-3. 구조화 데이터 (JSON-LD)

| 페이지 | 스키마 |
|---|---|
| 소개 | `WebApplication`: name, applicationCategory=DeveloperApplication, operatingSystem=Web/Windows/macOS/Linux, offers price 0, inLanguage 6개, featureList. 여기에 `Organization`/`Person`(만든 이, GitHub 링크만) |
| FAQ | `FAQPage` |
| 기능·형식 | `HowTo`(Google 리치 결과는 끝났지만 AI가 단계 구조로 읽기 좋음) + `BreadcrumbList` |

- 사용자 수, 평점 같은 **검증 안 된 숫자는 넣지 않음**(구조화 데이터 정책 위반 위험).

## 4. GEO (생성형 AI 답변에 인용되기)

AI 검색은 "크롤러가 읽은 글 + 외부에서 얼마나 언급되는지"로 답을 만듭니다.

1. **AI 크롤러 허용**: robots.txt에 GPTBot, OAI-SearchBot, ChatGPT-User, ClaudeBot, Claude-SearchBot, PerplexityBot, Google-Extended, Applebot-Extended, Bingbot을 명시적으로 허용.
2. **`/llms.txt`**: 사이트 요약과 주요 페이지 목록(마크다운). **`/llms-full.txt`**: FAQ·기능 설명 전문을 한 파일로. 둘 다 생성기가 같은 원본에서 만듦.
3. **인용하기 좋은 문장**: 짧고 사실적인 문장으로 씁니다.
   - 예: "ZAE Labeler는 설치 없이 브라우저에서 쓰는 무료 데이터 라벨링 도구다. 데이터 파일은 서버로 올라가지 않고 기기 안에 남는다." 같은 "정의문"을 페이지마다 첫 줄에.
   - 숫자·목록·표(지원 형식, 라벨링 종류, 단축키)를 넣습니다.
   - 이름 표기는 늘 `ZAE Labeler`로 통일(앱 제목·manifest·README·OG 전부).
4. **사실 시트**: `/facts/` 한 페이지에 "무엇/누가/가격/플랫폼/지원 형식/개인정보 처리/라이선스/최신 버전"을 표로. 버전은 배포 때 pubspec에서 자동 갱신.
5. **외부 언급 (사용자 작업, 무료)**:
   - GitHub 저장소 About·topics(`data-labeling`, `annotation-tool`, `flutter`, `yolo`, `coco`).
   - README 첫 문단을 정의문으로.
   - awesome-data-labeling 같은 목록에 PR.
   - Product Hunt / Hacker News "Show HN"(선택).
   - AI는 GitHub·목록 사이트를 많이 참조합니다.
6. **Bing 등록이 중요**: ChatGPT 검색과 Copilot은 Bing 색인을 씁니다. Bing Webmaster Tools 등록과 IndexNow(배포 때 바뀐 주소 알림, 무료 API)를 씁니다.

## 5. AEO (질문에 바로 답하기)

- FAQ는 **실제 질문 문장**을 h2로, 바로 아래 1~2문장 답 + 자세히 링크.
  - 초안 질문 20개 예시:
    - 무료인가요?
    - 데이터가 서버로 올라가나요?
    - 설치해야 하나요?
    - 어떤 형식으로 내보내나요?
    - YOLO/COCO로 내보낼 수 있나요?
    - 여러 사람이 같이 라벨링할 수 있나요?
    - 일치도는 어떻게 재나요?
    - 오프라인에서 되나요?
    - 휴대폰에서 되나요?
    - AI로 초벌 라벨을 만들 수 있나요?
    - 동영상/시계열도 되나요?
    - 라벨을 다시 불러올 수 있나요?
    - 단축키는?
    - 몇 장까지 다룰 수 있나요?
    - 계정이 필요한가요?
    - 데이터 삭제는?
    - 지원 언어는?
    - 오픈소스인가요?
    - 바운딩 박스와 폴리곤 차이는?
    - 세그멘테이션 마스크 형식은?
- 답의 첫 문장은 주어를 포함한 완결 문장으로 씁니다. 잘려서 인용돼도 뜻이 통해야 합니다.
- `FAQPage` JSON-LD와 화면 글을 똑같이(불일치하면 무시당함).
- 앱 안의 사용법 안내(#250)와 FAQ 내용을 맞춰, 한쪽을 고치면 다른 쪽도 고치도록 테스트로 묶을지 검토.

## 6. 다국어

- 언어별 주소 `/ko/`, `/ja/`, `/zh/`, `/es/`, `/hi/`, 영어는 `/`(앱과 같은 index) + `/en/`.
- 각 페이지에 `hreflang` 6개 + `x-default`. sitemap에도 같은 대체 링크.
- "앱 열기" → `/?lang=ja`.
  - 앱에서 `lang` 쿼리를 읽어, 저장된 언어가 없을 때만 그 언어로 시작하는 작은 변경이 필요합니다.
- 번역: 이번처럼 제가 초안을 쓰고 arb와 같은 검사(빠진 문구·링크)를 둡니다. **원어민 검토는 권장**.
- Naver(한국): 서치어드바이저 등록, `/ko/`에 한국어 제목·설명. 웹마스터 도구는 무료.

## 7. 측정

- Google Search Console:
  - HTML 파일 인증. `web/google<코드>.html`을 저장소에 넣으면 되므로 무료이고 DNS가 필요 없습니다.
  - sitemap을 제출합니다.
- Bing Webmaster Tools(Search Console에서 가져오기 가능), Naver 서치어드바이저.
- GA4(이미 있음):
  - 유입 출처 중 `chatgpt.com`, `perplexity.ai`, `claude.ai`, `gemini.google.com`, `copilot.microsoft.com`을 "AI 유입"으로 묶어 봅니다.
  - 기존 일일 요약 워크플로에 한 줄 추가.
- 분기마다 확인할 질문 10개(예: "무료 바운딩 박스 라벨링 도구 추천")를 AI 검색에 물어 인용 여부를 기록합니다(수동).

## 8. 단계별 작업

| 단계 | 내용 | 크기 | 결과 |
|---|---|---|---|
| 1. 기술 기반 | index 메타·정적 소개 본문·OG 그림, robots, sitemap(소개만), manifest, JSON-LD(WebApplication), dev·GitHub Pages noindex | PR 1개, 작음 | 검색 결과 제목·설명 정상, 중복 제거 |
| 2. 정적 사이트 생성기 | `tool/gen_site.dart`, 언어별 소개 6개, 공통 CSS, `?lang=` 처리, 검사 테스트, 배포 workflow 연결 | PR 1개, 중간 | 언어별 색인 |
| 3. 콘텐츠 | 기능 8 + 형식 4 + FAQ 20문항 + 비교 + 사실 시트, 영어·한국어 먼저 → 4개 언어 | PR 2~3개 | 롱테일 검색·AI 답변 재료 |
| 4. GEO/AEO 마무리 | llms.txt·llms-full.txt, AI 크롤러 허용, IndexNow, FAQPage/HowTo 스키마 | PR 1개, 작음 | AI 인용 가능성 |
| 5. 등록·측정 (사용자 작업 포함) | Search Console·Bing·Naver 인증, GA4 AI 유입, README·GitHub topics | 설정 | 효과 확인 |

1~2단계만 해도 "빈 페이지"에서 벗어나고, 3단계 콘텐츠가 실제 유입을 만듭니다.

## 9. 정해 주셔야 할 것

1. **도메인**: 지금 `zae-labeler.web.app` 유지(무료)로 설계했습니다. 커스텀 도메인은 연 1~2만 원이 들지만 신뢰도·브랜드에 유리합니다. 나중에 바꿔도 canonical과 301로 옮길 수 있습니다.
2. **콘텐츠 언어 우선순위**: 영어·한국어 먼저, 나머지 4개 언어는 번역으로 따라가는 순서를 제안합니다.
3. **비교 페이지**: CVAT·Label Studio 등 다른 도구 이름을 써도 될지. 사실(가격·설치·데이터 위치)만 표로 비교합니다.
4. **GitHub Pages nightly**: noindex로 두기 vs 아예 끄기(dev 사이트가 이미 있음).

## 10. 지키는 것

- 앱 주소·동작은 바꾸지 않음(정적 페이지는 비어 있는 경로만 사용).
- 사용자 이름·이메일·프로젝트 이름 등 개인정보는 어떤 페이지·구조화 데이터에도 넣지 않음.
- 무료 범위: Firebase Hosting 정적 파일만 추가(Firestore 읽기 늘지 않음). 외부 유료 서비스 없음.
- 검증 안 된 숫자(사용자 수·평점)를 구조화 데이터에 넣지 않음.
