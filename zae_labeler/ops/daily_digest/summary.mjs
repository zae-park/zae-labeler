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

export function hasWeekly(w, ga, extra = {}) {
  return w.week > 0 || w.unhandled > 0 || (ga?.users ?? 0) > 0 || (extra.fb?.signups ?? 0) > 0 || (extra.dev?.toDev?.length ?? 0) > 0;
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
 * GA4 지난 7일 요약. trend는 오래된 주부터 4주 방문자 수(마지막이 이번 주).
 * @param {{users: number, prevUsers?: number, views: number, pages: [string, number][], sources: [string, number][],
 *   trend?: number[], newUsers?: number, sessions?: number, engagementSec?: number, engagementRate?: number,
 *   devices?: [string, number][], countries?: [string, number][]}} raw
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
  const trend = raw.trend ?? [raw.prevUsers ?? 0, raw.users];
  const top = (rows) => [...(rows ?? [])].filter(([k]) => k && k !== '(not set)').sort((a, b) => b[1] - a[1]).slice(0, 3);
  return {
    users: raw.users,
    prevUsers: raw.prevUsers ?? trend[trend.length - 2] ?? 0,
    trend,
    views: raw.views,
    newUsers: raw.newUsers ?? null,
    sessions: raw.sessions ?? null,
    // 사용자 한 명이 실제로 화면을 보고 있던 평균 시간(초)
    avgEngageSec: raw.engagementSec != null && raw.users > 0 ? Math.round(raw.engagementSec / raw.users) : null,
    engagementRate: raw.engagementRate ?? null,
    groups: Object.entries(groups).sort((a, b) => b[1] - a[1]),
    ai,
    pages: Object.entries(pages)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5),
    devices: top(raw.devices),
    countries: top(raw.countries),
  };
}

function change(now, prev) {
  if (!prev) return now ? '새로 생김' : '변화 없음';
  const pct = Math.round(((now - prev) / prev) * 100);
  return pct === 0 ? '변화 없음' : `${pct > 0 ? '+' : ''}${pct}%`;
}

const DEVICE_NAMES = { desktop: '컴퓨터', mobile: '휴대폰', tablet: '태블릿' };
const secText = (s) => (s >= 60 ? `${Math.floor(s / 60)}분 ${s % 60}초` : `${s}초`);
const signed = (n) => (n > 0 ? `+${n}` : `${n}`);

export function gaLines(ga) {
  if (!ga) return [];
  if (ga.error) return ['## 방문', '', `방문 수를 읽지 못했어요: ${ga.error}`, ''];
  const lines = ['## 방문 자세히 (Google Analytics)', ''];
  lines.push(`- 방문자 ${ga.users}명(그 전 주 ${ga.prevUsers}명, ${change(ga.users, ga.prevUsers)}) · 페이지 보기 ${ga.views}회`);
  if (ga.devices?.length) lines.push(`- 기기: ${ga.devices.map(([d, n]) => `${DEVICE_NAMES[d] || d} ${n}`).join(', ')}`);
  if (ga.countries?.length) lines.push(`- 나라: ${ga.countries.map(([c, n]) => `${c} ${n}`).join(', ')}`);
  lines.push('');
  if (ga.groups.length) lines.push('| 들어온 경로 | 방문(세션) |', '|---|---:|', ...ga.groups.map(([g, n]) => `| ${GROUP_NAMES[g] || g} | ${n} |`), '');
  if (ga.ai.length) lines.push(`AI 답변에서 온 방문: ${ga.ai.map(([s, n]) => `${s} ${n}`).join(', ')}`, '');
  if (ga.pages.length) lines.push('| 많이 본 페이지 | 보기 |', '|---|---:|', ...ga.pages.map(([p, n]) => `| \`${p}\` | ${n} |`), '');
  return lines;
}

// ── 주간: 가입·공동 작업(Firebase), 개발(GitHub) ─────────────────────────────

/** 지난 7일 가입·공유 프로젝트·초대·기능 요청과 누적 가입자. */
export function weeklyFirebase(raw, now) {
  const start = new Date(now.getTime() - 7 * 24 * 3600 * 1000);
  const prevStart = new Date(now.getTime() - 14 * 24 * 3600 * 1000);
  const inWeek = (t) => after(t, start, now);
  return {
    signups: raw.users.filter(inWeek).length,
    prevSignups: raw.users.filter((t) => after(t, prevStart, start)).length,
    totalUsers: raw.users.length,
    shared: raw.shared.filter(inWeek).length,
    invites: raw.invites.filter(inWeek).length,
    requests: raw.requests.filter((r) => inWeek(r.at)).length,
  };
}

