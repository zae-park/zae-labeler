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
    ['list_projects', 'get_project', 'list_items', 'get_item', 'project_status', 'get_quality', 'recent_activity', 'how_to', 'set_label', 'set_labels', 'propose_action', 'proposal_status'],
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
    ['label_project', 'fix_flagged', 'project_status', 'review_disputes'],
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
  const status = (await b.rpc('prompts/get', { name: 'project_status', arguments: { project: 'Pets' } })).result.messages[0].content.text;
  assert.match(status, /^Tell me where the project "Pets" stands: call project_status/);
  assert.match(status, /Do not change any labels/);
  assert.ok(status.includes('## Answering questions about a project'));
  const disputes = (await b.rpc('prompts/get', { name: 'review_disputes' })).result.messages[0].content.text;
  assert.match(disputes, /filter "disputed"/);
  assert.match(disputes, /Do not save labels/);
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

test('자동 설정: 설치된 앱만 찾아 등록하고, 다시 돌리면 갱신하며 다른 설정은 그대로 둔다', () => {
  const fs = require('node:fs');
  const os = require('node:os');
  const { setup, upsertToml } = require('../bin/setup.js');
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'zl-setup-'));
  const env = { home, platform: 'linux' };
  // Claude 데스크톱(기존 설정 있음), Cursor(폴더만), Codex(다른 서버 있음) 설치. VS Code·Claude Code는 없음.
  fs.mkdirSync(path.join(home, '.config', 'Claude'), { recursive: true });
  fs.writeFileSync(path.join(home, '.config', 'Claude', 'claude_desktop_config.json'), JSON.stringify({ mcpServers: { other: { command: 'x' } }, theme: 'dark' }));
  fs.mkdirSync(path.join(home, '.cursor'));
  fs.mkdirSync(path.join(home, '.codex'));
  fs.writeFileSync(path.join(home, '.codex', 'config.toml'), 'model = "o4"\n\n[mcp_servers.other]\ncommand = "y"\n');

  const skills = [];
  const r1 = setup({ env, packageUrl: 'https://example.test/a.tgz', installSkill: (d) => skills.push(d) });
  const by = Object.fromEntries(r1.map((r) => [r.id, r.status]));
  assert.deepStrictEqual(by, { 'claude-desktop': 'added', 'claude-code': 'skipped', cursor: 'added', vscode: 'skipped', codex: 'added' });
  assert.deepStrictEqual(skills, [], 'Claude Code가 없으면 스킬도 설치하지 않음');

  const desktop = JSON.parse(fs.readFileSync(path.join(home, '.config', 'Claude', 'claude_desktop_config.json'), 'utf8'));
  assert.deepStrictEqual(desktop.mcpServers['zae-labeler'], { command: 'npx', args: ['-y', 'https://example.test/a.tgz'] });
  assert.deepStrictEqual(desktop.mcpServers.other, { command: 'x' });
  assert.strictEqual(desktop.theme, 'dark');
  assert.ok(fs.existsSync(path.join(home, '.config', 'Claude', 'claude_desktop_config.json.bak')));
  assert.ok(JSON.parse(fs.readFileSync(path.join(home, '.cursor', 'mcp.json'), 'utf8')).mcpServers['zae-labeler']);

  // VS Code·Claude Code를 설치하고 다시 돌림: 갱신 + 새로 추가, Codex 블록은 하나만
  fs.mkdirSync(path.join(home, '.config', 'Code', 'User'), { recursive: true });
  fs.mkdirSync(path.join(home, '.claude'));
  fs.writeFileSync(path.join(home, '.claude.json'), JSON.stringify({ projects: { a: 1 } }));
  const r2 = setup({ env, packageUrl: 'https://example.test/b.tgz', installSkill: (d) => skills.push(d) });
  const by2 = Object.fromEntries(r2.map((r) => [r.id, r.status]));
  assert.deepStrictEqual(by2, { 'claude-desktop': 'updated', 'claude-code': 'added', cursor: 'updated', vscode: 'added', codex: 'updated' });
  assert.deepStrictEqual(skills, [path.join(home, '.claude', 'skills', 'zae-labeler')]);
  const vscode = JSON.parse(fs.readFileSync(path.join(home, '.config', 'Code', 'User', 'mcp.json'), 'utf8'));
  assert.deepStrictEqual(vscode.servers['zae-labeler'], { type: 'stdio', command: 'npx', args: ['-y', 'https://example.test/b.tgz'] });
  const code = JSON.parse(fs.readFileSync(path.join(home, '.claude.json'), 'utf8'));
  assert.deepStrictEqual(code.projects, { a: 1 });
  assert.ok(code.mcpServers['zae-labeler']);
  const toml = fs.readFileSync(path.join(home, '.codex', 'config.toml'), 'utf8');
  assert.strictEqual(toml.match(/\[mcp_servers\.zae-labeler\]/g).length, 1);
  assert.match(toml, /args = \["-y", "https:\/\/example\.test\/b\.tgz"\]/);
  assert.match(toml, /\[mcp_servers\.other\]\ncommand = "y"/);
  assert.match(toml, /^model = "o4"/);

  // 블록이 가운데 있어도 뒤 표는 그대로
  const mid = upsertToml('[mcp_servers.zae-labeler]\ncommand = "old"\n\n[after]\nx = 1\n', ['-y', 'u']);
  assert.match(mid, /command = "npx"/);
  assert.match(mid, /\[after\]\nx = 1/);
  assert.doesNotMatch(mid, /old/);

  // 읽을 수 없는 JSON은 건드리지 않고 실패로 알림
  fs.writeFileSync(path.join(home, '.cursor', 'mcp.json'), '{ // comment\n}');
  const r3 = setup({ env });
  assert.strictEqual(r3.find((r) => r.id === 'cursor').status, 'failed');
  assert.strictEqual(fs.readFileSync(path.join(home, '.cursor', 'mcp.json'), 'utf8'), '{ // comment\n}');
  fs.rmSync(home, { recursive: true, force: true });
});

