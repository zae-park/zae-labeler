// 하루 한 번(GitHub Actions) 실행: Firebase에서 이벤트를 읽어 GitHub 이슈로 알립니다.
// 필요한 환경 변수
//   FIREBASE_SERVICE_ACCOUNT  서비스 계정 키 JSON(읽기 전용 권한)
//   GITHUB_TOKEN, GITHUB_REPOSITORY  Actions 기본 값
//   DIGEST_ASSIGNEE  알림 받을 GitHub 계정(기본: 저장소 소유자)
//   DRY_RUN=1  이슈를 만들지 않고 결과만 출력
//   DIGEST_MODE=weekly  주간 정리(지난 7일 의견 주제별 순위·처리 전 의견 수)
import { initializeApp, cert } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { createHash } from 'node:crypto';
import {
  LABEL,
  WEEKLY_LABEL,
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
} from './summary.mjs';

const repo = process.env.GITHUB_REPOSITORY;
const token = process.env.GITHUB_TOKEN;
const dry = process.env.DRY_RUN === '1';
const assignee = process.env.DIGEST_ASSIGNEE || (repo || '').split('/')[0];
const weekly = process.env.DIGEST_MODE === 'weekly';

/** 같은 글인지 보는 값(앱과 같은 정리: 앞뒤 공백·대소문자·연속 공백 무시). 글은 이슈에 쓰지 않습니다. */
const sameKey = (kind, topic, text) =>
  createHash('sha1').update(`${kind}|${topic}|${String(text || '').trim().toLowerCase().replace(/\s+/g, ' ')}`).digest('hex').slice(0, 12);

async function gh(method, path, body) {
  const res = await fetch(`https://api.github.com${path}`, {
    method,
    headers: { authorization: `Bearer ${token}`, accept: 'application/vnd.github+json', 'x-github-api-version': '2022-11-28' },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (!res.ok) throw new Error(`GitHub ${method} ${path}: ${res.status} ${await res.text()}`);
  return res.status === 204 ? null : res.json();
}

async function readFirebase() {
  const sa = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT || 'null');
  if (!sa) throw new Error('FIREBASE_SERVICE_ACCOUNT 비밀 값이 없습니다.');
  initializeApp({ credential: cert(sa), projectId: sa.project_id });
  const users = [];
  const guests = new Set(); // 익명 계정(로그인하지 않고 의견을 보낸 기기)은 가입자로 세지 않음
  let page;
  do {
    const r = await getAuth().listUsers(1000, page);
    for (const u of r.users) {
      if (u.providerData.length === 0) guests.add(u.uid);
      else users.push(new Date(u.metadata.creationTime));
    }
    page = r.pageToken;
  } while (page);
  const db = getFirestore();
  // 문서 생성 시각(createTime)은 Firestore가 기록하므로 앱 필드에 의존하지 않습니다.
  const created = async (col) => (await db.collection(col).select().get()).docs.map((d) => d.createTime.toDate());
  const requests = (await db.collection('feature_requests').get()).docs.map((d) => {
    const at = d.get('requested_at');
    return { feature: d.get('feature') || 'unknown', at: at?.toDate ? at.toDate() : d.updateTime.toDate() };
  });
  // 의견: 종류·주제·시각·상태. 글은 같은 글을 가리는 데만 쓰고 공개 이슈에는 쓰지 않습니다.
  const feedback = (await db.collection('feedback').select('kind', 'topic', 'created_at', 'text', 'uid', 'status', 'reply').get()).docs.map((d) => {
    const at = d.get('created_at');
    const kind = d.get('kind') || 'other';
    const topic = d.get('topic') || '';
    return {
      kind,
      topic,
      at: at?.toDate ? at.toDate() : d.createTime.toDate(),
      same: sameKey(kind, topic, d.get('text')),
      guest: guests.has(d.get('uid')),
      status: d.get('status') || '',
      reply: d.get('reply') || '',
    };
  });
  return { users, requests, feedback, shared: await created('shared_projects'), invites: await created('invites') };
}

async function closeOld(list) {
  for (const old of list.filter((i) => i.state === 'open' && !i.pull_request)) {
    await gh('PATCH', `/repos/${repo}/issues/${old.number}`, { state: 'closed', state_reason: 'completed' });
  }
}

/** 지난 7일(어제까지) GA4 방문. GA_PROPERTY_ID가 없으면 건너뜁니다. 실패해도 의견 정리는 보냅니다. */
async function readGa() {
  const property = process.env.GA_PROPERTY_ID;
  const key = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!property || !key) return null;
  try {
    const { GoogleAuth } = await import('google-auth-library');
    const auth = new GoogleAuth({ credentials: JSON.parse(key), scopes: ['https://www.googleapis.com/auth/analytics.readonly'] });
    const client = await auth.getClient();
    const run = async (data) =>
      (await client.request({ url: `https://analyticsdata.googleapis.com/v1beta/properties/${property}:runReport`, method: 'POST', data })).data;
    const week = { startDate: '7daysAgo', endDate: 'yesterday' };
    const [totals, prev, pages, sources] = await Promise.all([
      run({ dateRanges: [week], metrics: [{ name: 'totalUsers' }, { name: 'screenPageViews' }] }),
      run({ dateRanges: [{ startDate: '14daysAgo', endDate: '8daysAgo' }], metrics: [{ name: 'totalUsers' }] }),
      run({ dateRanges: [week], dimensions: [{ name: 'pagePath' }], metrics: [{ name: 'screenPageViews' }], limit: 50 }),
      run({ dateRanges: [week], dimensions: [{ name: 'sessionSource' }], metrics: [{ name: 'sessions' }], limit: 100 }),
    ]);
    const num = (r, i = 0) => Number(r.rows?.[0]?.metricValues?.[i]?.value ?? 0);
    const rows = (r) => (r.rows ?? []).map((x) => [x.dimensionValues[0].value, Number(x.metricValues[0].value)]);
    return gaSummary({ users: num(totals), views: num(totals, 1), prevUsers: num(prev), pages: rows(pages), sources: rows(sources) });
  } catch (e) {
    console.error('GA:', e.message || e);
    return { error: 'GA 읽기 실패(Actions 기록 참고)' };
  }
}