/**
 * 지난 7일 머지된 PR. 운영 배포는 release로 머지된 PR, 개발은 dev로 머지된 PR(버전 올리기 제외 안 함).
 * @param {{number: number, title: string, base: string, merged_at: string|null}[]} prs
 */
export function weeklyDev(prs, now, repo = {}) {
  const start = new Date(now.getTime() - 7 * 24 * 3600 * 1000);
  const merged = prs.filter((p) => p.merged_at && after(new Date(p.merged_at), start, now));
  return {
    toDev: merged.filter((p) => p.base === 'dev').sort((a, b) => a.number - b.number),
    deploys: merged.filter((p) => p.base === 'release').length,
    stars: repo.stars ?? null,
    forks: repo.forks ?? null,
  };
}

/** 지난 주 이슈 본문에 숨겨 둔 숫자(누적 비교용). */
export function readStats(body) {
  const m = /<!-- digest-stats (\{.*?\}) -->/.exec(body || '');
  if (!m) return null;
  try {
    return JSON.parse(m[1]);
  } catch {
    return null;
  }
}

export function statsComment(fb, dev) {
  return `<!-- digest-stats ${JSON.stringify({ users: fb?.totalUsers ?? null, stars: dev?.stars ?? null, forks: dev?.forks ?? null })} -->`;
}

/**
 * 숫자를 문장으로: 한눈에(요약)와 해 볼 만한 것(최대 3개).
 * 방문 수가 작을 때는 비율 대신 사람 수로 말합니다.
 */
export function weeklyInsights({ w, ga, fb, dev, prev }) {
  const summary = [];
  const actions = [];
  const okGa = ga && !ga.error;

  if (okGa) {
    const trend = ga.trend.length > 1 ? ` 4주 흐름: ${ga.trend.join(' → ')}.` : '';
    const small = ga.users < 30 && ga.trend.length > 1 ? ' 아직 수가 작아 주마다 크게 흔들려요.' : '';
    summary.push(`방문자 **${ga.users}명**(그 전 주 ${ga.prevUsers}명).${trend}${small}`);
    const parts = [];
    if (ga.newUsers != null) parts.push(`처음 온 사람 ${ga.newUsers}명, 다시 온 사람 ${Math.max(0, ga.users - ga.newUsers)}명`);
    if (ga.avgEngageSec != null) parts.push(`한 사람이 머문 시간 평균 ${secText(ga.avgEngageSec)}`);
    if (ga.sessions) parts.push(`방문 한 번에 ${(ga.views / ga.sessions).toFixed(1)}페이지`);
    if (parts.length) summary.push(`${parts.join(' · ')}.`);
    const total = ga.groups.reduce((a, [, n]) => a + n, 0);
    const of = (g) => ga.groups.find(([k]) => k === g)?.[1] ?? 0;
    if (total > 0) {
      const [g, n] = ga.groups[0];
      const share = Math.round((n / total) * 100);
      summary.push(`가장 많이 들어온 길: ${GROUP_NAMES[g] || g}(${share}%). 검색 ${of('search')} · AI 답변 ${of('ai')} · GitHub ${of('github')}.`);
      if (of('search') + of('ai') === 0) {
        actions.push('검색·AI 답변에서 온 방문이 없어요. Google Search Console에서 소개 페이지가 색인됐는지, 사이트맵이 제출됐는지 확인해 보세요.');
      }
    }
    if (ga.avgEngageSec != null && ga.users >= 3 && ga.avgEngageSec < 20) {
      actions.push(`머문 시간이 평균 ${secText(ga.avgEngageSec)}로 짧아요. 첫 화면에서 바로 써 볼 수 있는 예시 프로젝트나 "앱 열기" 버튼을 더 눈에 띄게 해 보세요.`);
    }
  }

  if (fb) {
    const conv = okGa && ga.newUsers ? ` 처음 온 ${ga.newUsers}명 중 가입 ${fb.signups}명.` : '';
    summary.push(`새 가입 **${fb.signups}명**(그 전 주 ${fb.prevSignups}명, 누적 ${fb.totalUsers}명).${conv}`);
    const collab = [fb.shared && `공유 프로젝트 ${fb.shared}개`, fb.invites && `초대 링크 ${fb.invites}개`, fb.requests && `기능 요청 ${fb.requests}건`].filter(Boolean);
    if (collab.length) summary.push(`공동 작업·요청: ${collab.join(', ')}.`);
    if (okGa && ga.newUsers >= 5 && fb.signups === 0) {
      actions.push(`처음 온 사람이 ${ga.newUsers}명인데 가입은 없었어요. 로그인 없이도 쓸 수 있다는 점과 가입하면 좋은 점(클라우드 백업·공동 작업)을 첫 화면에 보여 주세요.`);
    }
  }

  if (dev) {
    const parts = [];
    if (dev.toDev.length) parts.push(`dev에 머지한 PR ${dev.toDev.length}개`);
    if (dev.deploys) parts.push(`운영 배포 ${dev.deploys}번`);
    if (dev.stars != null) {
      const d = prev?.stars != null && prev.stars !== dev.stars ? `(${signed(dev.stars - prev.stars)})` : '';
      parts.push(`GitHub 스타 ${dev.stars}${d}`);
    }
    if (parts.length) summary.push(`${parts.join(' · ')}.`);
    if (dev.toDev.length >= 3 && !dev.deploys) {
      actions.push(`dev에 쌓인 변경이 ${dev.toDev.length}개인데 이번 주 운영 배포는 없었어요. 사용자에게 보이려면 배포를 고려해 보세요.`);
    }
  }

  summary.push(`의견 ${w.week}건 · 처리 전 ${w.unhandled}건${w.unhandled ? `(가장 오래된 것 ${w.oldestDays}일 전)` : ''}.`);
  if (w.unhandled && w.oldestDays >= 7) actions.unshift(`처리 전 의견 ${w.unhandled}건 중 가장 오래된 것이 ${w.oldestDays}일 됐어요. 운영자 화면에서 상태나 답을 남겨 주세요.`);

  return { summary, actions: actions.slice(0, 3) };
}

