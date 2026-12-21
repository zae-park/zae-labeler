// 하루 한 번(GitHub Actions): 방문수를 모아 OUT_DIR에 뱃지 JSON과 누적 데이터를 씁니다.
// 환경 변수
//   GITHUB_REPOSITORY, TRAFFIC_TOKEN  저장소 트래픽(푸시 권한 있는 토큰 필요)
//   GA_PROPERTY_ID, GA_SERVICE_ACCOUNT  Google Analytics 4 속성 번호와 서비스 계정 키(JSON). 없으면 앱 방문자는 건너뜀
//   OUT_DIR  결과 폴더(이전 결과가 있으면 누적에 씀, 기본 ./out)
import { mkdirSync, readFileSync, writeFileSync, existsSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { badge, dayString, mergeDaily, sumSince } from './lib.mjs';

const repo = process.env.GITHUB_REPOSITORY;
const out = process.env.OUT_DIR || 'out';
mkdirSync(out, { recursive: true });

const readJson = (name, fallback) => {
  const p = join(out, name);
  try {
    return existsSync(p) ? JSON.parse(readFileSync(p, 'utf8')) : fallback;
  } catch {
    return fallback;
  }
};
const write = (name, data) => writeFileSync(join(out, name), JSON.stringify(data, null, 2) + '\n');

async function github(path) {
  const res = await fetch(`https://api.github.com${path}`, {
    headers: { authorization: `Bearer ${process.env.TRAFFIC_TOKEN}`, accept: 'application/vnd.github+json', 'x-github-api-version': '2022-11-28' },
  });
  if (!res.ok) throw new Error(`GitHub ${path}: ${res.status} ${await res.text()}`);
  return res.json();
}

async function repoTraffic() {
  if (!repo || !process.env.TRAFFIC_TOKEN) return console.log('::warning::TRAFFIC_TOKEN이 없어 저장소 방문수를 건너뜁니다.');
  const history = readJson('traffic.json', { views: {}, clones: {} });
  const [views, clones] = await Promise.all([github(`/repos/${repo}/traffic/views`), github(`/repos/${repo}/traffic/clones`)]);
  history.views = mergeDaily(history.views, views.views);
  history.clones = mergeDaily(history.clones, clones.clones);
  write('traffic.json', history);
  const since = dayString(new Date(Date.now() - 13 * 86400000));
  write('repo-views.json', badge('repo views', sumSince(history.views)));
  write('repo-views-14d.json', badge('repo views (14d)', sumSince(history.views, since)));
  // 클론 수는 CI(actions/checkout)가 대부분이라 뱃지로 쓰지 않고 기록만 남깁니다.
  rmSync(join(out, 'repo-clones.json'), { force: true });
  console.log('repo', { views: sumSince(history.views), clones: sumSince(history.clones) });
}

async function gaReport(client, property, startDate) {
  const res = await client.request({
    url: `https://analyticsdata.googleapis.com/v1beta/properties/${property}:runReport`,
    method: 'POST',
    data: { dateRanges: [{ startDate, endDate: 'today' }], metrics: [{ name: 'totalUsers' }, { name: 'screenPageViews' }] },
  });
  const v = res.data.rows?.[0]?.metricValues ?? [];
  return { users: Number(v[0]?.value ?? 0), views: Number(v[1]?.value ?? 0) };
}

async function appVisitors() {
  const property = process.env.GA_PROPERTY_ID;
  const key = process.env.GA_SERVICE_ACCOUNT;
  if (!property || !key) {
    // 설정 전: 뱃지가 깨지지 않도록 비어 있는 값(n/a)만 둡니다. 이전 값이 있으면 그대로 둡니다.
    for (const [name, label] of [
      ['app-users-30d.json', 'app users (30d)'],
      ['app-users.json', 'app users'],
      ['app-views.json', 'app page views'],
    ]) {
      if (!existsSync(join(out, name))) write(name, badge(label, null));
    }
    return console.log('::warning::GA_PROPERTY_ID 또는 서비스 계정 키가 없어 앱 방문자를 건너뜁니다.');
  }
  const { GoogleAuth } = await import('google-auth-library');
  const auth = new GoogleAuth({ credentials: JSON.parse(key), scopes: ['https://www.googleapis.com/auth/analytics.readonly'] });
  const client = await auth.getClient();
  const [d30, all] = await Promise.all([gaReport(client, property, '30daysAgo'), gaReport(client, property, '2020-01-01')]);
  write('app-users-30d.json', badge('app users (30d)', d30.users, 'orange'));
  write('app-users.json', badge('app users', all.users, 'orange'));
  write('app-views.json', badge('app page views', all.views, 'orange'));
  console.log('app', { d30, all });
}

const results = await Promise.allSettled([repoTraffic(), appVisitors()]);
let failed = false;
for (const r of results) {
  if (r.status === 'rejected') {
    failed = true;
    console.error(r.reason?.message || r.reason);
  }
}
write('updated.json', { updated_at: new Date().toISOString() });
if (failed) process.exitCode = 1;
