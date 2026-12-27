// 하루 한 번(GitHub Actions) 실행: Firebase에서 이벤트를 읽어 GitHub 이슈로 알립니다.
// 필요한 환경 변수
//   FIREBASE_SERVICE_ACCOUNT  서비스 계정 키 JSON(읽기 전용 권한)
//   GITHUB_TOKEN, GITHUB_REPOSITORY  Actions 기본 값
//   DIGEST_ASSIGNEE  알림 받을 GitHub 계정(기본: 저장소 소유자)
//   DRY_RUN=1  이슈를 만들지 않고 결과만 출력
import { initializeApp, cert } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { LABEL, windowStart, countEvents, hasEvents, issueTitle, issueBody } from './summary.mjs';

const repo = process.env.GITHUB_REPOSITORY;
const token = process.env.GITHUB_TOKEN;
const dry = process.env.DRY_RUN === '1';
const assignee = process.env.DIGEST_ASSIGNEE || (repo || '').split('/')[0];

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
  let page;
  do {
    const r = await getAuth().listUsers(1000, page);
    for (const u of r.users) users.push(new Date(u.metadata.creationTime));
    page = r.pageToken;
  } while (page);
  const db = getFirestore();
  // 문서 생성 시각(createTime)은 Firestore가 기록하므로 앱 필드에 의존하지 않습니다.
  const created = async (col) => (await db.collection(col).select().get()).docs.map((d) => d.createTime.toDate());
  const requests = (await db.collection('feature_requests').get()).docs.map((d) => {
    const at = d.get('requested_at');
    return { feature: d.get('feature') || 'unknown', at: at?.toDate ? at.toDate() : d.updateTime.toDate() };
  });
  // 의견: 종류·주제·시각만 읽습니다(글 내용은 공개 이슈에 쓰지 않음)
  const feedback = (await db.collection('feedback').select('kind', 'topic', 'created_at').get()).docs.map((d) => {
    const at = d.get('created_at');
    return { kind: d.get('kind') || 'other', topic: d.get('topic') || '', at: at?.toDate ? at.toDate() : d.createTime.toDate() };
  });
  return { users, requests, feedback, shared: await created('shared_projects'), invites: await created('invites') };
}

async function main() {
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
  for (const old of open.filter((i) => i.state === 'open' && !i.pull_request)) {
    await gh('PATCH', `/repos/${repo}/issues/${old.number}`, { state: 'closed', state_reason: 'completed' });
  }
}

main().catch((e) => {
  console.error(e.message || e);
  process.exit(1);
});
