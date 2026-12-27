// 이벤트를 세고 이슈 본문을 만드는 순수 함수들(테스트 대상).
// 저장소가 공개라서 이슈에는 개인정보(이름·이메일·프로젝트명)를 쓰지 않고 개수와 콘솔 링크만 씁니다.

export const PROJECT = 'zae-labeler';
export const LABEL = 'daily-digest';
export const WEEKLY_LABEL = 'weekly-digest';

const FEATURE_NAMES = { collab_data: '공동 작업 데이터 공유' };
const FEEDBACK_KINDS = { feature: '기능 요청', problem: '불편·문제', other: '기타' };
const FEEDBACK_TOPICS = {
  desktop_drive: '데스크톱 Drive',
  ai: 'AI',
  data_format: '데이터 형식',
  export_format: '내보내기 형식',
  import_format: '예측 가져오기 형식',
  labeling_mode: '라벨링 종류',
  error: '오류 알림',
};

/** 기간 시작: 마지막 알림 이슈를 만든 때. 없으면 24시간 전. */
export function windowStart(lastIssueAt, now) {
  const dayAgo = new Date(now.getTime() - 24 * 3600 * 1000);
  if (!lastIssueAt) return dayAgo;
  const t = new Date(lastIssueAt);
  return Number.isNaN(t.getTime()) || t > now ? dayAgo : t;
}

const after = (t, start, end) => t instanceof Date && !Number.isNaN(t.getTime()) && t > start && t <= end;

/**
 * 의견의 same: 글을 정리한 해시(같은 글이면 같은 값). 같은 글은 여러 사람이 보내도 한 번만 셉니다.
 * guest: 로그인하지 않고(익명) 보낸 의견.
 * @param {{users: Date[], requests: {feature: string, at: Date}[], feedback?: {kind: string, topic: string, at: Date, same?: string, guest?: boolean}[], shared: Date[], invites: Date[]}} raw
 */
export function countEvents(raw, start, end) {
  const byFeature = {};
  for (const r of raw.requests) {
    if (after(r.at, start, end)) byFeature[r.feature] = (byFeature[r.feature] || 0) + 1;
  }
  // 의견: "종류" 또는 "종류 · 주제"별 개수. 같은 글은 한 번만(중복 알림 방지)
  const feedback = {};
  const seen = new Set();
  let feedbackSame = 0;
  let feedbackGuest = 0;
  for (const f of raw.feedback || []) {
    if (!after(f.at, start, end)) continue;
    if (f.same) {
      if (seen.has(f.same)) {
        feedbackSame++;
        continue;
      }
      seen.add(f.same);
    }
    if (f.guest) feedbackGuest++;
    const key = f.topic ? `${f.kind}:${f.topic}` : f.kind;
    feedback[key] = (feedback[key] || 0) + 1;
  }
  return {
    users: raw.users.filter((t) => after(t, start, end)).length,
    requests: byFeature,
    feedback,
    feedbackSame,
    feedbackGuest,
    shared: raw.shared.filter((t) => after(t, start, end)).length,
    invites: raw.invites.filter((t) => after(t, start, end)).length,
    totalUsers: raw.users.length,
  };
}

const sum = (o) => Object.values(o || {}).reduce((a, b) => a + b, 0);

export function hasEvents(c) {
  return c.users + c.shared + c.invites + sum(c.requests) + sum(c.feedback) > 0;
}

function feedbackName(key) {
  const [kind, topic] = key.split(':');
  const k = FEEDBACK_KINDS[kind] || kind;
  return topic ? `${k} · ${FEEDBACK_TOPICS[topic] || topic}` : k;
}

const kst = (d) =>
  new Intl.DateTimeFormat('ko-KR', { timeZone: 'Asia/Seoul', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hour12: false }).format(d);

export function issueTitle(c, end) {
  const parts = [];
  if (c.users) parts.push(`신규 가입 ${c.users}`);
  const req = Object.values(c.requests).reduce((a, b) => a + b, 0);
  if (req) parts.push(`기능 요청 ${req}`);
  if (sum(c.feedback)) parts.push(`의견 ${sum(c.feedback)}`);
  if (c.shared) parts.push(`공유 프로젝트 ${c.shared}`);
  if (c.invites) parts.push(`초대 ${c.invites}`);
  const day = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' }).format(end);
  return `[알림] ${day} · ${parts.join(' · ')}`;
}

