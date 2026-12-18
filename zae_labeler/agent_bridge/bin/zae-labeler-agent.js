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

const VERSION = '1.0.0';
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
      'filter: "unlabeled" (default), "all", "needs_fix" (marked for fixing by a reviewer, with a note) or "ai_suggested".',
    inputSchema: {
      type: 'object',
      properties: {
        project_id: { type: 'string' },
        filter: { type: 'string', enum: ['unlabeled', 'all', 'needs_fix', 'ai_suggested'] },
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
    name: 'set_label',
    title: 'Set label',
    description: 'Save a label for one item. It is saved as an AI suggestion that a person reviews in zae-labeler. ' + LABEL_FORMATS,
    inputSchema: {
      type: 'object',
      properties: {
        project_id: { type: 'string' },
        item_id: { type: 'string' },
        label: { type: 'object', description: 'Mode-specific label object.' },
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
      },
      required: ['project_id', 'labels'],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: true },
  },
];

const INSTRUCTIONS =
  'These tools work on the zae-labeler data labeling app open in the user\'s browser. ' +
  'Typical flow: list_projects → get_project → list_items (filter "unlabeled") → for each item get_item, look at the image, then set_label. ' +
  'Labels you save are suggestions a person reviews; label carefully and skip items you are unsure about. ' +
  'If a tool says the browser tab is not connected, ask the user to open zae-labeler and turn on "Connect agent".';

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

/** 탭에서 도구를 실행하고 MCP CallToolResult를 돌려받습니다. */
async function callInTab(tool, args) {
  // 탭이 잠깐 끊겼을 수 있으니(다시 연결 중) 몇 초 기다립니다.
  if (!(await waitForTab(Number(process.env.ZAE_LABELER_TAB_WAIT_MS || 5000)))) {
    return {
      isError: true,
      content: [
        {
          type: 'text',
          text:
            'The zae-labeler browser tab is not connected. Ask the user to open zae-labeler in Chrome or Edge, ' +
            'click "Connect agent" and allow local network access, then try again.',
        },
      ],
    };
  }
  const id = crypto.randomUUID();
  return new Promise((resolve) => {
    const timer = setTimeout(() => {
      pending.delete(id);
      resolve({ isError: true, content: [{ type: 'text', text: 'The zae-labeler tab did not answer in time. Is the tab still open?' }] });
    }, TOOL_TIMEOUT_MS);
    pending.set(id, { resolve, timer });
    sendToTab('call', { id, tool, args: args || {}, client: clientName });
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
    res.end(JSON.stringify({ app: 'zae-labeler-agent', version: VERSION, client: clientName, connected: !!tab }));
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
        capabilities: { tools: { listChanged: false } },
        serverInfo: { name: 'zae-labeler', title: 'zae-labeler', version: VERSION },
        instructions: INSTRUCTIONS,
      });
    }
    case 'ping':
      return isRequest ? reply(id, {}) : undefined;
    case 'tools/list':
      return reply(id, { tools: TOOLS });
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

async function main() {
  let server;
  try {
    server = await listen(PORT_FIRST, PORT_COUNT);
  } catch (e) {
    log(`could not open a local port ${PORT_FIRST}-${PORT_FIRST + PORT_COUNT - 1}: ${e.message}`);
    process.exit(1);
  }
  log(`listening on http://127.0.0.1:${server.address().port} (v${VERSION})`);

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
