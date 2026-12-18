// 연결 도우미: MCP(stdio) ↔ 브라우저 탭(SSE + POST) 왕복, 허용 출처 검사.
'use strict';
const { test } = require('node:test');
const assert = require('node:assert');
const { spawn } = require('node:child_process');
const http = require('node:http');
const path = require('node:path');
const readline = require('node:readline');

const ORIGIN = 'https://zae-labeler.web.app';

function startBridge(port) {
  const child = spawn(process.execPath, [path.join(__dirname, '..', 'bin', 'zae-labeler-agent.js')], {
    env: { ...process.env, ZAE_LABELER_PORT: String(port), ZAE_LABELER_TAB_WAIT_MS: '300' },
    stdio: ['pipe', 'pipe', 'pipe'],
  });
  const waiting = new Map();
  readline.createInterface({ input: child.stdout }).on('line', (line) => {
    const msg = JSON.parse(line);
    waiting.get(msg.id)?.(msg);
    waiting.delete(msg.id);
  });
  let nextId = 1;
  const rpc = (method, params) =>
    new Promise((resolve) => {
      const id = nextId++;
      waiting.set(id, resolve);
      child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n');
    });
  const ready = new Promise((resolve) => child.stderr.on('data', (d) => String(d).includes('listening') && resolve()));
  return { child, rpc, ready };
}

function request(port, { method = 'GET', path: p, origin = ORIGIN, body }) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, method, path: p, headers: { origin, 'content-type': 'application/json' } }, (res) => {
      let data = '';
      res.on('data', (c) => (data += c));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body: data }));
    });
    req.on('error', reject);
    if (body) req.write(body);
    req.end();
  });
}

/** 가짜 탭: /events에서 요청을 받아 handler 결과를 /respond로 보냅니다. */
function connectTab(port, handler) {
  return new Promise((resolve) => {
    const req = http.request({ host: '127.0.0.1', port, path: '/events', headers: { origin: ORIGIN } }, (res) => {
      let buf = '';
      res.on('data', (chunk) => {
        buf += chunk;
        let i;
        while ((i = buf.indexOf('\n\n')) >= 0) {
          const block = buf.slice(0, i);
          buf = buf.slice(i + 2);
          const event = /^event: (.*)$/m.exec(block)?.[1];
          const data = /^data: (.*)$/m.exec(block)?.[1];
          if (event === 'hello') resolve(req);
          if (event === 'call') {
            const call = JSON.parse(data);
            const result = handler(call);
            request(port, { method: 'POST', path: '/respond', body: JSON.stringify({ id: call.id, result }) });
          }
        }
      });
    });
    req.end();
  });
}

test('MCP 초기화·도구 목록, 탭 없으면 안내 오류, 탭이 연결되면 왕복', async (t) => {
  const port = 48211;
  const b = startBridge(port);
  t.after(() => b.child.kill());
  await b.ready;

  const init = await b.rpc('initialize', { protocolVersion: '2025-06-18', clientInfo: { name: 'claude-ai' }, capabilities: {} });
  assert.equal(init.result.protocolVersion, '2025-06-18');
  assert.equal(init.result.serverInfo.name, 'zae-labeler');
  const list = await b.rpc('tools/list', {});
  assert.deepEqual(
    list.result.tools.map((x) => x.name),
    ['list_projects', 'get_project', 'list_items', 'get_item', 'set_label', 'set_labels'],
  );

  const offline = await b.rpc('tools/call', { name: 'list_projects', arguments: {} });
  assert.equal(offline.result.isError, true);
  assert.match(offline.result.content[0].text, /not connected/);

  const hello = await request(port, { path: '/hello' });
  assert.equal(JSON.parse(hello.body).client, 'claude-ai');

  const calls = [];
  const tab = await connectTab(port, (call) => {
    calls.push(call);
    return { content: [{ type: 'text', text: `ran ${call.tool} ${JSON.stringify(call.args)}` }] };
  });
  t.after(() => tab.destroy());
  const ok = await b.rpc('tools/call', { name: 'get_project', arguments: { project_id: 'p1' } });
  assert.equal(ok.result.content[0].text, 'ran get_project {"project_id":"p1"}');
  assert.equal(calls[0].client, 'claude-ai');

  const unknown = await b.rpc('tools/call', { name: 'rm_rf', arguments: {} });
  assert.equal(unknown.error.code, -32602);
  const missing = await b.rpc('resources/list', {});
  assert.equal(missing.error.code, -32601);
});

