// zae-labeler agent bridge — 자동 설정(`--setup`)
//
// 이 PC에 설치된 에이전트 앱을 찾아 브릿지를 한 번에 등록합니다.
//   Claude(데스크톱 앱) · Claude Code · Cursor · VS Code(GitHub Copilot) · Codex
// - 설정 파일이 있는 앱만 고칩니다(설치 안 된 앱은 건너뜀). 고치기 전에 원본을 `.bak`으로 남깁니다.
// - 이미 등록되어 있으면 주소만 최신으로 바꿉니다. 다른 설정은 건드리지 않습니다.
'use strict';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SERVER_NAME = 'zae-labeler';
const DEFAULT_PACKAGE_URL = 'https://zae-labeler.web.app/agent/zae-labeler-agent.tgz';

/** 운영체제별 앱 설정 폴더(Application Support / AppData\Roaming / ~/.config). */
function appDataDir(env) {
  if (env.platform === 'darwin') return path.join(env.home, 'Library', 'Application Support');
  if (env.platform === 'win32') return env.appData || path.join(env.home, 'AppData', 'Roaming');
  return env.xdgConfig || path.join(env.home, '.config');
}

/** 찾을 앱 목록: 이름, 있는지 볼 폴더, 고칠 파일, 고치는 방법. */
function targets(env) {
  const data = appDataDir(env);
  return [
    { id: 'claude-desktop', name: 'Claude (desktop app)', dir: path.join(data, 'Claude'), file: path.join(data, 'Claude', 'claude_desktop_config.json'), kind: 'mcpServers' },
    { id: 'claude-code', name: 'Claude Code', dir: path.join(env.home, '.claude'), file: path.join(env.home, '.claude.json'), kind: 'mcpServers', skill: true },
    { id: 'cursor', name: 'Cursor', dir: path.join(env.home, '.cursor'), file: path.join(env.home, '.cursor', 'mcp.json'), kind: 'mcpServers' },
    { id: 'vscode', name: 'VS Code (GitHub Copilot)', dir: path.join(data, 'Code', 'User'), file: path.join(data, 'Code', 'User', 'mcp.json'), kind: 'servers' },
    { id: 'codex', name: 'Codex', dir: path.join(env.home, '.codex'), file: path.join(env.home, '.codex', 'config.toml'), kind: 'toml' },
  ];
}

/** Claude 데스크톱에 zae-labeler 확장(.mcpb)이 설치돼 있는지(그러면 설정 파일에 따로 넣지 않음). */
function hasClaudeExtension(env) {
  const dir = path.join(appDataDir(env), 'Claude', 'Claude Extensions');
  try {
    return fs.readdirSync(dir).some((name) => /zae-labeler/i.test(name));
  } catch (_) {
    return false;
  }
}

function readJson(file) {
  if (!fs.existsSync(file)) return {};
  const text = fs.readFileSync(file, 'utf8').trim();
  if (!text) return {};
  const j = JSON.parse(text); // 주석이 있는 파일 등 읽을 수 없으면 오류(그 앱은 건너뜀)
  if (!j || typeof j !== 'object' || Array.isArray(j)) throw new Error('not a JSON object');
  return j;
}

function backup(file) {
  if (fs.existsSync(file)) fs.copyFileSync(file, `${file}.bak`);
}

function writeJson(file, obj) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  backup(file);
  fs.writeFileSync(file, `${JSON.stringify(obj, null, 2)}\n`);
}