test('에이전트 앱이 여러 개면: 탭이 없는 브릿지는 탭이 붙은 브릿지에 대신 부탁한다', async (t) => {
  const port = 48241;
  const a = startBridge(port);
  t.after(() => a.child.kill());
  await a.ready;
  const b = startBridge(port); // 두 번째 앱(다음 포트)
  t.after(() => b.child.kill());
  await b.ready;
  await a.rpc('initialize', { protocolVersion: '2025-06-18', clientInfo: { name: 'claude-ai' }, capabilities: {} });
  await b.rpc('initialize', { protocolVersion: '2025-06-18', clientInfo: { name: 'cursor' }, capabilities: {} });

  const calls = [];
  const tab = await connectTab(port, (call) => {
    calls.push(call);
    return { content: [{ type: 'text', text: `ran ${call.tool}` }] };
  });
  t.after(() => tab.destroy());
  const hello = JSON.parse((await request(port, { path: '/hello' })).body);
  assert.deepStrictEqual(hello.features, ['relay', 'setup', 'remove']);

  const viaB = await b.rpc('tools/call', { name: 'list_projects', arguments: {} });
  assert.equal(viaB.result.content[0].text, 'ran list_projects');
  assert.equal(calls[0].client, 'cursor', '탭에는 실제로 부탁한 앱 이름이 간다');

  // 브라우저 출처에서는 대신 부탁하기를 쓸 수 없다
  const fromWeb = await request(port, { method: 'POST', path: '/relay', body: JSON.stringify({ tool: 'list_projects' }) });
  assert.equal(fromWeb.status, 403);
});

