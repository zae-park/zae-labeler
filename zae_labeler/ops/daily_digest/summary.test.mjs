import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  windowStart,
  countEvents,
  hasEvents,
  issueTitle,
  issueBody,
  weeklySummary,
  hasWeekly,
  weeklyTitle,
  weeklyBody,
  gaSummary,
  weeklyFirebase,
  weeklyDev,
  weeklyInsights,
  readStats,
  sourceGroup,
  publicPath,
} from './summary.mjs';

const now = new Date('2026-12-21T00:10:00Z');
const h = (n) => new Date(now.getTime() - n * 3600 * 1000);

test('기간: 마지막 이슈 시각부터, 없거나 이상하면 24시간 전부터', () => {
  assert.deepEqual(windowStart(null, now), h(24));
  assert.deepEqual(windowStart('2026-12-18T00:00:00Z', now), new Date('2026-12-18T00:00:00Z'));
  assert.deepEqual(windowStart('nope', now), h(24));
  assert.deepEqual(windowStart('2027-01-01T00:00:00Z', now), h(24));
});

test('개수: 기간 안의 것만, 기능별로', () => {
  const c = countEvents(
    {
      users: [h(1), h(23), h(30)],
      requests: [{ feature: 'collab_data', at: h(2) }, { feature: 'collab_data', at: h(40) }, { feature: 'x', at: h(3) }],
      shared: [h(5)],
      invites: [],
    },
    h(24),
    now,
  );
  assert.equal(c.users, 2);
  assert.equal(c.totalUsers, 3);
  assert.deepEqual(c.requests, { collab_data: 1, x: 1 });
  assert.equal(c.shared, 1);
  assert.equal(c.invites, 0);
  assert.ok(hasEvents(c));
  assert.ok(!hasEvents({ users: 0, requests: {}, shared: 0, invites: 0 }));
});

test('이슈: 제목은 한국 날짜와 요약, 본문에 개인정보 없이 개수와 링크', () => {
  const c = { users: 2, requests: { collab_data: 1 }, shared: 0, invites: 1, totalUsers: 10 };
  assert.equal(issueTitle(c, now), '[알림] 2026-12-21 · 신규 가입 2 · 기능 요청 1 · 초대 1');
  const b = issueBody(c, h(24), now, 'someone');
  assert.match(b, /^@someone /);
  assert.match(b, /\| 신규 가입 \| 2 \|/);
  assert.match(b, /공동 작업 데이터 공유 \| 1/);
  assert.doesNotMatch(b, /공유 프로젝트/);
  assert.match(b, /전체 가입자: 10명/);
});

test('의견: 종류·주제별로 세고, 내용 없이 개수만 알린다', () => {
  const c = countEvents(
    {
      users: [],
      requests: [],
      feedback: [
        { kind: 'feature', topic: 'desktop_drive', at: h(1) },
        { kind: 'feature', topic: 'desktop_drive', at: h(2) },
        { kind: 'problem', topic: '', at: h(3) },
        { kind: 'feature', topic: '', at: h(48) },
      ],
      shared: [],
      invites: [],
    },
    h(24),
    now,
  );
  assert.deepEqual(c.feedback, { 'feature:desktop_drive': 2, problem: 1 });
  assert.ok(hasEvents(c));
  assert.equal(issueTitle(c, now), '[알림] 2026-12-21 · 의견 3');
  const b = issueBody(c, h(24), now, '');
  assert.match(b, /\| 의견: 기능 요청 · 데스크톱 Drive \| 2 \|/);
  assert.match(b, /\| 의견: 불편·문제 \| 1 \|/);
  assert.match(b, /feedback\)/);
});

test('의견: 같은 글은 한 번만 세고(중복 알림 방지), 익명 의견 수를 따로 알린다', () => {
  const c = countEvents(
    {
      users: [],
      requests: [],
      feedback: [
        { kind: 'feature', topic: 'export_format', at: h(1), same: 'a', guest: true },
        { kind: 'feature', topic: 'export_format', at: h(2), same: 'a', guest: true },
        { kind: 'feature', topic: 'export_format', at: h(3), same: 'b' },
      ],
      shared: [],
      invites: [],
    },
    h(24),
    now,
  );
  assert.deepEqual(c.feedback, { 'feature:export_format': 2 });
  assert.equal(c.feedbackSame, 1);
  assert.equal(c.feedbackGuest, 1);
  const b = issueBody({ ...c, totalUsers: 3 }, h(24), now, '');
  assert.match(b, /로그인하지 않고 보낸 의견: 1건/);
  assert.match(b, /1건은 한 번만 셌어요/);
});