/** TOML 문자열 값(큰따옴표, 역슬래시·따옴표 이스케이프) */
const tomlString = (s) => `"${String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;

/** Codex config.toml에 [mcp_servers.zae-labeler] 블록을 넣거나 바꿉니다. */
function upsertToml(text, args) {
  const block = `[mcp_servers.${SERVER_NAME}]\ncommand = "npx"\nargs = [${args.map(tomlString).join(', ')}]\n`;
  const header = new RegExp(`^\\[mcp_servers\\.(?:${SERVER_NAME}|"${SERVER_NAME}")\\]\\s*$`, 'm');
  const m = header.exec(text);
  if (!m) return `${text}${text && !text.endsWith('\n') ? '\n' : ''}${text ? '\n' : ''}${block}`;
  // 다음 표 머리글([...])까지를 바꿉니다.
  const rest = text.slice(m.index + m[0].length);
  const next = rest.search(/^\[/m);
  const end = next < 0 ? text.length : m.index + m[0].length + next;
  return `${text.slice(0, m.index)}${block}${next < 0 ? '' : '\n'}${text.slice(end)}`;
}

/**
 * 찾은 앱마다 등록합니다. 반환: [{ id, name, status: 'added'|'updated'|'extension'|'skipped'|'failed', file?, error? }]
 * ('extension' = Claude 확장으로 이미 연결돼 있음)
 * @param {{ packageUrl?: string, env?: object, installSkill?: (dir: string) => void }} opts
 */
function setup(opts = {}) {
  const env = opts.env || { home: os.homedir(), platform: process.platform, appData: process.env.APPDATA, xdgConfig: process.env.XDG_CONFIG_HOME };
  const url = opts.packageUrl || DEFAULT_PACKAGE_URL;
  const args = ['-y', url];
  const results = [];
  for (const t of targets(env)) {
    if (!fs.existsSync(t.dir) && !fs.existsSync(t.file)) {
      results.push({ id: t.id, name: t.name, status: 'skipped' });
      continue;
    }
    try {
      // 확장으로 이미 연결돼 있으면 설정 파일에 또 넣지 않습니다(같은 도구가 두 번 뜨고 서로 엉킴). 예전에 넣은 항목은 지웁니다.
      if (t.id === 'claude-desktop' && hasClaudeExtension(env)) {
        if (fs.existsSync(t.file)) {
          const j = readJson(t.file);
          if (j.mcpServers && Object.prototype.hasOwnProperty.call(j.mcpServers, SERVER_NAME)) {
            delete j.mcpServers[SERVER_NAME];
            writeJson(t.file, j);
          }
        }
        results.push({ id: t.id, name: t.name, status: 'extension' });
        continue;
      }
      let existed;
      if (t.kind === 'toml') {
        const text = fs.existsSync(t.file) ? fs.readFileSync(t.file, 'utf8') : '';
        existed = new RegExp(`^\\[mcp_servers\\.(?:${SERVER_NAME}|"${SERVER_NAME}")\\]`, 'm').test(text);
        fs.mkdirSync(path.dirname(t.file), { recursive: true });
        backup(t.file);
        fs.writeFileSync(t.file, upsertToml(text, args));
      } else {
        const j = readJson(t.file);
        const key = t.kind;
        const servers = j[key] && typeof j[key] === 'object' && !Array.isArray(j[key]) ? j[key] : {};
        existed = Object.prototype.hasOwnProperty.call(servers, SERVER_NAME);
        servers[SERVER_NAME] = key === 'servers' ? { type: 'stdio', command: 'npx', args } : { command: 'npx', args };
        j[key] = servers;
        writeJson(t.file, j);
      }
      if (t.skill && opts.installSkill) opts.installSkill(path.join(env.home, '.claude', 'skills', SERVER_NAME));
      results.push({ id: t.id, name: t.name, status: existed ? 'updated' : 'added', file: t.file });
    } catch (e) {
      results.push({ id: t.id, name: t.name, status: 'failed', file: t.file, error: String(e.message || e) });
    }
  }
  return results;
}

/** Codex config.toml에서 [mcp_servers.zae-labeler] 블록을 뺍니다(다른 표는 그대로). 없으면 null. */
function removeToml(text) {
  const header = new RegExp(`^\\[mcp_servers\\.(?:${SERVER_NAME}|"${SERVER_NAME}")\\]\\s*$`, 'm');
  const m = header.exec(text);
  if (!m) return null;
  const rest = text.slice(m.index + m[0].length);
  const next = rest.search(/^\[/m);
  const end = next < 0 ? text.length : m.index + m[0].length + next;
  const out = `${text.slice(0, m.index)}${text.slice(end)}`.replace(/\n{3,}/g, '\n\n');
  return out.trim() ? `${out.trimEnd()}\n` : '';
}

/**
 * 연결 해제: 찾은 앱마다 zae-labeler 등록을 뺍니다(다른 설정은 그대로, 원본은 `.bak`).
 * 반환: [{ id, name, status: 'removed'|'absent'|'extension'|'skipped'|'failed', file?, error? }]
 * ('extension' = Claude 확장은 Claude 설정에서 직접 제거해야 함, 'absent' = 등록돼 있지 않음)
 * @param {{ env?: object }} opts
 */
function remove(opts = {}) {
  const env = opts.env || { home: os.homedir(), platform: process.platform, appData: process.env.APPDATA, xdgConfig: process.env.XDG_CONFIG_HOME };
  const results = [];
  for (const t of targets(env)) {
    if (!fs.existsSync(t.dir) && !fs.existsSync(t.file)) {
      results.push({ id: t.id, name: t.name, status: 'skipped' });
      continue;
    }
    try {
      let removed = false;
      if (fs.existsSync(t.file)) {
        if (t.kind === 'toml') {
          const next = removeToml(fs.readFileSync(t.file, 'utf8'));
          if (next !== null) {
            backup(t.file);
            fs.writeFileSync(t.file, next);
            removed = true;
          }
        } else {
          const j = readJson(t.file);
          const servers = j[t.kind];
          if (servers && typeof servers === 'object' && Object.prototype.hasOwnProperty.call(servers, SERVER_NAME)) {
            delete servers[SERVER_NAME];
            writeJson(t.file, j);
            removed = true;
          }
        }
      }
      if (t.skill) {
        const dir = path.join(env.home, '.claude', 'skills', SERVER_NAME);
        if (fs.existsSync(dir)) {
          fs.rmSync(dir, { recursive: true, force: true });
          removed = true;
        }
      }
      const status = t.id === 'claude-desktop' && hasClaudeExtension(env) ? 'extension' : removed ? 'removed' : 'absent';
      results.push({ id: t.id, name: t.name, status, file: t.file });
    } catch (e) {
      results.push({ id: t.id, name: t.name, status: 'failed', file: t.file, error: String(e.message || e) });
    }
  }
  return results;
}

/** 연결 해제 결과(사람이 읽을 글) */
function removeReport(results) {
  const lines = ['zae-labeler: disconnect AI agents', ''];
  for (const r of results) {
    const mark = { removed: '✔ removed', absent: '– not registered', extension: '! extension', skipped: '– not found', failed: '✖ failed ' }[r.status];
    lines.push(`  ${mark}  ${r.name}${r.error ? `  (${r.error})` : ''}`);
  }
  lines.push('');
  if (results.some((r) => r.status === 'extension')) {
    lines.push('Claude: open Settings → Extensions and remove "zae-labeler".');
  }
  if (results.some((r) => r.status === 'removed')) {
    lines.push('Restart (quit and reopen) the apps above to finish. Your agent subscriptions are not affected.');
    lines.push('Backups of changed files were saved next to them with a .bak extension.');
  }
  return `${lines.join('\n')}\n`;
}

/** 사람이 읽을 결과 */
function report(results) {
  const done = results.filter((r) => r.status === 'added' || r.status === 'updated' || r.status === 'extension');
  const lines = ['zae-labeler: AI agent setup', ''];
  for (const r of results) {
    const mark = { added: '✔ added  ', updated: '✔ updated', extension: '✔ extension', skipped: '– not found', failed: '✖ failed ' }[r.status];
    lines.push(`  ${mark}  ${r.name}${r.error ? `  (${r.error})` : ''}`);
  }
  lines.push('');
  if (done.length === 0) {
    lines.push('No agent app was found. Install one (e.g. Claude: https://claude.ai/download), then run this again.');
  } else {
    lines.push('Next: restart (quit and reopen) the apps above, keep the zae-labeler tab open,');
    lines.push('and ask the agent: "List my zae-labeler projects".');
    lines.push('Backups of changed files were saved next to them with a .bak extension.');
  }
  return `${lines.join('\n')}\n`;
}

/** 다른 앱이 브릿지를 실행할 `npx`(Node.js)가 이 PC에 있는지. */
function hasNpx() {
  try {
    const r = require('node:child_process').spawnSync('npx', ['--version'], { shell: process.platform === 'win32', timeout: 20000, stdio: 'ignore' });
    return r.status === 0;
  } catch (_) {
    return false;
  }
}

module.exports = { setup, report, remove, removeReport, removeToml, upsertToml, targets, hasClaudeExtension, hasNpx, DEFAULT_PACKAGE_URL };
