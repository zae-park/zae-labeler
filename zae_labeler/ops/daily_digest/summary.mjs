// 이벤트를 세고 이슈 본문을 만드는 순수 함수들(테스트 대상).
// 저장소가 공개라서 이슈에는 개인정보(이름·이메일·프로젝트명)를 쓰지 않고 개수와 콘솔 링크만 씁니다.

export const PROJECT = 'zae-labeler';
export const LABEL = 'daily-digest';

const FEATURE_NAMES = { collab_data: '공동 작업 데이터 공유' };

/** 기간 시작: 마지막 알림 이슈를 만든 때. 없으면 24시간 전. */
export function windowStart(lastIssueAt, now) {
  const dayAgo = new Date(now.getTime() - 24 * 3600 * 1000);
  if (!lastIssueAt) return dayAgo;
  const t = new Date(lastIssueAt);
  return Number.isNaN(t.getTime()) || t > now ? dayAgo : t;
}

const after = (t, start, end) => t instanceof Date && !Number.isNaN(t.getTime()) && t > start && t <= end;

/**
 * @param {{users: Date[], requests: {feature: string, at: Date}[], shared: Date[], invites: Date[]}} raw
 */
export function countEvents(raw, start, end) {
  const byFeature = {};
  for (const r of raw.requests) {
    if (after(r.at, start, end)) byFeature[r.feature] = (byFeature[r.feature] || 0) + 1;
  }
  return {
    users: raw.users.filter((t) => after(t, start, end)).length,
    requests: byFeature,
    shared: raw.shared.filter((t) => after(t, start, end)).length,
    invites: raw.invites.filter((t) => after(t, start, end)).length,
    totalUsers: raw.users.length,
  };
}

export function hasEvents(c) {
  return c.users + c.shared + c.invites + Object.values(c.requests).reduce((a, b) => a + b, 0) > 0;
}

const kst = (d) =>
  new Intl.DateTimeFormat('ko-KR', { timeZone: 'Asia/Seoul', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hour12: false }).format(d);

export function issueTitle(c, end) {
  const parts = [];
  if (c.users) parts.push(`신규 가입 ${c.users}`);
  const req = Object.values(c.requests).reduce((a, b) => a + b, 0);
  if (req) parts.push(`기능 요청 ${req}`);
  if (c.shared) parts.push(`공유 프로젝트 ${c.shared}`);
  if (c.invites) parts.push(`초대 ${c.invites}`);
  const day = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' }).format(end);
  return `[알림] ${day} · ${parts.join(' · ')}`;
}

export function issueBody(c, start, end, mention) {
  const fs = (path) => `https://console.firebase.google.com/project/${PROJECT}/firestore/databases/-default-/data/~2F${path}`;
  const rows = [
    ['신규 가입', c.users, `https://console.firebase.google.com/project/${PROJECT}/authentication/users`],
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
    '',
    '기능 요청은 앱의 계정 메뉴 → 기능 요청 목록에서도 볼 수 있어요.',
    '저장소가 공개라서 이름·이메일·프로젝트명은 적지 않습니다. 자세한 내용은 콘솔에서 확인하세요.',
    '',
    '_매일 자동으로 만들어지는 이슈입니다(`.github/workflows/daily_digest.yml`). 이전 알림 이슈는 자동으로 닫힙니다._',
  ].join('\n');
}
