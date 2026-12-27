// 이벤트를 세고 이슈 본문을 만드는 순수 함수들(테스트 대상).
// 저장소가 공개라서 이슈에는 개인정보(이름·이메일·프로젝트명)를 쓰지 않고 개수와 콘솔 링크만 씁니다.

export const PROJECT = 'zae-labeler';
export const LABEL = 'daily-digest';

const FEATURE_NAMES = { collab_data: '공동 작업 데이터 공유' };
const FEEDBACK_KINDS = { feature: '기능 요청', problem: '불편·문제', other: '기타' };
const FEEDBACK_TOPICS = {
  desktop_drive: '데스크톱 Drive',
  ai: 'AI',
  data_format: '데이터 형식',
  export_format: '내보내기 형식',
  import_format: '예측 가져오기 형식',
  labeling_mode: '라벨링 종류',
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
 * @param {{users: Date[], requests: {feature: string, at: Date}[], feedback?: {kind: string, topic: string, at: Date}[], shared: Date[], invites: Date[]}} raw
 */
export function countEvents(raw, start, end) {
  const byFeature = {};
  for (const r of raw.requests) {
    if (after(r.at, start, end)) byFeature[r.feature] = (byFeature[r.feature] || 0) + 1;
  }
  // 의견: "종류" 또는 "종류 · 주제"별 개수
  const feedback = {};
  for (const f of raw.feedback || []) {
    if (!after(f.at, start, end)) continue;
    const key = f.topic ? `${f.kind}:${f.topic}` : f.kind;
    feedback[key] = (feedback[key] || 0) + 1;
  }
  return {
    users: raw.users.filter((t) => after(t, start, end)).length,
    requests: byFeature,
    feedback,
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
    '',
    '의견과 기능 요청 내용은 앱의 계정 메뉴 → 운영자 화면에서 볼 수 있어요.',
    '저장소가 공개라서 이름·이메일·프로젝트명은 적지 않습니다. 자세한 내용은 콘솔에서 확인하세요.',
    '',
    '_매일 자동으로 만들어지는 이슈입니다(`.github/workflows/daily_digest.yml`). 이전 알림 이슈는 자동으로 닫힙니다._',
  ].join('\n');
}