export function issueBody(c, start, end, mention) {
  const fs = (path) => `https://console.firebase.google.com/project/${PROJECT}/firestore/databases/-default-/data/~2F${path}`;
  const rows = [
    ['신규 가입', c.users, `https://console.firebase.google.com/project/${PROJECT}/authentication/users`],
    ...Object.entries(c.feedback || {}).map(([k, n]) => [`의견: ${feedbackName(k)}`, n, fs('feedback')]),
    ...Object.entries(c.requests).map(([f, n]) => [`기능 요청: ${FEATURE_NAMES[f] || f}`, n, fs('feature_requests')]),
    ['새 공유 프로젝트(공동 작업 시작)', c.shared, fs('shared_projects')],
    ['새 초대 링크', c.invites, fs('invites')],
  ].filter(([, n]) => n > 0);
  return [
    `${mention ? `@${mention} ` : ''}지난 알림 이후 주요 이벤트입니다.`,
    '',
    `기간: ${kst(start)} ~ ${kst(end)} (한국 시간)`,
    '',
    '| 이벤트 | 개수 | 자세히 보기 |',
    '|---|---:|---|',
    ...rows.map(([k, n, url]) => `| ${k} | ${n} | [콘솔](${url}) |`),
    '',
    `전체 가입자: ${c.totalUsers}명`,
    ...(c.feedbackGuest ? [`로그인하지 않고 보낸 의견: ${c.feedbackGuest}건`] : []),
    ...(c.feedbackSame ? [`같은 글이 여러 번 온 의견 ${c.feedbackSame}건은 한 번만 셌어요.`] : []),
    '',
    '의견과 기능 요청 내용은 앱의 계정 메뉴 → 운영자 화면에서 볼 수 있어요.',
    '저장소가 공개라서 이름·이메일·프로젝트명은 적지 않습니다. 자세한 내용은 콘솔에서 확인하세요.',
    '',
    '_매일 자동으로 만들어지는 이슈입니다(`.github/workflows/daily_digest.yml`). 이전 알림 이슈는 자동으로 닫힙니다._',
  ].join('\n');
}

// ── 주간 정리 ────────────────────────────────────────────────────────────────

/**
 * 지난 7일 의견을 주제별로 세고, 아직 손대지 않은 의견(상태 없음·받음, 답 없음)을 셉니다.
 * @param {{kind: string, topic: string, at: Date, same?: string, status?: string, reply?: string}[]} feedback
 */
export function weeklySummary(feedback, now) {
  const start = new Date(now.getTime() - 7 * 24 * 3600 * 1000);
  const byTopic = {};
  const seen = new Set();
  let week = 0;
  let unhandled = 0;
  let oldest = null;
  for (const f of feedback) {
    const untouched = (!f.status || f.status === 'received') && !f.reply;
    if (untouched) {
      unhandled++;
      if (f.at instanceof Date && (!oldest || f.at < oldest)) oldest = f.at;
    }
    if (!after(f.at, start, now)) continue;
    if (f.same) {
      if (seen.has(f.same)) continue;
      seen.add(f.same);
    }
    week++;
    const key = f.topic ? `${f.kind}:${f.topic}` : f.kind;
    byTopic[key] = (byTopic[key] || 0) + 1;
  }
  const ranking = Object.entries(byTopic).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]));
  const oldestDays = oldest ? Math.floor((now - oldest) / (24 * 3600 * 1000)) : 0;
  return { start, week, ranking, unhandled, oldestDays };
}

export function hasWeekly(w, ga) {
  return w.week > 0 || w.unhandled > 0 || (ga?.users ?? 0) > 0;
}

// ── 주간 방문(GA4) ───────────────────────────────────────────────────────────

const SEARCH = ['google', 'naver', 'bing', 'duckduckgo', 'yahoo', 'daum', 'baidu', 'yandex', 'ecosia', 'search.brave.com'];
const AI = ['chatgpt.com', 'chat.openai.com', 'openai', 'perplexity', 'claude.ai', 'gemini.google.com', 'bard.google.com', 'copilot.microsoft.com', 'you.com', 'phind', 'kagi'];

/** GA 유입 출처(sessionSource)를 묶음으로 나눕니다. AI를 검색보다 먼저 봅니다(gemini.google.com 등). */
export function sourceGroup(source) {
  const s = String(source || '').toLowerCase();
  if (!s || s === '(direct)' || s === '(not set)') return 'direct';
  if (AI.some((a) => s.includes(a))) return 'ai';
  if (SEARCH.some((a) => s === a || s.includes(`${a}.`) || s.startsWith(a))) return 'search';
  if (s.includes('github')) return 'github';
  return 'other';
}

