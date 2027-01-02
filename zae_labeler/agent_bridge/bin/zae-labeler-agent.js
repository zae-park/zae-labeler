#!/usr/bin/env node
// zae-labeler agent bridge
//
// 에이전트 앱(Claude Desktop, Cursor, VS Code, Claude Code, Codex …)이 MCP 서버로 실행하는 작은 연결 도우미입니다.
//
//   에이전트 앱 ──stdio(MCP)──▶ 이 프로그램 ◀──http://127.0.0.1(밖으로 나가는 연결)── 브라우저의 zae-labeler 탭
//
// - 브라우저 탭은 접속을 받을 수 없으므로, 탭이 이 프로그램의 로컬 주소로 먼저 연결해(SSE) 요청을 기다립니다.
// - 도구 정의는 여기에 있고, 실제 실행(프로젝트·이미지 읽기, 라벨 저장)은 탭이 합니다. 데이터는 이 프로그램에 남지 않습니다.
// - 허용한 출처(zae-labeler 웹 주소)에서 온 브라우저 연결만 받습니다.
//
// 의존성 없음(Node 18+).
'use strict';

const http = require('node:http');
const crypto = require('node:crypto');
const readline = require('node:readline');

const VERSION = '2.1.0';
/** 이 브릿지가 할 수 있는 일(탭이 보고 버튼을 보여 줌) */
const FEATURES = ['relay', 'setup', 'remove'];
const PORT_FIRST = Number(process.env.ZAE_LABELER_PORT || 47821);
const PORT_COUNT = 10;
const TOOL_TIMEOUT_MS = Number(process.env.ZAE_LABELER_TIMEOUT_MS || 120000);
const SUPPORTED_PROTOCOLS = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];

const DEFAULT_ORIGINS = [
  'https://zae-labeler.web.app',
  'https://zae-labeler.firebaseapp.com',
  'https://zae-labeler-dev.web.app',
  'https://zae-labeler-dev.firebaseapp.com',
  'https://zae-park.github.io',
];
const EXTRA_ORIGINS = (process.env.ZAE_LABELER_ORIGINS || '')
  .split(',')
  .map((s) => s.trim())
  .filter(Boolean);

