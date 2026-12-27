import { test } from 'node:test';
import assert from 'node:assert/strict';
import { windowStart, countEvents, hasEvents, issueTitle, issueBody } from './summary.mjs';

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
