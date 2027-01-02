# ZAE Labeler

[![Open app](https://img.shields.io/badge/app-zae--labeler.web.app-4f46e5?logo=firebase&logoColor=white)](https://zae-labeler.web.app)
[![App users (30d)](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fzae-park%2Fzae-labeler%2Fbadges%2Fapp-users-30d.json&logo=googleanalytics&logoColor=white)](https://zae-labeler.web.app)
[![Version](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2Fzae-park%2Fzae-labeler%2Fmain%2Fzae_labeler%2Fpubspec.yaml&query=%24.version&label=version&prefix=v&color=4f46e5)](https://github.com/zae-park/zae-labeler/blob/main/zae_labeler/pubspec.yaml)
[![CI](https://img.shields.io/github/actions/workflow/status/zae-park/zae-labeler/dart.yml?branch=main&label=CI&logo=githubactions&logoColor=white)](https://github.com/zae-park/zae-labeler/actions/workflows/dart.yml)
[![Platforms](https://img.shields.io/badge/platform-Web%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-02569B?logo=flutter&logoColor=white)](https://zae-labeler.web.app)
[![License](https://img.shields.io/github/license/zae-park/zae-labeler)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/zae-park/zae-labeler?style=flat&logo=github)](https://github.com/zae-park/zae-labeler/stargazers)

**ZAE Labeler is a free, open-source data labeling tool that runs in your browser.** Label images, time series, text and JSON for machine-learning datasets — no installation, no account, and your data files never leave your device.

[**Open ZAE Labeler →**](https://zae-labeler.web.app) · [Features](https://zae-labeler.web.app/features/) · [Export formats](https://zae-labeler.web.app/formats/) · [FAQ](https://zae-labeler.web.app/faq/) · [Compare tools](https://zae-labeler.web.app/compare/) · [한국어](#한국어)

## What's new in v2

- **10 labeling types** (was 5): bounding boxes, polygons, keypoints, text spans and time-series ranges joined classification and segmentation. Segmentation now uses pixel masks with brush, flood fill and edge snapping.
- **Redesigned workflow:** step-by-step project setup, item search and filters, thumbnails, swipe navigation, dark mode and phone layouts.
- **AI that proposes, you decide:** the in-app assistant and PC agents suggest review actions, and nothing is saved until you press *Run*.
- **Teams and review**, 13 export formats, and 6 languages.
- **v2.1: approval is what counts.** One stage for every item (empty, AI draft, labeled, submitted, needs fix, approved), submit and approve in shared projects, AI drafts that learn from your labels, and a picture of the whole flow in every guide.

<p align="center"><img src="zae_labeler/web/site-img/work-cycle-en.png" alt="From labeling to approval: empty, AI draft, labeled, review, approved. Needs fix goes back to labeled." width="640"></p>

Full notes: [v2.1.0 release notes](docs/release-notes/v2.1.0.md) ([v2.0.0](docs/release-notes/v2.0.0.md))

## Why ZAE Labeler

- **Free and open source** (MIT). No paid plan.
- **Nothing to install.** Works in any modern browser on desktop, tablet or phone. Desktop builds for Windows, macOS and Linux are on the [releases page](https://github.com/zae-park/zae-labeler/releases).
- **Your data stays with you.** Files are not uploaded to ZAE Labeler's servers. Signing in (Google or GitHub) is optional and only syncs projects and labels.
- **Team-ready.** Share a project by invite link, review labels, and measure agreement — without hosting a server.

## What you can label

| Labeling type | Typical use | Export formats |
| --- | --- | --- |
| [Image classification](https://zae-labeler.web.app/features/image-classification/) (one class, multiple tags, pairs) | Image classifiers, multi-label models, similarity | CSV, one-hot CSV, class folders, JSON Lines, Hugging Face, Label Studio |
| [Bounding boxes](https://zae-labeler.web.app/features/bounding-box/) | Object detection | [COCO](https://zae-labeler.web.app/formats/coco/), [YOLO](https://zae-labeler.web.app/formats/yolo/), [Pascal VOC](https://zae-labeler.web.app/formats/pascal-voc/), CSV, Hugging Face |
| [Polygons](https://zae-labeler.web.app/features/polygon/) | Instance segmentation | COCO, YOLO segmentation, CSV |
| [Keypoints](https://zae-labeler.web.app/features/keypoints/) | Pose estimation, landmarks | COCO keypoints, YOLO pose, CSV |
| [Segmentation masks](https://zae-labeler.web.app/features/segmentation/) (brush, flood fill, edge snapping) | Semantic segmentation | Mask PNG, COCO RLE |
| [Time-series ranges](https://zae-labeler.web.app/features/time-series/) (with zoom and pan) | Event and anomaly detection | [CSV, JSON Lines](https://zae-labeler.web.app/formats/csv-json/) |
| [Text spans](https://zae-labeler.web.app/features/text-spans/) | Named entities, PII | CoNLL (BIO), JSON Lines, Label Studio, Hugging Face |

Each mark can carry extra attributes and tags. Several export formats can be downloaded together as one ZIP, built in the browser.

## Data sources

Drag and drop files, connect a local folder (Chrome/Edge), Google Drive, Amazon S3, Google Cloud Storage or an S3-compatible NAS, or paste a list of file URLs. Existing labels and model predictions can be imported from COCO, YOLO, Pascal VOC, Label Studio, CSV, JSON or JSONL and appear as **AI suggestions** for review.

## Teams and quality

- Roles: editor, viewer and reviewer. Invite links expire after 7 days and can be revoked.
- Labels sync between members; conflicting edits are set aside for a reviewer to resolve.
- Blind double labeling and Cohen's kappa for single-choice classification.
- Items still in dispute can be left out of exports.

More: [Team labeling](https://zae-labeler.web.app/features/team-labeling/)

## AI pre-labeling

- **Bring your own key:** draft labels with your Anthropic API key. Files go from your device straight to Anthropic; the key stays in your browser.
- **Use your own agent:** a small local MCP helper (`zae_labeler/agent_bridge`) connects Claude Desktop, Claude Code, Cursor, VS Code or Codex to the open browser tab.

AI labels stay marked until a person approves them. More: [AI pre-labeling](https://zae-labeler.web.app/features/ai-pre-labeling/)

## Languages

English, 한국어, 日本語, 简体中文, Español, हिन्दी — the app follows your browser language and can be changed in Settings.

## For developers

ZAE Labeler is a Flutter app (web and desktop) using Riverpod. The app lives in [`zae_labeler/`](zae_labeler/).

```bash
cd zae_labeler
flutter pub get
flutter run -d chrome
```

```bash
flutter test
```

```bash
dart run tool/check_layers.dart
```

- Code structure and layer rules: [`zae_labeler/ARCHITECTURE.md`](zae_labeler/ARCHITECTURE.md)
- Static SEO pages (FAQ, features, formats, comparison in 6 languages) are generated from [`zae_labeler/site/`](zae_labeler/site/) by `tool/gen_site.dart`.
- Branches: work is merged into `dev` (auto-deployed to a preview site), then `main`, then `release` (production deploy and desktop builds).

Issues and pull requests are welcome.

## License

[MIT](LICENSE)

---

## 한국어

**ZAE Labeler는 브라우저에서 바로 쓰는 무료 오픈소스 데이터 라벨링 도구입니다.** 설치나 회원가입 없이 이미지, 시계열, 텍스트, JSON 데이터를 라벨링하고, 데이터 파일은 기기 밖으로 나가지 않습니다.

[**ZAE Labeler 열기 →**](https://zae-labeler.web.app/?lang=ko) · [소개](https://zae-labeler.web.app/ko/) · [기능](https://zae-labeler.web.app/ko/features/) · [내보내기 형식](https://zae-labeler.web.app/ko/formats/) · [자주 묻는 질문](https://zae-labeler.web.app/ko/faq/) · [도구 비교](https://zae-labeler.web.app/ko/compare/)

**v2에서 달라진 점:** 라벨링 종류가 5종에서 10종이 되었습니다(박스·폴리곤·키포인트·텍스트 구간·시계열 구간 추가, 세그멘테이션은 픽셀 브러시로). 화면도 단계형 프로젝트 만들기, 항목 찾기·필터, 다크 모드·휴대폰 화면으로 새로 짰습니다. AI는 제안만 하고, 사용자가 [실행]을 눌러야 저장합니다. 자세한 내용은 [출시 노트](docs/release-notes/v2.0.0.md)를 보세요.

<p align="center"><img src="zae_labeler/web/site-img/work-cycle-ko.png" alt="라벨링에서 승인까지: 빈칸, AI 초벌, 라벨 있음, 검수, 승인됨. 수정 필요는 다시 라벨 있음으로." width="640"></p>

**v2.1에서 달라진 점:** 라벨링은 검수자가 승인해야 끝난다는 기준으로 흐름을 다시 짰습니다. 모든 항목을 빈칸, AI 초벌, 라벨 있음, 제출됨, 수정 필요, 승인됨 중 하나로 보여 주고, 공동 작업에서는 제출하고 승인합니다. AI 초벌은 사람 라벨을 예시로 참고하고, 모든 사용법 첫 장에 전체 흐름 그림이 있습니다. 자세한 내용은 [v2.1.0 출시 노트](docs/release-notes/v2.1.0.md)를 보세요.

- **라벨링 종류:** 분류(하나만·여러 개·짝 비교), 바운딩 박스, 폴리곤, 키포인트, 세그멘테이션 마스크(브러시·채우기·엣지 따기), 시계열 구간(확대·이동), 텍스트 구간
- **내보내기:** COCO, YOLO(검출·세그·포즈), Pascal VOC, 마스크 PNG, CSV, 원-핫 CSV, JSON Lines, CoNLL, Label Studio, Hugging Face. 여러 형식을 ZIP 하나로 받습니다.
- **데이터:** 끌어 놓기, 로컬 폴더(Chrome·Edge), Google Drive, Amazon S3, Google Cloud Storage, S3 호환 NAS, 파일 URL 목록
- **공동 작업:** 초대 링크, 편집·보기·검수 역할, 불일치 정리, 블라인드 이중 라벨링과 Cohen's kappa
- **AI 초벌:** 내 Anthropic API 키, 또는 로컬 MCP 도우미로 Claude Desktop·Cursor·VS Code 같은 에이전트 연결. AI 라벨은 사람이 확인할 때까지 표시가 남습니다.
- **로그인은 선택:** Google·GitHub로 로그인하면 프로젝트와 라벨만 동기화됩니다.

개발 방법은 위 [For developers](#for-developers)를 보세요.