const GROUP_NAMES = { search: '검색', ai: 'AI 답변', github: 'GitHub', direct: '직접 방문', other: '그 밖의 사이트' };

/** 공개 이슈에 쓸 페이지 주소: 소개·기능 페이지 모양(/, /ko/, /features/box/)만 그대로, 나머지는 묶습니다. */
export function publicPath(path) {
  const p = String(path || '');
  return /^\/([a-z0-9-]+\/){0,3}$/.test(p) ? p : '(그 밖의 주소)';
}

/**
 * @param {{users: number, prevUsers: number, views: number, pages: [string, number][], sources: [string, number][]}} raw
 */
export function gaSummary(raw) {
  const groups = {};
  for (const [src, n] of raw.sources) {
    const g = sourceGroup(src);
    groups[g] = (groups[g] || 0) + n;
  }
  const ai = raw.sources.filter(([s]) => sourceGroup(s) === 'ai').sort((a, b) => b[1] - a[1]);
  const pages = {};
  for (const [p, n] of raw.pages) {
    const k = publicPath(p);
    pages[k] = (pages[k] || 0) + n;
  }
  return {
    users: raw.users,
    prevUsers: raw.prevUsers,
    views: raw.views,
    groups: Object.entries(groups).sort((a, b) => b[1] - a[1]),
    ai,
    pages: Object.entries(pages)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5),
  };
}

function change(now, prev) {
  if (!prev) return now ? '새로 생김' : '변화 없음';
  const pct = Math.round(((now - prev) / prev) * 100);
  return pct === 0 ? '변화 없음' : `${pct > 0 ? '+' : ''}${pct}%`;
}

export function gaLines(ga) {
  if (!ga) return [];
  if (ga.error) return ['## 방문', '', `방문 수를 읽지 못했어요: ${ga.error}`, ''];
  return [
    '## 방문 (Google Analytics)',
    '',
    `방문자 ${ga.users}명(그 전 주 ${ga.prevUsers}명, ${change(ga.users, ga.prevUsers)}) · 페이지 보기 ${ga.views}회`,
    '',
    ...(ga.groups.length
      ? ['| 들어온 경로 | 방문(세션) |', '|---|---:|', ...ga.groups.map(([g, n]) => `| ${GROUP_NAMES[g] || g} | ${n} |`), '']
      : []),
    ...(ga.ai.length ? [`AI 답변에서 온 방문: ${ga.ai.map(([s, n]) => `${s} ${n}`).join(', ')}`, ''] : []),
    ...(ga.pages.length
      ? ['| 많이 본 페이지 | 보기 |', '|---|---:|', ...ga.pages.map(([p, n]) => `| \`${p}\` | ${n} |`), '']
      : []),
  ];
}

export function weeklyTitle(w, end, ga) {
  const day = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' }).format(end);
  const visit = ga && !ga.error ? ` · 방문자 ${ga.users}` : '';
  return `[주간 정리] ${day}${visit} · 의견 ${w.week} · 처리 전 ${w.unhandled}`;
}

export function weeklyBody(w, end, mention, ga) {
  return [
    `${mention ? `@${mention} ` : ''}지난 7일 방문과 의견 정리입니다. 무엇을 먼저 할지 정할 때 참고하세요.`,
    '',
    `기간: ${kst(w.start)} ~ ${kst(end)} (한국 시간)`,
    '',
    ...gaLines(ga),
    '## 의견',
    '',
    ...(w.ranking.length
      ? ['| 순위 | 주제 | 개수 |', '|---:|---|---:|', ...w.ranking.map(([k, n], i) => `| ${i + 1} | ${feedbackName(k)} | ${n} |`)]
      : ['지난 7일 동안 새 의견은 없었어요.']),
    '',
    `아직 상태·답을 남기지 않은 의견: ${w.unhandled}건${w.unhandled ? ` (가장 오래된 것 ${w.oldestDays}일 전)` : ''}`,
    '',
    '같은 글은 한 번만 셌어요. 내용은 앱의 계정 메뉴 → 운영자 화면에서 볼 수 있어요.',
    '',
    '_매주 월요일 자동으로 만들어지는 이슈입니다(`.github/workflows/weekly_digest.yml`). 이전 주간 정리는 자동으로 닫힙니다._',
  ].join('\n');
}