export function weeklyTitle(w, end, ga, fb) {
  const day = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' }).format(end);
  const visit = ga && !ga.error ? ` · 방문자 ${ga.users}(${signed(ga.users - ga.prevUsers)})` : '';
  const join = fb ? ` · 가입 ${fb.signups}` : '';
  return `[주간 정리] ${day}${visit}${join} · 의견 ${w.week} · 처리 전 ${w.unhandled}`;
}

/**
 * @param {{fb?: object, dev?: object, prev?: object}} [extra] 가입·개발 요약과 지난주 숫자
 */
export function weeklyBody(w, end, mention, ga, extra = {}) {
  const { fb, dev, prev } = extra;
  const { summary, actions } = weeklyInsights({ w, ga, fb, dev, prev });
  return [
    `${mention ? `@${mention} ` : ''}지난 7일 정리입니다.`,
    '',
    `기간: ${kst(w.start)} ~ ${kst(end)} (한국 시간)`,
    '',
    '## 한눈에',
    '',
    ...summary.map((s) => `- ${s}`),
    '',
    ...(actions.length ? ['## 해 볼 만한 것', '', ...actions.map((a) => `- [ ] ${a}`), ''] : []),
    ...gaLines(ga),
    ...(dev?.toDev.length ? ['## 이번 주 dev에 들어간 변경', '', ...dev.toDev.slice(0, 15).map((p) => `- #${p.number} ${p.title}`), ''] : []),
    ...(w.ranking.length
      ? ['## 의견', '', '| 순위 | 주제 | 개수 |', '|---:|---|---:|', ...w.ranking.map(([k, n], i) => `| ${i + 1} | ${feedbackName(k)} | ${n} |`), '', '같은 글은 한 번만 셌어요. 내용은 앱의 계정 메뉴 → 운영자 화면에서 볼 수 있어요.', '']
      : []),
    '_매주 월요일 자동으로 만들어지는 이슈입니다(`.github/workflows/weekly_digest.yml`). 이전 주간 정리는 자동으로 닫힙니다._',
    statsComment(fb, dev),
  ].join('\n');
}