test('허용하지 않은 출처는 거절하고, 허용 출처에는 CORS·사설망 헤더를 준다', async (t) => {
  const port = 48221;
  const b = startBridge(port);
  t.after(() => b.child.kill());
  await b.ready;

  const evil = await request(port, { path: '/hello', origin: 'https://evil.example' });
  assert.equal(evil.status, 403);
  const none = await request(port, { path: '/hello', origin: '' });
  assert.equal(none.status, 403);

  const pre = await request(port, { method: 'OPTIONS', path: '/events' });
  assert.equal(pre.status, 204);
  assert.equal(pre.headers['access-control-allow-origin'], ORIGIN);
  assert.equal(pre.headers['access-control-allow-private-network'], 'true');

  const dev = await request(port, { path: '/hello', origin: 'http://localhost:5173' });
  assert.equal(dev.status, 200);
});

test('포트가 이미 쓰이면 다음 포트를 쓴다(여러 에이전트 앱 동시 실행)', async (t) => {
  const port = 48231;
  const a = startBridge(port);
  t.after(() => a.child.kill());
  await a.ready;
  const b = startBridge(port);
  t.after(() => b.child.kill());
  await b.ready;
  assert.equal((await request(port + 1, { path: '/hello' })).status, 200);
});

test('작업 지침: MCP 프롬프트 목록·내용, 모든 도구 이름을 다룸', async (t) => {
  const port = 48241;
  const b = startBridge(port);
  t.after(() => b.child.kill());
  await b.ready;

  const init = await b.rpc('initialize', { protocolVersion: '2025-06-18', clientInfo: { name: 'x' }, capabilities: {} });
  assert.ok(init.result.capabilities.prompts, 'prompts 기능을 알림');
  assert.match(init.result.instructions, /label_project/);

  const list = await b.rpc('prompts/list', {});
  assert.deepEqual(
    list.result.prompts.map((p) => p.name),
    ['label_project', 'fix_flagged'],
  );

  const got = await b.rpc('prompts/get', { name: 'label_project', arguments: { project: 'Pets', count: '30' } });
  const text = got.result.messages[0].content.text;
  assert.equal(got.result.messages[0].role, 'user');
  assert.match(text, /^Label up to 30 unlabeled items in the project "Pets"\./);
  for (const tool of ['list_projects', 'get_project', 'list_items', 'get_item', 'set_labels']) assert.ok(text.includes(tool), tool);
  for (const mode of ['singleClassification', 'multiClassification', 'crossClassification', 'boundingBox', 'polygon', 'keypoint']) assert.ok(text.includes(mode), mode);

  const all = await b.rpc('prompts/get', { name: 'label_project' });
  assert.match(all.result.messages[0].content.text, /^Label all unlabeled items in a project/);
  const fix = await b.rpc('prompts/get', { name: 'fix_flagged', arguments: { project: 'Pets' } });
  assert.match(fix.result.messages[0].content.text, /needs_fix/);
  const unknown = await b.rpc('prompts/get', { name: 'nope' });
  assert.equal(unknown.error.code, -32602);
});

test('스킬: 저장소의 SKILL.md가 최신이고, --install-skill로 폴더에 설치', () => {
  const fs = require('node:fs');
  const os = require('node:os');
  const { execFileSync } = require('node:child_process');
  const bin = path.join(__dirname, '..', 'bin', 'zae-labeler-agent.js');
  const printed = execFileSync(process.execPath, [bin, '--print-skill'], { encoding: 'utf8' });
  assert.match(printed, /^---\nname: zae-labeler\ndescription: .+\n---\n/);
  const checkedIn = fs.readFileSync(path.join(__dirname, '..', 'skill', 'zae-labeler', 'SKILL.md'), 'utf8');
  assert.equal(checkedIn, printed, 'skill/zae-labeler/SKILL.md를 --print-skill 출력으로 갱신하세요');

  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'zl-skill-'));
  const target = path.join(dir, 'skills', 'zae-labeler');
  const out = execFileSync(process.execPath, [bin, '--install-skill', target], { encoding: 'utf8' });
  assert.match(out, /Installed/);
  assert.equal(fs.readFileSync(path.join(target, 'SKILL.md'), 'utf8'), printed);
  fs.rmSync(dir, { recursive: true, force: true });
});