test('자동 설정: Claude 확장이 설치돼 있으면 설정 파일에 넣지 않고, 예전 항목은 지운다', () => {
  const fs = require('node:fs');
  const os = require('node:os');
  const { setup } = require('../bin/setup.js');
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'zl-ext-'));
  const env = { home, platform: 'linux' };
  const claude = path.join(home, '.config', 'Claude');
  fs.mkdirSync(path.join(claude, 'Claude Extensions', 'local.mcpb.zae-park.zae-labeler'), { recursive: true });
  fs.writeFileSync(path.join(claude, 'claude_desktop_config.json'), JSON.stringify({ mcpServers: { 'zae-labeler': { command: 'npx' }, other: { command: 'x' } } }));
  const r = setup({ env });
  assert.strictEqual(r.find((x) => x.id === 'claude-desktop').status, 'extension');
  const j = JSON.parse(fs.readFileSync(path.join(claude, 'claude_desktop_config.json'), 'utf8'));
  assert.deepStrictEqual(j.mcpServers, { other: { command: 'x' } });
  fs.rmSync(home, { recursive: true, force: true });
});

test('웹의 "다른 앱에도 연결": /setup이 이 PC의 앱에 등록하고 결과를 돌려준다', async (t) => {
  const fs = require('node:fs');
  const os = require('node:os');
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'zl-web-setup-'));
  t.after(() => fs.rmSync(home, { recursive: true, force: true }));
  fs.mkdirSync(path.join(home, '.cursor'));
  const port = 48251;
  const child = spawn(process.execPath, [path.join(__dirname, '..', 'bin', 'zae-labeler-agent.js')], {
    env: { ...process.env, HOME: home, USERPROFILE: home, XDG_CONFIG_HOME: path.join(home, '.config'), ZAE_LABELER_PORT: String(port) },
    stdio: ['pipe', 'pipe', 'pipe'],
  });
  t.after(() => child.kill());
  await new Promise((resolve) => child.stderr.on('data', (d) => String(d).includes('listening') && resolve()));
  const res = await request(port, { method: 'POST', path: '/setup' });
  assert.equal(res.status, 200);
  const body = JSON.parse(res.body);
  assert.equal(body.node, true);
  assert.equal(body.results.find((r) => r.id === 'cursor').status, 'added');
  assert.ok(fs.existsSync(path.join(home, '.cursor', 'mcp.json')));
  assert.equal((await request(port, { method: 'POST', path: '/setup', origin: 'https://evil.example' })).status, 403);
});

test('연결 해제: 등록한 앱에서 zae-labeler만 빼고 다른 설정은 그대로 둔다', () => {
  const fs = require('node:fs');
  const os = require('node:os');
  const { setup, remove, removeReport } = require('../bin/setup.js');
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'zl-remove-'));
  const env = { home, platform: 'linux' };
  fs.mkdirSync(path.join(home, '.config', 'Claude'), { recursive: true });
  fs.writeFileSync(path.join(home, '.config', 'Claude', 'claude_desktop_config.json'), JSON.stringify({ mcpServers: { other: { command: 'x' } }, theme: 'dark' }));
  fs.mkdirSync(path.join(home, '.claude'));
  fs.writeFileSync(path.join(home, '.claude.json'), JSON.stringify({ projects: { a: 1 } }));
  fs.mkdirSync(path.join(home, '.cursor'));
  fs.mkdirSync(path.join(home, '.codex'));
  fs.writeFileSync(path.join(home, '.codex', 'config.toml'), 'model = "o4"\n\n[mcp_servers.other]\ncommand = "y"\n');
  const skillDir = path.join(home, '.claude', 'skills', 'zae-labeler');
  setup({
    env,
    installSkill: (d) => {
      fs.mkdirSync(d, { recursive: true });
      fs.writeFileSync(path.join(d, 'SKILL.md'), 'x');
    },
  });
  assert.ok(fs.existsSync(skillDir));

  const r = remove({ env });
  const by = Object.fromEntries(r.map((x) => [x.id, x.status]));
  assert.deepStrictEqual(by, { 'claude-desktop': 'removed', 'claude-code': 'removed', cursor: 'removed', vscode: 'skipped', codex: 'removed' });
  const desktop = JSON.parse(fs.readFileSync(path.join(home, '.config', 'Claude', 'claude_desktop_config.json'), 'utf8'));
  assert.deepStrictEqual(desktop, { mcpServers: { other: { command: 'x' } }, theme: 'dark' });
  const code = JSON.parse(fs.readFileSync(path.join(home, '.claude.json'), 'utf8'));
  assert.deepStrictEqual(code.projects, { a: 1 });
  assert.deepStrictEqual(code.mcpServers, {});
  assert.ok(!fs.existsSync(skillDir), '스킬도 지움');
  assert.strictEqual(fs.readFileSync(path.join(home, '.codex', 'config.toml'), 'utf8'), 'model = "o4"\n\n[mcp_servers.other]\ncommand = "y"\n');
  assert.match(removeReport(r), /subscriptions are not affected/);

  // 다시 돌리면 등록돼 있지 않음
  const again = Object.fromEntries(remove({ env }).map((x) => [x.id, x.status]));
  assert.deepStrictEqual(again, { 'claude-desktop': 'absent', 'claude-code': 'absent', cursor: 'absent', vscode: 'skipped', codex: 'absent' });

  // Claude 확장은 Claude 설정에서 직접 지워야 한다고 알림
  fs.mkdirSync(path.join(home, '.config', 'Claude', 'Claude Extensions', 'local.mcpb.zae-park.zae-labeler'), { recursive: true });
  const ext = remove({ env });
  assert.strictEqual(ext.find((x) => x.id === 'claude-desktop').status, 'extension');
  assert.match(removeReport(ext), /Settings → Extensions/);
  fs.rmSync(home, { recursive: true, force: true });
});