test('주간 정리: 7일 주제별 순위, 처리 전 의견 수와 가장 오래된 날', () => {
  const d = (n) => new Date(now.getTime() - n * 24 * 3600 * 1000);
  const w = weeklySummary(
    [
      { kind: 'feature', topic: 'export_format', at: d(1), same: 'x' },
      { kind: 'feature', topic: 'export_format', at: d(2), same: 'y' },
      { kind: 'feature', topic: 'export_format', at: d(2), same: 'y' },
      { kind: 'problem', topic: '', at: d(3), same: 'z', status: 'planned' },
      { kind: 'feature', topic: '', at: d(20), same: 'old' },
      { kind: 'other', topic: '', at: d(30), same: 'done', status: 'done', reply: 'ok' },
    ],
    now,
  );
  assert.equal(w.week, 3);
  assert.deepEqual(w.ranking, [['feature:export_format', 2], ['problem', 1]]);
  assert.equal(w.unhandled, 4, '상태·답이 없는 것(같은 글 포함)');
  assert.equal(w.oldestDays, 20);
  assert.ok(hasWeekly(w));
  assert.equal(weeklyTitle(w, now), '[주간 정리] 2026-12-21 · 의견 3 · 처리 전 4');
  const b = weeklyBody(w, now, 'me');
  assert.match(b, /\| 1 \| 기능 요청 · 내보내기 형식 \| 2 \|/);
  assert.match(b, /가장 오래된 것 20일 전/);
  assert.match(b, /- \[ \] 처리 전 의견 4건 중 가장 오래된 것이 20일/, '오래된 처리 전 의견은 할 일로');
  assert.doesNotMatch(b, /@/.test('') ? /x/ : /이메일/);
  assert.ok(!hasWeekly(weeklySummary([], now)));
});

