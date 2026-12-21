import { test } from 'node:test';
import assert from 'node:assert/strict';
import { badge, compact, mergeDaily, sumSince } from './lib.mjs';

test('트래픽 누적: 같은 날짜는 새 값으로, 날짜순 정렬', () => {
  const h = mergeDaily({ '2026-12-01': { count: 5, uniques: 2 }, '2026-12-10': { count: 1, uniques: 1 } }, [
    { timestamp: '2026-12-10T00:00:00Z', count: 3, uniques: 2 },
    { timestamp: '2026-12-11T00:00:00Z', count: 4, uniques: 3 },
  ]);
  assert.deepEqual(Object.keys(h), ['2026-12-01', '2026-12-10', '2026-12-11']);
  assert.equal(h['2026-12-10'].count, 3);
  assert.equal(sumSince(h), 12);
  assert.equal(sumSince(h, '2026-12-10'), 7);
});

test('숫자 줄여 쓰기와 뱃지 형식', () => {
  assert.equal(compact(999), '999');
  assert.equal(compact(1234), '1.2k');
  assert.equal(compact(123456), '123k');
  assert.equal(compact(2500000), '2.5m');
  assert.deepEqual(badge('repo views', 1500), { schemaVersion: 1, label: 'repo views', message: '1.5k', color: 'blue' });
  assert.equal(badge('x', null).message, 'n/a');
});