/** 허용한 웹 출처 또는 로컬 개발 서버(http://localhost:*, http://127.0.0.1:*)인지. */
function isAllowedOrigin(origin) {
  if (!origin) return false;
  if (DEFAULT_ORIGINS.includes(origin) || EXTRA_ORIGINS.includes(origin)) return true;
  return /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

function log(...args) {
  // stdout은 MCP 전용이므로 진단 메시지는 stderr로만 씁니다.
  process.stderr.write(`[zae-labeler-agent] ${args.join(' ')}\n`);
}

// ─────────────────────────────────────────────────────────────────────────────
// 도구 정의 (실행은 브라우저 탭)
// ─────────────────────────────────────────────────────────────────────────────

const LABEL_FORMATS =
  'Label format depends on the project mode (see get_project): ' +
  'singleClassification {"class": "<one class>"}; ' +
  'multiClassification {"classes": ["<class>", ...]}; ' +
  'crossClassification {"relation": "<one class>"} (item_id is a pair id); ' +
  'boundingBox {"boxes": [{"class": "<class>", "x": 0.1, "y": 0.2, "w": 0.3, "h": 0.4}]} with x, y = top-left corner and w, h = size, all as fractions (0-1) of the image width/height. ' +
  'polygon {"polygons": [{"class": "<class>", "points": [[0.1, 0.2], [0.4, 0.2], [0.3, 0.6]]}]} with at least 3 [x, y] points per polygon, as fractions of the image width/height. ' +
  'keypoint {"instances": [{"points": [{"name": "<keypoint name>", "x": 0.5, "y": 0.3, "visible": true}]}]} with one instance per object; the project classes are the keypoint names; leave out points you cannot place. ' +
  'textSpan {"spans": [{"class": "<class>", "text": "<exact words from the document>", "occurrence": 1}]} with "text" copied exactly from the document and "occurrence" = which appearance of those words (1 = first); character offsets "start"/"end" (end exclusive) may be given instead of "text". ' +
  'Classes must be from the project class list. Segmentation projects cannot be labeled through this tool yet.';

const TOOLS = [
  {
    name: 'list_projects',
    title: 'List projects',
    description: 'List the labeling projects open in the zae-labeler browser tab, with mode, classes and progress.',
    inputSchema: { type: 'object', properties: {}, additionalProperties: false },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'get_project',
    title: 'Get project',
    description: 'Get one project: labeling mode, class list, item count, progress and how to write labels for it.',
    inputSchema: {
      type: 'object',
      properties: { project_id: { type: 'string' } },
      required: ['project_id'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'list_items',
    title: 'List items',
    description:
      'List items (data files; pairs for cross classification) of a project with their current label and review state. ' +
      'filter: "unlabeled" (default), "all", "labeled_with_problems", "not_reviewed" (labeled, no review mark yet), "approved", ' +
      '"needs_fix" (marked for fixing by a reviewer, with a note), "ai_suggested" (AI labels waiting for review), ' +
      '"corrected" (AI labels a person corrected — compare them with what you would have labeled to avoid repeating mistakes) ' +
      '"disputed" (team projects: members labeled the item differently and a reviewer has not settled it) ' +
      'or "submitted" (team projects: a member submitted the label for review and no one has approved it yet). ' +
      'class: only items that use this class.',
    inputSchema: {
      type: 'object',
      properties: {
        project_id: { type: 'string' },
        filter: {
          type: 'string',
          enum: ['unlabeled', 'all', 'labeled_with_problems', 'not_reviewed', 'approved', 'needs_fix', 'ai_suggested', 'corrected', 'disputed', 'submitted'],
        },
        class: { type: 'string', description: 'Only items with this class (one of the project classes).' },
        offset: { type: 'integer', minimum: 0 },
        limit: { type: 'integer', minimum: 1, maximum: 200 },
      },
      required: ['project_id'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'get_item',
    title: 'Get item',
    description:
      'Get one item to label: its image (downscaled for viewing; box coordinates are still fractions of the image), ' +
      'file name, current label and reviewer note. For cross classification both images of the pair are returned.',
    inputSchema: {
      type: 'object',
      properties: { project_id: { type: 'string' }, item_id: { type: 'string' } },
      required: ['project_id', 'item_id'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'project_status',
    title: 'Project status',
    description:
      'Answer "where does this project stand?": progress, review state, how many items each class has (with unused and rare classes), ' +
      'AI draft acceptance, team disputes, changes in the last 7 days, and a list of next_steps. Read only.',
    inputSchema: {
      type: 'object',
      properties: { project_id: { type: 'string' } },
      required: ['project_id'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'get_quality',
    title: 'Team quality',
    description:
      'Quality numbers for a shared (team) project: per member labels, approval rate, needs-fix count, reviews given, disputes and agreement, ' +
      'assigned items done, plus double-labeling agreement and Cohen\'s kappa with how to read them. Read only.',
    inputSchema: {
      type: 'object',
      properties: { project_id: { type: 'string' } },
      required: ['project_id'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'recent_activity',
    title: 'Recent activity',
    description:
      'What changed recently in a project (history kept on this device): totals by day, by person and by kind of change, and the latest changes. Read only.',
    inputSchema: {
      type: 'object',
      properties: { project_id: { type: 'string' }, days: { type: 'integer', minimum: 1, maximum: 31, description: 'How many days back (default 7).' } },
      required: ['project_id'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'how_to',
    title: 'How to use zae-labeler',
    description:
      'Search the zae-labeler user guide (FAQ, labeling modes, team labeling, export formats) for how to do something in the app. ' +
      'Returns the best matching paragraphs with a link. Use it before explaining app features, instead of guessing. Read only.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'The question in a few words, e.g. "export YOLO" or "invite teammates".' },
        lang: { type: 'string', description: 'Guide language: en, ko, ja, zh, es or hi (default en).' },
        limit: { type: 'integer', minimum: 1, maximum: 5 },
      },
      required: ['query'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
  {
    name: 'set_label',
    title: 'Set label',
    description:
      'Save a label for one item. It is saved as an AI suggestion that a person reviews in zae-labeler. ' +
      'Labels a person made or corrected are kept unless overwrite is true; approved labels are never changed. ' +
      LABEL_FORMATS,
    inputSchema: {
      type: 'object',
      properties: {
        project_id: { type: 'string' },
        item_id: { type: 'string' },
        label: { type: 'object', description: 'Mode-specific label object.' },
        overwrite: { type: 'boolean', description: 'Replace a label a person made or corrected. Only when the user asked for it.' },
      },
      required: ['project_id', 'item_id', 'label'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: true },
  },
  {
    name: 'set_labels',
    title: 'Set labels (batch)',
    description: 'Save labels for many items at once (up to 200). Same label format as set_label. Returns which items failed and why.',
    inputSchema: {
      type: 'object',
      properties: {
        project_id: { type: 'string' },
        labels: {
          type: 'array',
          maxItems: 200,
          items: {
            type: 'object',
            properties: { item_id: { type: 'string' }, label: { type: 'object' } },
            required: ['item_id', 'label'],
            additionalProperties: false,
          },
        },
        overwrite: { type: 'boolean', description: 'Replace labels a person made or corrected. Only when the user asked for it.' },
      },
      required: ['project_id', 'labels'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: true },
  },
  {
    name: 'propose_action',
    title: 'Propose an action',
    description:
      'Suggest a change for the user to confirm in zae-labeler. The app shows a card and nothing changes until the user presses Run; ' +
      'check the result with proposal_status. kind: approve (mark labeled items as checked), needs_fix (send items back with a note), ' +
      'clear_mark (remove review marks), open_item (open one item on the labeling screen), request_feature (the app cannot do what the user wants: ' +
      'put a short feature request for the developer in note; the user reviews and sends it). item_ids come from list_items; never invent ids. ' +
      'Use set_labels to save labels; use this for review decisions you should not make on your own.',
    inputSchema: {
      type: 'object',
      properties: {
        project_id: { type: 'string' },
        kind: { type: 'string', enum: ['approve', 'needs_fix', 'clear_mark', 'open_item', 'request_feature'] },
        item_ids: { type: 'array', items: { type: 'string' }, maxItems: 200 },
        note: { type: 'string', description: "needs_fix: what to fix. request_feature: the request. In the user's language." },
        reason: { type: 'string', description: "One short line, in the user's language, shown on the card." },
      },
      required: ['project_id', 'kind', 'reason'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: false },
  },
  {
    name: 'proposal_status',
    title: 'Proposal status',
    description: 'Whether the user ran, declined or has not yet answered proposals made with propose_action.',
    inputSchema: {
      type: 'object',
      properties: { proposal_ids: { type: 'array', items: { type: 'number' } } },
      required: ['proposal_ids'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true },
  },
];

const INSTRUCTIONS =
  'These tools work on the zae-labeler data labeling app open in the user\'s browser. ' +
  'Typical flow: list_projects → get_project → list_items (filter "unlabeled") → for each item get_item, look at the image, then save with set_labels in small batches. ' +
  'Use only the project\'s classes, skip items you are unsure about instead of guessing, and never change labels a person approved. ' +
  'Labels you save are AI suggestions a person reviews. When done, report how many you saved and skipped (and why). ' +
  'The "label_project" and "fix_flagged" prompts contain the full workflow. ' +
  'To answer questions about a project (progress, what to do next, class balance, team quality, recent work) use project_status, get_quality and recent_activity; ' +
  'the "project_status" and "review_disputes" prompts show how. These read only and never change labels. ' +
  'For questions about how to use the app (export formats, team labeling, data storage, labeling modes) search the guide with how_to. ' +
  'To approve, send back or clear review marks, open an item for the user, or file a feature request, use propose_action: the user confirms on a card in the app; never say it is done before proposal_status says so. ' +
  'If a tool says the browser tab is not connected, ask the user to open zae-labeler and turn on "Connect this tab" on the "Connect an AI agent" page.';

// ─────────────────────────────────────────────────────────────────────────────
// 작업 지침: MCP 프롬프트와 Claude Code 스킬(SKILL.md)이 같은 글을 씁니다.
// ─────────────────────────────────────────────────────────────────────────────

const SKILL_NAME = 'zae-labeler';
const SKILL_DESCRIPTION =
  'Label data in the zae-labeler web app and answer questions about its projects through its MCP tools ' +
  '(list_projects, get_project, list_items, get_item, project_status, get_quality, recent_activity, how_to, set_label, set_labels, propose_action, proposal_status). ' +
  'Use when the user asks to label, annotate, pre-label or fix labels in zae-labeler, or asks about a project\'s progress, quality or next steps.';

const GUIDE = `# Labeling data in zae-labeler

zae-labeler is a data labeling app that runs in the user's browser. The zae-labeler MCP tools read projects and images from that browser tab and save labels into it. Every label you save is marked "AI suggestion" and a person reviews it, so aim for labels a careful person would accept, and leave out the ones you cannot decide.

## Before you start

1. Call \`list_projects\`. If the tab is not connected, ask the user to open zae-labeler and turn on "Connect this tab" on the "Connect an AI agent" page, then try again.
2. Pick the project. If the user did not say which one, or how many items to label, ask once; otherwise label every unlabeled item.
3. Call \`get_project\` and read the labeling mode, the class list and the label format. Class names are the only allowed values; read them literally and do not invent new ones.

## Workflow

1. \`list_items\` with \`filter: "unlabeled"\` and \`limit: 20\`.
2. For each item, \`get_item\` and look at the image (or text). Decide the label using the rules below.
3. Save with \`set_labels\` every 10-20 items so progress is kept if something stops. Check the "failed" list in the result and fix or skip those items.
4. Repeat with the next page until the requested number is done or nothing is left. Items you saved are no longer "unlabeled", so start again from offset 0 unless you skipped some.

## Rules

- Use only the project's classes. If an item fits none of them, or you are unsure between two, skip it and note why.
- Never change an item whose review state is "approved"; a person already confirmed it (the tool refuses anyway).
- Do not overwrite an existing label unless the user asked you to, or the item is flagged "needs_fix". Labels a person made or corrected are refused unless you pass \`"overwrite": true\`; only do that when the user asked.
- Be consistent: the same kind of object gets the same class every time.
- Coordinates are fractions (0-1) of the image width and height, measured from the top-left corner, even though the image you see may be downscaled.

## By labeling mode

- singleClassification: exactly one class per item.
- multiClassification: every class that applies, at least one.
- crossClassification: the item is a pair of files; choose the class that describes how the two relate.
- boundingBox: one tight box per visible object of a listed class, including partly hidden ones; do not box background or objects of other classes. An image with nothing to box gets \`{"boxes": []}\`.
- polygon: trace the outline of each object with enough points to follow its shape (usually 6-30), in order around the edge, without crossing lines.
- keypoint: the classes are point names. Make one instance per object; leave out points you cannot place, and set \`"visible": false\` for a point that is hidden but whose position you can infer.
- textSpan: the item is a text document. Tag every mention that belongs to a class; copy each mention's words exactly from the text (same spelling, spacing and case). If the same words appear more than once, say which one with \`"occurrence"\` (1 = first). Do not tag overlapping spans; a document with nothing to tag gets \`{"spans": []}\`.
- Segmentation projects cannot be labeled through these tools; tell the user.

## Learning from corrections

If \`get_project\` shows \`ai_drafts.corrected_by_person\` above 0, first call \`list_items\` with \`filter: "corrected"\`. Those are AI labels a person changed; the \`label\` field is the corrected version. Look at a few of them, notice what was changed (a class you confused, boxes too loose, missed objects) and avoid the same mistakes in the labels you save next.

## Fixing flagged items

\`list_items\` with \`filter: "needs_fix"\` returns items a reviewer sent back, with a note. Read the note, look at the item again, and save a corrected label. If the note asks for something the classes cannot express, skip the item and report it.

## Answering questions about a project

When the user asks how a project is going, what to do next, which classes are short, how the team is doing or what changed, answer from the tools instead of guessing. These tools only read; do not save labels while answering unless the user asks.

- \`project_status\`: progress, review state, items per class (\`unused_classes\`, \`rare_classes\`), AI draft acceptance, team disputes, changes in the last 7 days and \`next_steps\`.
- \`get_quality\` (team projects): per member labels, approval rate, disputes and agreement; double-labeling agreement and Cohen's kappa.
- \`recent_activity\`: changes by day, person and kind.
- \`how_to\`: search the app's user guide (FAQ, labeling modes, team labeling, export formats). Use it for "how do I…" questions and link the page it returns.
- \`list_items\` with a \`filter\` (for example \`"disputed"\`, \`"needs_fix"\`, \`"not_reviewed"\`) and/or \`class\` to list the items behind a number.

Answer in the user's language. Lead with the answer in one or two sentences, then the few numbers that support it, then up to three concrete next steps (which filter to open, which class needs more examples). Explain numbers in plain words: say "3 of 4 checks agreed" rather than only "0.75", and explain kappa with its meaning. Use member names as the tools give them and do not guess who someone is.

## Proposing review decisions

You save labels yourself, but review decisions belong to a person. To mark items as approved, send them back as "needs fix" with a note, clear review marks, open an item on the user's screen, or file a feature request for something the app cannot do, call \`propose_action\`. zae-labeler shows a card and nothing changes until the user presses Run. Tell the user in one line what the card will do, then check \`proposal_status\` before saying it is done. Only propose approving items you have reason to trust, and say so if unsure. Never put personal data in a feature request.

## Reviewing disputes

\`list_items\` with \`filter: "disputed"\` returns team items that members labeled differently. For each one, \`get_item\` and look at the data, then say which label you think is right and why in one line. Do not save labels for disputed items yourself: a reviewer settles them in the app ("Review & stats" page). Group items with the same kind of disagreement and suggest a rule that would prevent it (for example a clearer class description).

## When you finish

Tell the user how many labels you saved, how many items you skipped and why (group similar reasons), and any classes that seemed ambiguous. Suggest reviewing the AI suggestions on the project's "Review & stats" page in zae-labeler.
`;

function skillMarkdown() {
  return `---\nname: ${SKILL_NAME}\ndescription: ${SKILL_DESCRIPTION}\n---\n\n${GUIDE}`;
}

const PROMPTS = [
  {
    name: 'label_project',
    title: 'Label a project',
    description: 'Label the unlabeled items of a zae-labeler project, following the labeling guide.',
    arguments: [
      { name: 'project', description: 'Project name or id (leave empty to choose from the list)', required: false },
      { name: 'count', description: 'How many items to label (leave empty for all unlabeled items)', required: false },
    ],
  },
  {
    name: 'fix_flagged',
    title: 'Fix flagged labels',
    description: 'Correct the items a reviewer marked "needs fix", using their notes.',
    arguments: [{ name: 'project', description: 'Project name or id (leave empty to choose from the list)', required: false }],
  },
  {
    name: 'project_status',
    title: 'Project status and next steps',
    description: 'Summarize where a zae-labeler project stands and what to do next (read only).',
    arguments: [{ name: 'project', description: 'Project name or id (leave empty to choose from the list)', required: false }],
  },
  {
    name: 'review_disputes',
    title: 'Review disputes',
    description: 'Go through team items with conflicting labels and items sent back for fixing, and suggest how to settle each (read only).',
    arguments: [{ name: 'project', description: 'Project name or id (leave empty to choose from the list)', required: false }],
  },
];

function promptMessages(name, args) {
  args = args || {};
  const project = typeof args.project === 'string' && args.project.trim() ? `the project "${args.project.trim()}"` : 'a project (ask me which one if it is not obvious)';
  const count = Number.parseInt(args.count, 10);
  const tasks = {
    fix_flagged: `Fix the items a reviewer marked "needs_fix" in ${project}, using each reviewer note.`,
    project_status:
      `Tell me where ${project} stands: call project_status (and get_quality if it is a team project, recent_activity if I ask about recent work). ` +
      'Start with a one-sentence answer, then the key numbers, then up to three next steps. Do not change any labels.',
    review_disputes:
      `Help me review ${project}: list the items with filter "disputed" (team projects) and "needs_fix", look at each, and suggest which label is right and why. ` +
      'Group similar disagreements and suggest a rule that would prevent them. Do not save labels; I settle them in the app.',
  };
  const task = tasks[name] || `Label ${Number.isFinite(count) && count > 0 ? `up to ${count}` : 'all'} unlabeled items in ${project}.`;
  return [{ role: 'user', content: { type: 'text', text: `${task}\n\nFollow this guide:\n\n${GUIDE}` } }];
}

// ─────────────────────────────────────────────────────────────────────────────
// 브라우저 탭 연결 (SSE로 요청 보내기, POST로 응답 받기)
// ─────────────────────────────────────────────────────────────────────────────

let clientName = 'agent'; // MCP initialize의 clientInfo.name (탭에 "Claude 연결됨"처럼 보여 줌)
let tab = null; // { res, origin, connectedAt }
const pending = new Map(); // id → { resolve, timer }
const tabWaiters = new Set();

function setTab(next) {
  if (tab && tab.res !== next?.res) {
    try {
      // 예전 탭에 알려 다시 연결하려 하지 않게 합니다(두 탭이 서로 빼앗지 않도록).
      tab.res.write(`event: replaced\ndata: {}\n\n`);
      tab.res.end();
    } catch (_) {}
  }
  tab = next;
  if (tab) {
    for (const w of tabWaiters) w();
    tabWaiters.clear();
  }
}

function waitForTab(ms) {
  if (tab) return Promise.resolve(true);
  return new Promise((resolve) => {
    const done = () => {
      clearTimeout(timer);
      resolve(true);
    };
    const timer = setTimeout(() => {
      tabWaiters.delete(done);
      resolve(false);
    }, ms);
    tabWaiters.add(done);
  });
}

function sendToTab(event, data) {
  if (!tab) return false;
  tab.res.write(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`);
  return true;
}

let ownPort = 0;

/** 같은 PC의 다른 브릿지(다른 에이전트 앱이 띄운 것) 중 탭이 붙어 있는 포트. */
async function siblingWithTab() {
  for (let p = PORT_FIRST; p < PORT_FIRST + PORT_COUNT; p++) {
    if (p === ownPort) continue;
    const j = await localJson(p, 'GET', '/hello').catch(() => null);
    if (j && j.app === 'zae-labeler-agent' && j.connected && (j.features || []).includes('relay')) return p;
  }
  return 0;
}

/** 다른 브릿지에 로컬 요청(출처는 127.0.0.1). */
function localJson(port, method, p, body, timeoutMs = 1500) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, method, path: p, headers: { origin: 'http://127.0.0.1', 'content-type': 'application/json' } }, (res) => {
      let data = '';
      res.on('data', (c) => (data += c));
      res.on('end', () => {
        try {
          resolve(JSON.parse(data));
        } catch (e) {
          reject(e);
        }
      });
    });
    req.setTimeout(timeoutMs, () => req.destroy(new Error('timeout')));
    req.on('error', reject);
    if (body) req.write(JSON.stringify(body));
    req.end();
  });
}

/**
 * 탭에서 도구를 실행하고 MCP CallToolResult를 돌려받습니다.
 * 에이전트 앱을 여러 개 켜면 브릿지도 여러 개 뜨는데, 탭은 그중 하나에만 붙습니다.
 * 이 브릿지에 탭이 없으면 탭이 붙은 다른 브릿지에 대신 부탁합니다.
 */
async function callInTab(tool, args) {
  const deadline = Date.now() + Number(process.env.ZAE_LABELER_TAB_WAIT_MS || 5000);
  for (;;) {
    if (tab) return callInOwnTab(tool, args);
    const sibling = await siblingWithTab();
    if (sibling) {
      try {
        return await localJson(sibling, 'POST', '/relay', { tool, args: args || {}, client: clientName }, TOOL_TIMEOUT_MS + 5000);
      } catch (e) {
        log(`relay to ${sibling} failed: ${e.message}`);
      }
    }
    // 탭이 잠깐 끊겼을 수 있으니(다시 연결 중) 몇 초 기다립니다.
    const left = deadline - Date.now();
    if (left <= 0) break;
    await waitForTab(Math.min(left, 500));
  }
  return notConnected();
}

function notConnected() {
  return {
      isError: true,
      content: [
        {
          type: 'text',
          text:
            'The zae-labeler browser tab is not connected. Ask the user to open zae-labeler in Chrome or Edge, ' +
            'open "Connect an AI agent" (robot icon) so the tab connects, allow local network access if asked, then try again.',
      },
    ],
  };
}

function callInOwnTab(tool, args, client = clientName) {
  const id = crypto.randomUUID();
  return new Promise((resolve) => {
    const timer = setTimeout(() => {
      pending.delete(id);
      resolve({ isError: true, content: [{ type: 'text', text: 'The zae-labeler tab did not answer in time. Is the tab still open?' }] });
    }, TOOL_TIMEOUT_MS);
    pending.set(id, { resolve, timer });
    sendToTab('call', { id, tool, args: args || {}, client });
  });
}

function corsHeaders(origin) {
  return {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'content-type',
    'Access-Control-Allow-Private-Network': 'true',
    'Access-Control-Max-Age': '600',
    Vary: 'Origin',
  };
}

function readBody(req, limit = 64 * 1024 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (c) => {
      size += c.length;
      if (size > limit) {
        reject(new Error('body too large'));
        req.destroy();
      } else {
        chunks.push(c);
      }
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

function handleHttp(req, res) {
  const origin = req.headers.origin;
  const url = new URL(req.url, 'http://127.0.0.1');
  if (!isAllowedOrigin(origin)) {
    res.writeHead(403, { 'content-type': 'text/plain' });
    res.end('origin not allowed');
    return;
  }
  const cors = corsHeaders(origin);
  if (req.method === 'OPTIONS') {
    res.writeHead(204, cors);
    res.end();
    return;
  }
  if (req.method === 'GET' && url.pathname === '/hello') {
    res.writeHead(200, { ...cors, 'content-type': 'application/json' });
    res.end(JSON.stringify({ app: 'zae-labeler-agent', version: VERSION, client: clientName, connected: !!tab, features: FEATURES }));
    return;
  }
  if (req.method === 'GET' && url.pathname === '/events') {
    res.writeHead(200, {
      ...cors,
      'content-type': 'text/event-stream',
      'cache-control': 'no-cache',
      connection: 'keep-alive',
    });
    res.write(`event: hello\ndata: ${JSON.stringify({ client: clientName, version: VERSION })}\n\n`);
    const me = { res, origin, connectedAt: Date.now() };
    setTab(me); // 새 탭이 연결하면 예전 탭 연결은 닫습니다(한 번에 한 탭).
    log(`browser tab connected (${origin})`);
    const ping = setInterval(() => res.write(': ping\n\n'), 15000);
    req.on('close', () => {
      clearInterval(ping);
      if (tab === me) {
        tab = null;
        log('browser tab disconnected');
      }
    });
    return;
  }
  if (req.method === 'POST' && url.pathname === '/respond') {
    readBody(req)
      .then((text) => {
        const msg = JSON.parse(text);
        const p = pending.get(msg.id);
        if (p) {
          pending.delete(msg.id);
          clearTimeout(p.timer);
          p.resolve(msg.result || { isError: true, content: [{ type: 'text', text: String(msg.error || 'unknown error') }] });
        }
        res.writeHead(204, cors);
        res.end();
      })
      .catch((e) => {
        res.writeHead(400, { ...cors, 'content-type': 'text/plain' });
        res.end(String(e.message || e));
      });
    return;
  }
  if (req.method === 'POST' && url.pathname === '/relay') {
    // 다른 브릿지가 대신 부탁한 도구 호출(같은 PC에서만)
    if (!/^http:\/\/127\.0\.0\.1(:\d+)?$/.test(origin)) {
      res.writeHead(403, cors);
      res.end();
      return;
    }
    readBody(req)
      .then(async (text) => {
        const msg = JSON.parse(text);
        const result = tab ? await callInOwnTab(String(msg.tool), msg.args || {}, String(msg.client || 'agent')) : notConnected();
        res.writeHead(200, { ...cors, 'content-type': 'application/json' });
        res.end(JSON.stringify(result));
      })
      .catch((e) => {
        res.writeHead(400, { ...cors, 'content-type': 'text/plain' });
        res.end(String(e.message || e));
      });
    return;
  }
  if (req.method === 'POST' && url.pathname === '/setup') {
    // 웹의 "다른 앱에도 연결" 버튼: 이 PC의 다른 에이전트 앱에 등록(주소는 고정, 요청 내용은 쓰지 않음)
    const { setup, hasNpx } = require('./setup.js');
    let body;
    try {
      const node = hasNpx();
      body = { node, results: node ? setup({ installSkill }) : [] };
    } catch (e) {
      body = { node: true, results: [], error: String(e.message || e) };
    }
    res.writeHead(200, { ...cors, 'content-type': 'application/json' });
    res.end(JSON.stringify(body));
    return;
  }
  if (req.method === 'POST' && url.pathname === '/remove') {
    // 웹의 "연결 해제" 버튼: 이 PC의 에이전트 앱에서 zae-labeler 등록을 뺌(요청 내용은 쓰지 않음)
    const { remove } = require('./setup.js');
    let body;
    try {
      body = { results: remove() };
    } catch (e) {
      body = { results: [], error: String(e.message || e) };
    }
    res.writeHead(200, { ...cors, 'content-type': 'application/json' });
    res.end(JSON.stringify(body));
    return;
  }
  res.writeHead(404, cors);
  res.end();
}

function listen(port, attemptsLeft) {
  return new Promise((resolve, reject) => {
    const server = http.createServer(handleHttp);
    server.once('error', (e) => {
      if (e.code === 'EADDRINUSE' && attemptsLeft > 1) {
        resolve(listen(port + 1, attemptsLeft - 1));
      } else {
        reject(e);
      }
    });
    server.listen(port, '127.0.0.1', () => resolve(server));
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// MCP (stdio, 줄 단위 JSON-RPC 2.0)
// ─────────────────────────────────────────────────────────────────────────────

function reply(id, result) {
  process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, result }) + '\n');
}

function replyError(id, code, message) {
  process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, error: { code, message } }) + '\n');
}

async function handleRpc(msg) {
  const { id, method, params } = msg;
  const isRequest = id !== undefined && id !== null;
  switch (method) {
    case 'initialize': {
      const requested = params?.protocolVersion;
      const name = params?.clientInfo?.name;
      if (typeof name === 'string' && name) {
        clientName = name;
        sendToTab('client', { client: clientName });
      }
      return reply(id, {
        protocolVersion: SUPPORTED_PROTOCOLS.includes(requested) ? requested : SUPPORTED_PROTOCOLS[0],
        capabilities: { tools: { listChanged: false }, prompts: { listChanged: false } },
        serverInfo: { name: 'zae-labeler', title: 'zae-labeler', version: VERSION },
        instructions: INSTRUCTIONS,
      });
    }
    case 'ping':
      return isRequest ? reply(id, {}) : undefined;
    case 'tools/list':
      return reply(id, { tools: TOOLS });
    case 'prompts/list':
      return reply(id, { prompts: PROMPTS });
    case 'prompts/get': {
      const name = params?.name;
      const prompt = PROMPTS.find((p) => p.name === name);
      if (!prompt) return replyError(id, -32602, `Unknown prompt: ${name}`);
      return reply(id, { description: prompt.description, messages: promptMessages(name, params?.arguments) });
    }
    case 'tools/call': {
      const name = params?.name;
      if (!TOOLS.some((t) => t.name === name)) return replyError(id, -32602, `Unknown tool: ${name}`);
      const result = await callInTab(name, params?.arguments);
      return reply(id, result);
    }
    default:
      if (isRequest) return replyError(id, -32601, `Method not found: ${method}`);
      return undefined; // notifications/initialized 등은 무시
  }
}

/** SKILL.md를 [dir]에 씁니다. */
function installSkill(dir) {
  const fs = require('node:fs');
  const path = require('node:path');
  fs.mkdirSync(dir, { recursive: true });
  const file = path.join(dir, 'SKILL.md');
  fs.writeFileSync(file, skillMarkdown());
  return file;
}

/**
 * `--print-skill`: SKILL.md 내용을 출력, `--install-skill [폴더]`: Claude Code 스킬로 설치(기본 ~/.claude/skills/zae-labeler).
 * `--setup [패키지 주소]`: 이 PC의 에이전트 앱을 찾아 한 번에 등록. `--remove`: 등록을 모두 뺌(연결 해제).
 */
function runCli(argv) {
  if (argv[0] === '--remove') {
    const { remove, removeReport } = require('./setup.js');
    process.stdout.write(removeReport(remove()));
    return true;
  }
  if (argv[0] === '--setup') {
    const { setup, report } = require('./setup.js');
    process.stdout.write(report(setup({ packageUrl: argv[1], installSkill })));
    return true;
  }
  if (argv[0] === '--print-skill') {
    process.stdout.write(skillMarkdown());
    return true;
  }
  if (argv[0] === '--install-skill') {
    const fs = require('node:fs');
    const os = require('node:os');
    const path = require('node:path');
    const dir = argv[1] || path.join(os.homedir(), '.claude', 'skills', SKILL_NAME);
    fs.mkdirSync(dir, { recursive: true });
    const file = path.join(dir, 'SKILL.md');
    fs.writeFileSync(file, skillMarkdown());
    process.stdout.write(`Installed the zae-labeler skill: ${file}\n`);
    return true;
  }
  return false;
}

async function main() {
  if (runCli(process.argv.slice(2))) return;
  let server;
  try {
    server = await listen(PORT_FIRST, PORT_COUNT);
  } catch (e) {
    log(`could not open a local port ${PORT_FIRST}-${PORT_FIRST + PORT_COUNT - 1}: ${e.message}`);
    process.exit(1);
  }
  ownPort = server.address().port;
  log(`listening on http://127.0.0.1:${ownPort} (v${VERSION})`);

  const rl = readline.createInterface({ input: process.stdin });
  rl.on('line', (line) => {
    const text = line.trim();
    if (!text) return;
    let msg;
    try {
      msg = JSON.parse(text);
    } catch (_) {
      return replyError(null, -32700, 'Parse error');
    }
    handleRpc(msg).catch((e) => {
      if (msg.id !== undefined) replyError(msg.id, -32603, String(e.message || e));
    });
  });
  rl.on('close', () => {
    // 에이전트 앱이 끝나면 함께 끝납니다(탭에는 연결 끊김으로 보임).
    sendToTab('bye', {});
    server.close();
    process.exit(0);
  });
}

main();