test('주간 방문: 출처 묶음(AI·검색·GitHub·직접), 공개해도 되는 주소만, 전 주 대비', () => {
  assert.equal(sourceGroup('chatgpt.com'), 'ai');
  assert.equal(sourceGroup('gemini.google.com'), 'ai');
  assert.equal(sourceGroup('perplexity.ai'), 'ai');
  assert.equal(sourceGroup('google'), 'search');
  assert.equal(sourceGroup('m.search.naver.com'), 'search');
  assert.equal(sourceGroup('github.com'), 'github');
  assert.equal(sourceGroup('(direct)'), 'direct');
  assert.equal(sourceGroup('example.org'), 'other');
  assert.equal(publicPath('/'), '/');
  assert.equal(publicPath('/ko/features/box/'), '/ko/features/box/');
  assert.equal(publicPath('/share/abc?x=1'), '(그 밖의 주소)');

  const ga = gaSummary({
    users: 12,
    prevUsers: 8,
    views: 40,
    pages: [['/', 20], ['/ko/', 8], ['/invite/XYZ', 3], ['/weird path', 2]],
    sources: [['google', 5], ['chatgpt.com', 3], ['perplexity.ai', 1], ['(direct)', 6], ['github.com', 2]],
  });
  assert.deepEqual(ga.groups[0], ['direct', 6]);
  assert.deepEqual(ga.ai, [['chatgpt.com', 3], ['perplexity.ai', 1]]);
  assert.deepEqual(ga.pages, [['/', 20], ['/ko/', 8], ['(그 밖의 주소)', 5]]);

  const w = weeklySummary([], now);
  assert.ok(hasWeekly(w, ga), '의견이 없어도 방문이 있으면 보냄');
  assert.equal(weeklyTitle(w, now, ga), '[주간 정리] 2026-12-21 · 방문자 12(+4) · 의견 0 · 처리 전 0');
  const b = weeklyBody(w, now, '', ga);
  assert.match(b, /방문자 12명\(그 전 주 8명, \+50%\)/);
  assert.match(b, /## 한눈에/);
  assert.doesNotMatch(b, /## 의견/, '의견이 없으면 의견 표를 숨김');
  assert.match(b, /\| AI 답변 \| 4 \|/);
  assert.match(b, /AI 답변에서 온 방문: chatgpt\.com 3, perplexity\.ai 1/);
  assert.doesNotMatch(b, /XYZ/);
  assert.match(weeklyBody(w, now, '', { error: 'x' }), /방문 수를 읽지 못했어요/);
});

test('주간 한눈에: 4주 흐름·신규/재방문·머문 시간, 가입 전환, 개발, 숨긴 숫자로 스타 변화', () => {
  const d = (n) => new Date(now.getTime() - n * 24 * 3600 * 1000);
  const ga = gaSummary({
    users: 6,
    views: 9,
    newUsers: 5,
    sessions: 7,
    engagementSec: 60,
    engagementRate: 0.4,
    trend: [0, 2, 1, 6],
    pages: [['/', 9]],
    sources: [['(direct)', 7]],
    devices: [['desktop', 4], ['mobile', 2]],
    countries: [['South Korea', 5], ['(not set)', 1]],
  });
  assert.equal(ga.prevUsers, 1);
  assert.equal(ga.avgEngageSec, 10);
  const fb = weeklyFirebase(
    { users: [d(1), d(10), d(30)], shared: [d(2)], invites: [], requests: [{ feature: 'x', at: d(3) }] },
    now,
  );
  assert.deepEqual(fb, { signups: 1, prevSignups: 1, totalUsers: 3, shared: 1, invites: 0, requests: 1 });
  const iso = (n) => d(n).toISOString();
  const dev = weeklyDev(
    [
      { number: 3, title: '모델 탭', base: 'dev', merged_at: iso(1) },
      { number: 2, title: '사이드 메뉴', base: 'dev', merged_at: iso(2) },
      { number: 4, title: '배포', base: 'release', merged_at: iso(1) },
      { number: 1, title: '닫기만', base: 'dev', merged_at: null },
      { number: 0, title: '옛날', base: 'dev', merged_at: iso(20) },
    ],
    now,
    { stars: 12, forks: 1 },
  );
  assert.deepEqual(dev.toDev.map((p) => p.number), [2, 3]);
  assert.equal(dev.deploys, 1);

  const w = weeklySummary([], now);
  const { summary, actions } = weeklyInsights({ w, ga, fb, dev, prev: { stars: 10 } });
  const text = summary.join('\n');
  assert.match(text, /4주 흐름: 0 → 2 → 1 → 6/);
  assert.match(text, /수가 작아/);
  assert.match(text, /처음 온 사람 5명, 다시 온 사람 1명/);
  assert.match(text, /머문 시간 평균 10초/);
  assert.match(text, /가장 많이 들어온 길: 직접 방문\(100%\)/);
  assert.match(text, /새 가입 \*\*1명\*\*.*처음 온 5명 중 가입 1명/);
  assert.match(text, /공유 프로젝트 1개, 기능 요청 1건/);
  assert.match(text, /운영 배포 1번 · GitHub 스타 12\(\+2\)/);
  assert.ok(actions.some((a) => /Search Console/.test(a)), '검색·AI 유입이 없으면 색인 확인');
  assert.ok(actions.some((a) => /머문 시간/.test(a)), '머문 시간이 짧으면 첫 화면 개선');
  assert.ok(actions.length <= 3);

  const b = weeklyBody(w, now, '', ga, { fb, dev, prev: { stars: 10 } });
  assert.match(b, /- 기기: 컴퓨터 4, 휴대폰 2/);
  assert.match(b, /나라: South Korea 5$/m);
  assert.match(b, /- #2 사이드 메뉴\n- #3 모델 탭/);
  assert.deepEqual(readStats(b), { users: 3, stars: 12, forks: 1 });
  assert.equal(readStats('없음'), null);
  assert.equal(weeklyTitle(w, now, ga, fb), '[주간 정리] 2026-12-21 · 방문자 6(+5) · 가입 1 · 의견 0 · 처리 전 0');
  assert.ok(hasWeekly(w, null, { dev }), '방문·의견이 없어도 개발 변경이 있으면 보냄');

  // 처음 온 사람이 많은데 가입이 없으면 할 일로
  const noJoin = weeklyInsights({ w, ga: { ...ga, newUsers: 8 }, fb: { ...fb, signups: 0 } });
  assert.ok(noJoin.actions.some((a) => /가입은 없었어요/.test(a)));
});