test('웹의 "연결 해제": /remove가 이 PC의 앱에서 등록을 뺀다', async (t) => {
  const fs = require('node:fs');
  const os = require('node:os');
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'zl-web-remove-'));
  t.after(() => fs.rmSync(home, { recursive: true, force: true }));
  fs.mkdirSync(path.join(home, '.cursor'));
  fs.writeFileSync(path.join(home, '.cursor', 'mcp.json'), JSON.stringify({ mcpServers: { 'zae-labeler': { command: 'npx' }, other: { command: 'x' } } }));
  const port = 48261;
  const child = spawn(process.execPath, [path.join(__dirname, '..', 'bin', 'zae-labeler-agent.js')], {
    env: { ...process.env, HOME: home, USERPROFILE: home, XDG_CONFIG_HOME: path.join(home, '.config'), ZAE_LABELER_PORT: String(port) },
    stdio: ['pipe', 'pipe', 'pipe'],
  });
  t.after(() => child.kill());
  await new Promise((resolve) => child.stderr.on('data', (d) => String(d).includes('listening') && resolve()));
  assert.equal((await request(port, { method: 'POST', path: '/remove', origin: 'https://evil.example' })).status, 403);
  const res = await request(port, { method: 'POST', path: '/remove' });
  assert.equal(res.status, 200);
  assert.equal(JSON.parse(res.body).results.find((r) => r.id === 'cursor').status, 'removed');
  assert.deepStrictEqual(JSON.parse(fs.readFileSync(path.join(home, '.cursor', 'mcp.json'), 'utf8')).mcpServers, { other: { command: 'x' } });
});

test('브릿지 버전 = 앱 버전(pubspec.yaml), package.json·manifest.json도 같음', () => {
  const fs = require('node:fs');
  const path = require('node:path');
  const root = path.join(__dirname, '..');
  const app = /^version:\s*(\d+\.\d+\.\d+)/m.exec(fs.readFileSync(path.join(root, '..', 'pubspec.yaml'), 'utf8'))[1];
  const js = /^const VERSION = '([^']+)';$/m.exec(fs.readFileSync(path.join(root, 'bin', 'zae-labeler-agent.js'), 'utf8'))[1];
  const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8')).version;
  const manifest = JSON.parse(fs.readFileSync(path.join(root, 'mcpb', 'manifest.json'), 'utf8')).version;
  assert.deepStrictEqual({ js, pkg, manifest }, { js: app, pkg: app, manifest: app }, 'dart run tool/bump_version.dart <x.y.z>로 함께 바꾸세요');
});