async function mainWeekly() {
  const now = new Date();
  const [fb, ga] = await Promise.all([readFirebase(), readGa()]);
  const w = weeklySummary(fb.feedback, now);
  console.log(JSON.stringify({ week: w.week, unhandled: w.unhandled, ranking: w.ranking, ga }));
  if (!hasWeekly(w, ga)) return console.log('정리할 방문·의견이 없어 이슈를 만들지 않습니다.');
  const title = weeklyTitle(w, now, ga);
  const body = weeklyBody(w, now, assignee, ga);
  if (dry || !repo) return console.log(`${title}\n\n${body}`);
  const open = await gh('GET', `/repos/${repo}/issues?labels=${WEEKLY_LABEL}&state=open&per_page=5`);
  const made = await gh('POST', `/repos/${repo}/issues`, { title, body, labels: [WEEKLY_LABEL], assignees: assignee ? [assignee] : [] });
  console.log(`이슈를 만들었습니다: ${made.html_url}`);
  await closeOld(open);
}

async function main() {
  if (weekly) return mainWeekly();
  const now = new Date();
  const open = repo ? await gh('GET', `/repos/${repo}/issues?labels=${LABEL}&state=all&per_page=5&sort=created&direction=desc`) : [];
  const start = windowStart(open[0]?.created_at, now);
  const counts = countEvents(await readFirebase(), start, now);
  console.log(JSON.stringify({ start, end: now, counts }));
  if (!hasEvents(counts)) return console.log('새 이벤트가 없어 이슈를 만들지 않습니다.');
  const title = issueTitle(counts, now);
  const body = issueBody(counts, start, now, assignee);
  if (dry || !repo) return console.log(`${title}\n\n${body}`);
  const made = await gh('POST', `/repos/${repo}/issues`, { title, body, labels: [LABEL], assignees: assignee ? [assignee] : [] });
  console.log(`이슈를 만들었습니다: ${made.html_url}`);
  await closeOld(open);
}

main().catch((e) => {
  console.error(e.message || e);
  process.exit(1);
});
