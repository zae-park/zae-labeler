// 순수 함수들(테스트 대상): 트래픽 누적, 숫자 줄여 쓰기, shields.io 엔드포인트 JSON.

/**
 * GitHub 트래픽은 최근 14일만 주므로, 날짜별로 기록해 두고 합칩니다.
 * 같은 날짜는 새 값(공식 값)으로 덮어씁니다.
 * @param {Record<string, {count: number, uniques: number}>} history
 * @param {{timestamp: string, count: number, uniques: number}[]} recent
 */
export function mergeDaily(history, recent) {
  const out = { ...history };
  for (const d of recent) out[d.timestamp.slice(0, 10)] = { count: d.count, uniques: d.uniques };
  return Object.fromEntries(Object.entries(out).sort(([a], [b]) => a.localeCompare(b)));
}

export function sumSince(history, sinceDay) {
  let count = 0;
  for (const [day, v] of Object.entries(history)) if (!sinceDay || day >= sinceDay) count += v.count;
  return count;
}

export function compact(n) {
  if (n < 1000) return String(n);
  const units = [
    [1e9, 'b'],
    [1e6, 'm'],
    [1e3, 'k'],
  ];
  for (const [v, s] of units) {
    if (n >= v) {
      const x = n / v;
      return `${x >= 100 ? Math.round(x) : Math.round(x * 10) / 10}${s}`;
    }
  }
  return String(n);
}

/** shields.io endpoint 형식 */
export function badge(label, value, color = 'blue') {
  return { schemaVersion: 1, label, message: value == null ? 'n/a' : compact(value), color: value == null ? 'lightgrey' : color };
}

export function dayString(d) {
  return d.toISOString().slice(0, 10);
}
