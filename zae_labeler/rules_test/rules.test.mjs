// Firestore / Storage 보안 규칙 테스트 (Firebase 에뮬레이터)
//
// 실행: cd zae_labeler/rules_test && npm install && npm test
// (firebase emulators:exec가 에뮬레이터를 띄운 뒤 node --test로 이 파일을 실행합니다)
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { addDoc, arrayRemove, arrayUnion, collection, getCountFromServer, deleteDoc, deleteField, doc, getDoc, getDocs, query, serverTimestamp, setDoc, Timestamp, updateDoc, where, writeBatch } from 'firebase/firestore';
import { deleteObject, getBytes, ref, uploadBytes } from 'firebase/storage';

const PROJECT_ID = 'demo-zae-labeler';
const ALICE = 'alice';
const BOB = 'bob';
const CAROL = 'carol';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8080 },
    storage: { rules: readFileSync(new URL('../storage.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 9199 },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
});

const asAlice = () => env.authenticatedContext(ALICE);
const asBob = () => env.authenticatedContext(BOB);
const asCarol = () => env.authenticatedContext(CAROL);
const anon = () => env.unauthenticatedContext();

// 앱(CloudStorageHelper)이 실제로 쓰는 경로
const projectDoc = (ctx, uid = ALICE) => doc(ctx.firestore(), `users/${uid}/projects/p1`);
const labelDoc = (ctx, uid = ALICE) => doc(ctx.firestore(), `users/${uid}/projects/p1/labels/d1`);

describe('Firestore', () => {
  test('본인은 프로젝트·라벨을 읽고 쓰고 지울 수 있다', async () => {
    const db = asAlice();
    await assertSucceeds(setDoc(projectDoc(db), { name: 'P' }));
    await assertSucceeds(setDoc(labelDoc(db), { label_data: { label: 'cat' } }));
    await assertSucceeds(getDoc(projectDoc(db)));
    await assertSucceeds(getDocs(collection(db.firestore(), `users/${ALICE}/projects/p1/labels`)));
    await assertSucceeds(getDocs(collection(db.firestore(), `users/${ALICE}/projects`)));
    await assertSucceeds(deleteDoc(labelDoc(db)));
  });

  test('다른 사용자는 남의 데이터를 읽거나 쓸 수 없다', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(projectDoc(ctx), { name: 'P' });
      await setDoc(labelDoc(ctx), { label_data: {} });
    });
    const bob = asBob();
    await assertFails(getDoc(projectDoc(bob)));
    await assertFails(getDoc(labelDoc(bob)));
    await assertFails(getDocs(collection(bob.firestore(), `users/${ALICE}/projects`)));
    await assertFails(setDoc(projectDoc(bob), { name: 'hacked' }));
    await assertFails(setDoc(labelDoc(bob), { label_data: {} }));
    await assertFails(deleteDoc(projectDoc(bob)));
  });

  test('로그인하지 않으면 아무것도 읽거나 쓸 수 없다', async () => {
    const guest = anon();
    await assertFails(getDoc(projectDoc(guest)));
    await assertFails(setDoc(projectDoc(guest), { name: 'P' }));
    await assertFails(getDocs(collection(guest.firestore(), 'users')));
  });

  test('users/ 밖의 경로와 사용자 목록 조회는 막혀 있다', async () => {
    const db = asAlice();
    await assertFails(setDoc(doc(db.firestore(), 'public/x'), { a: 1 }));
    await assertFails(getDoc(doc(db.firestore(), 'public/x')));
    await assertFails(getDocs(collection(db.firestore(), 'users')));
  });
});

// 공동 작업: shared_projects/{pid}, invites/{code}
const CODE = 'abcdefghijklmnop1234';
const shared = (ctx, pid = 'sp1') => doc(ctx.firestore(), `shared_projects/${pid}`);
const bucket = (ctx, pid = 'sp1') => doc(ctx.firestore(), `shared_projects/${pid}/label_buckets/0`);
const invite = (ctx, code = CODE) => doc(ctx.firestore(), `invites/${code}`);
const inDays = (d) => Timestamp.fromMillis(Date.now() + d * 86400000);

const newShared = (uid = ALICE) => ({
  owner: uid,
  member_ids: [uid],
  roles: { [uid]: 'owner' },
  names: { [uid]: 'Alice' },
  project: { id: 'sp1', name: 'P' },
  label_layout: 'buckets_v1',
  label_buckets: 1,
});

// 앨리스 소유, 밥은 편집자
async function seedShared({ bobRole = 'editor', withInvite = null } = {}) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const d = newShared();
    if (bobRole) {
      d.member_ids.push(BOB);
      d.roles[BOB] = bobRole;
      d.names[BOB] = 'Bob';
    }
    await setDoc(shared(ctx), d);
    await setDoc(bucket(ctx), { labels: {} });
    if (withInvite) await setDoc(invite(ctx), { project: 'sp1', project_name: 'P', created_by: ALICE, ...withInvite });
  });
}

const joinAs = (ctx, uid, role, code = CODE) =>
  updateDoc(shared(ctx), { member_ids: arrayUnion(uid), [`roles.${uid}`]: role, [`names.${uid}`]: uid, join_code: code });

describe('공동 작업 프로젝트', () => {
  test('만든 사람이 유일한 소유자일 때만 만들 수 있다', async () => {
    await assertSucceeds(setDoc(shared(asAlice()), newShared()));
    await assertFails(setDoc(shared(asBob(), 'sp2'), { ...newShared(BOB), member_ids: [BOB, ALICE], roles: { [BOB]: 'owner', [ALICE]: 'editor' } }));
    await assertFails(setDoc(shared(asBob(), 'sp3'), newShared(ALICE)));
  });

  test('멤버만 읽고, 내 공유 프로젝트 목록을 조회할 수 있다', async () => {
    await seedShared();
    await assertSucceeds(getDoc(shared(asBob())));
    await assertSucceeds(getDoc(bucket(asBob())));
    await assertSucceeds(getDocs(query(collection(asBob().firestore(), 'shared_projects'), where('member_ids', 'array-contains', BOB))));
    await assertFails(getDoc(shared(asCarol())));
    await assertFails(getDoc(bucket(asCarol())));
    await assertFails(getDocs(collection(asCarol().firestore(), 'shared_projects')));
    await assertFails(getDoc(shared(anon())));
  });

  test('편집자는 내용·라벨을 쓰지만 멤버·권한은 못 바꾼다', async () => {
    await seedShared();
    const bob = asBob();
    await assertSucceeds(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P2' }, label_buckets: 2 }));
    await assertSucceeds(setDoc(bucket(bob), { labels: { d1: { data_id: 'd1' } } }));
    await assertSucceeds(updateDoc(shared(bob), { 'data_files.d1': 1024 }));
    await assertFails(updateDoc(shared(bob), { [`roles.${BOB}`]: 'owner' }));
    await assertFails(updateDoc(shared(bob), { member_ids: arrayUnion(CAROL), [`roles.${CAROL}`]: 'editor' }));
    await assertFails(deleteDoc(shared(bob)));
  });

  test('보기 권한은 읽기만 한다', async () => {
    await seedShared({ bobRole: 'viewer' });
    const bob = asBob();
    await assertSucceeds(getDoc(bucket(bob)));
    await assertFails(setDoc(bucket(bob), { labels: {} }));
    await assertFails(updateDoc(shared(bob), { project: { id: 'sp1', name: 'X' } }));
    await assertFails(updateDoc(shared(bob), { 'data_files.d1': 1 }));
    await assertSucceeds(updateDoc(shared(bob), { [`names.${BOB}`]: 'Bobby' }));
    await assertFails(updateDoc(shared(bob), { [`names.${ALICE}`]: 'x' }));
  });

  test('소유자는 권한을 바꾸고 멤버를 내보내고 프로젝트를 지울 수 있다(소유자 넘기기는 불가)', async () => {
    await seedShared();
    const alice = asAlice();
    await assertSucceeds(updateDoc(shared(alice), { [`roles.${BOB}`]: 'viewer' }));
    await assertFails(updateDoc(shared(alice), { owner: BOB, [`roles.${BOB}`]: 'owner', [`roles.${ALICE}`]: 'editor' }));
    await assertFails(updateDoc(shared(alice), { [`roles.${BOB}`]: 'admin' }));
    await assertFails(updateDoc(shared(alice), { member_ids: arrayRemove(BOB) }), '권한 표와 멤버 목록이 어긋나면 거부');
    await assertSucceeds(updateDoc(shared(alice), { member_ids: arrayRemove(BOB), [`roles.${BOB}`]: deleteField(), [`names.${BOB}`]: deleteField() }));
    const b = writeBatch(alice.firestore());
    b.delete(bucket(alice));
    b.delete(shared(alice));
    await assertSucceeds(b.commit());
  });

  test('멤버는 자기 Google 이메일만 남기고, Drive 폴더·공유 상태는 소유자만 바꾼다', async () => {
    await seedShared({ bobRole: 'viewer' });
    const bob = asBob();
    await assertSucceeds(updateDoc(shared(bob), { [`emails.${BOB}`]: 'bob@example.com' }));
    await assertFails(updateDoc(shared(bob), { [`emails.${ALICE}`]: 'x@example.com' }));
    await assertFails(updateDoc(shared(bob), { [`emails.${BOB}`]: 'x'.repeat(400) }));
    await assertFails(updateDoc(shared(bob), { drive_folder: 'f1' }));
    await assertFails(updateDoc(shared(bob), { drive_shared: ['bob@example.com'] }));
    const alice = asAlice();
    await assertSucceeds(updateDoc(shared(alice), { drive_folder: 'f1', drive_public: true, drive_shared: ['bob@example.com'], data_files: { d1: 3 } }));
    await assertSucceeds(
      updateDoc(shared(bob), { member_ids: arrayRemove(BOB), [`roles.${BOB}`]: deleteField(), [`names.${BOB}`]: deleteField(), [`emails.${BOB}`]: deleteField() }),
    );
  });

  test('편집자는 스스로 나갈 수 있고, 소유자는 나갈 수 없다', async () => {
    await seedShared();
    await assertSucceeds(updateDoc(shared(asBob()), { member_ids: arrayRemove(BOB), [`roles.${BOB}`]: deleteField(), [`names.${BOB}`]: deleteField() }));
    await assertFails(updateDoc(shared(asAlice()), { member_ids: arrayRemove(ALICE), [`roles.${ALICE}`]: deleteField() }));
  });
});

describe('검수자·의견 불일치', () => {
  const dispute = (ctx, id = 'ZDE') => doc(ctx.firestore(), `shared_projects/sp1/disputes/${id}`);
  const open = (extra = {}) => ({
    item_id: 'd1',
    kind: 'conflict',
    status: 'open',
    entries: { [ALICE]: { label_data: { label: 'cat' } }, [BOB]: { label_data: { label: 'dog' } } },
    created_at: Timestamp.now(),
    updated_at: Timestamp.now(),
    ...extra,
  });

  test('검수자는 편집자처럼 라벨·내용을 쓰고 스스로 나갈 수 있다', async () => {
    await seedShared({ bobRole: 'reviewer' });
    const bob = asBob();
    await assertSucceeds(setDoc(bucket(bob), { labels: { d1: { data_id: 'd1' } } }));
    await assertSucceeds(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P2' } }));
    await assertFails(updateDoc(shared(bob), { [`roles.${BOB}`]: 'owner' }));
    await assertSucceeds(updateDoc(shared(bob), { member_ids: arrayRemove(BOB), [`roles.${BOB}`]: deleteField(), [`names.${BOB}`]: deleteField() }));
  });

  test('소유자는 검수자 권한을 주고 검수자 초대를 만들 수 있다', async () => {
    await seedShared();
    await assertSucceeds(updateDoc(shared(asAlice()), { [`roles.${BOB}`]: 'reviewer' }));
    const data = { project: 'sp1', project_name: 'P', role: 'reviewer', created_by: ALICE, expires_at: inDays(7) };
    await assertSucceeds(setDoc(invite(asAlice()), data));
  });

  test('편집자는 불일치를 "검수 대기"로만 기록하고, 확정·삭제는 소유자·검수자만 한다', async () => {
    await seedShared();
    const bob = asBob();
    await assertSucceeds(setDoc(dispute(bob), open()));
    await assertSucceeds(setDoc(dispute(bob), { entries: { [BOB]: { label_data: { label: 'bird' } } } }, { merge: true }));
    await assertFails(setDoc(dispute(bob), open({ status: 'resolved', resolved_by: BOB })), '편집자는 확정 불가');
    await assertSucceeds(setDoc(dispute(bob, 'CHK'), open({ kind: 'check', status: 'resolved', resolved_by: BOB, chosen: 'agree' })), '이중 라벨링 일치는 기록');
    await assertFails(setDoc(dispute(bob, 'CHK2'), open({ kind: 'conflict', status: 'resolved', resolved_by: BOB, chosen: 'agree' })));
    await assertFails(setDoc(dispute(bob), open({ extra: 1 })), '모르는 필드');
    await assertFails(deleteDoc(dispute(bob)));
    await assertFails(setDoc(dispute(asAlice()), open({ status: 'resolved', resolved_by: BOB })), '확정한 사람은 자기 자신');
    await assertSucceeds(setDoc(dispute(asAlice()), open({ status: 'resolved', resolved_by: ALICE, chosen: BOB, note: '개로 봅니다' })));
    await assertSucceeds(getDoc(dispute(bob)));
    await assertSucceeds(deleteDoc(dispute(asAlice())));
  });

  test('검수자는 확정하고, 보기 권한·멤버가 아닌 사람은 기록할 수 없다', async () => {
    await seedShared({ bobRole: 'reviewer' });
    await assertSucceeds(setDoc(dispute(asBob()), open({ status: 'resolved', resolved_by: BOB, chosen: ALICE })));
    await assertFails(getDoc(dispute(asCarol())));
    await assertFails(setDoc(dispute(asCarol(), 'X'), open()));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(shared(ctx), { [`roles.${BOB}`]: 'viewer' });
    });
    await assertSucceeds(getDoc(dispute(asBob())));
    await assertFails(setDoc(dispute(asBob(), 'Y'), open()));
  });
});

describe('검수 표시 보호', () => {
  const review = { approved: ['d1'], approved_fp: { d1: 'fp1' }, needs_fix: { d2: '고쳐 주세요' }, reviewed_by: { d1: ALICE, d2: ALICE }, ai_suggested: { d3: 'claude' } };
  const seedReview = async (bobRole) => {
    await seedShared({ bobRole });
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(shared(ctx), { project: { id: 'sp1', name: 'P', review } });
    });
  };

  test('편집자는 AI 초벌 표시만 바꾸고, 승인과 수정 필요는 못 바꾼다', async () => {
    await seedReview('editor');
    const bob = asBob();
    // 이름 바꾸기 + AI 초벌 지우기(초벌 기록으로 옮김): 승인 관련 키는 그대로
    await assertSucceeds(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P2', review: { ...review, ai_suggested: {}, ai_history: { d3: 'claude' } } } }));
    await assertFails(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P', review: { ...review, approved: ['d1', 'd3'] } } }), '스스로 승인 불가');
    await assertFails(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P', review: { ...review, needs_fix: {} } } }), '수정 필요 지우기 불가');
    await assertFails(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P', review: { ...review, approved_fp: { d1: 'other' } } } }), '승인 지문 바꾸기 불가');
    await assertFails(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P', review: { ...review, reviewed_by: { d1: BOB } } } }), '검수한 사람 바꾸기 불가');
    await assertFails(updateDoc(shared(bob), { project: { id: 'sp1', name: 'P' } }), '검수 기록 통째로 지우기 불가');
  });

  test('검수자와 소유자는 승인과 수정 필요를 바꾼다', async () => {
    await seedReview('reviewer');
    await assertSucceeds(updateDoc(shared(asBob()), { project: { id: 'sp1', name: 'P', review: { ...review, approved: ['d1', 'd2'], needs_fix: {}, reviewed_by: { d1: ALICE, d2: BOB } } } }));
    await assertSucceeds(updateDoc(shared(asAlice()), { project: { id: 'sp1', name: 'P', review: { approved: ['d1'] } } }));
  });
});

describe('검수 제출', () => {
  const sub = (ctx, uid) => doc(ctx.firestore(), `shared_projects/sp1/submissions/${uid}`);
  const body = (items) => ({ items, updated_at: serverTimestamp() });

  test('편집자는 자기 제출 문서만 쓰고, 멤버는 모두 읽는다', async () => {
    await seedShared();
    const bob = asBob();
    await assertSucceeds(setDoc(sub(bob, BOB), body({ d1: 'abc123def456' }), { merge: true }));
    await assertSucceeds(setDoc(sub(bob, BOB), { items: { d1: deleteField() }, updated_at: serverTimestamp() }, { merge: true }));
    await assertFails(setDoc(sub(bob, ALICE), body({ d1: 'x' })), '남의 제출 문서');
    await assertFails(setDoc(sub(bob, BOB), { ...body({}), extra: 1 }), '정해진 필드만');
    await assertSucceeds(getDocs(collection(asAlice().firestore(), 'shared_projects/sp1/submissions')));
    await assertSucceeds(getDoc(sub(bob, BOB)));
  });

  test('보기 권한·멤버가 아닌 사람은 제출할 수 없고, 남은 읽지 못한다', async () => {
    await seedShared({ bobRole: 'viewer' });
    await assertFails(setDoc(sub(asBob(), BOB), body({ d1: 'x' })));
    await assertSucceeds(getDoc(sub(asBob(), BOB)), '보기 권한도 읽기는 가능');
    await assertFails(setDoc(sub(asCarol(), CAROL), body({ d1: 'x' })));
    await assertFails(getDocs(collection(asCarol().firestore(), 'shared_projects/sp1/submissions')));
  });
});

describe('초대', () => {
  test('소유자만 초대를 만들고, 코드를 아는 사람은 읽을 수 있다(목록은 만든 사람만)', async () => {
    await seedShared();
    const data = { project: 'sp1', project_name: 'P', role: 'editor', created_by: ALICE, expires_at: inDays(7) };
    await assertSucceeds(setDoc(invite(asAlice()), data));
    await assertFails(setDoc(invite(asBob(), 'bbbbbbbbbbbbbbbbbbbb'), { ...data, created_by: BOB }), '편집자는 초대 불가');
    await assertFails(setDoc(invite(asAlice(), 'short'), data), '짧은 코드');
    await assertFails(setDoc(invite(asAlice(), 'cccccccccccccccccccc'), { ...data, role: 'owner' }));
    await assertFails(setDoc(invite(asAlice(), 'dddddddddddddddddddd'), { ...data, expires_at: inDays(90) }));
    await assertSucceeds(getDoc(invite(asCarol())));
    await assertFails(getDoc(invite(anon())));
    await assertFails(getDocs(collection(asCarol().firestore(), 'invites')));
    await assertSucceeds(getDocs(query(collection(asAlice().firestore(), 'invites'), where('created_by', '==', ALICE))));
    await assertFails(deleteDoc(invite(asCarol())));
    await assertSucceeds(deleteDoc(invite(asAlice())));
  });

  test('초대 코드로 적힌 권한 그대로 자기 자신만 참여한다', async () => {
    await seedShared({ bobRole: null, withInvite: { role: 'viewer', expires_at: inDays(7) } });
    const carol = asCarol();
    await assertFails(joinAs(carol, CAROL, 'editor'), '권한을 올려서 참여 불가');
    await assertFails(joinAs(carol, CAROL, 'viewer', 'wrongcodewrongcode00'), '없는 코드');
    await assertFails(
      updateDoc(shared(carol), { member_ids: arrayUnion(CAROL, BOB), [`roles.${CAROL}`]: 'viewer', [`roles.${BOB}`]: 'viewer', join_code: CODE }),
      '다른 사람까지 넣기 불가',
    );
    await assertFails(updateDoc(shared(carol), { member_ids: arrayUnion(CAROL), [`roles.${CAROL}`]: 'viewer', join_code: CODE, project: {} }));
    await assertSucceeds(joinAs(carol, CAROL, 'viewer'));
    await assertSucceeds(getDoc(shared(carol)));
    await assertFails(joinAs(carol, CAROL, 'editor'), '이미 멤버면 다시 참여해 권한을 바꿀 수 없음');
  });

  test('만료된 초대·다른 프로젝트의 초대로는 참여할 수 없다', async () => {
    await seedShared({ bobRole: null, withInvite: { role: 'editor', expires_at: inDays(-1) } });
    await assertFails(joinAs(asCarol(), CAROL, 'editor'));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(invite(ctx, 'otherprojectcode0000'), { project: 'sp9', role: 'editor', created_by: ALICE, expires_at: inDays(7) });
    });
    await assertFails(joinAs(asCarol(), CAROL, 'editor', 'otherprojectcode0000'));
  });
});

// 앱이 실제로 쓰는 Storage 경로
const dataObj = (ctx, uid = ALICE) => ref(ctx.storage(), `users/${uid}/projects/p1/data/1700000000000_a.png`);
const labelsJson = (ctx, uid = ALICE) => ref(ctx.storage(), `users/${uid}/projects/p1/labels/latest.json`);
const bytes = (n) => new Uint8Array(n);

describe('기능 스위치·기능 요청', () => {
  const req = (ctx, uid = BOB, feature = 'collab_data') => doc(ctx.firestore(), `feature_requests/${feature}_${uid}`);
  const body = (uid = BOB, extra = {}) => ({ feature: 'collab_data', uid, name: 'Bob', email: 'b@x.com', requested_at: Timestamp.now(), ...extra });

  test('누구나 기능 스위치를 읽지만 쓸 수 없다', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'app_config/features'), { collab_data: false, admins: [ALICE] }));
    await assertSucceeds(getDoc(doc(anon().firestore(), 'app_config/features')));
    await assertFails(setDoc(doc(asAlice().firestore(), 'app_config/features'), { collab_data: true }));
  });

  test('본인 이름으로만 요청하고, 본인과 운영자만 읽는다', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'app_config/features'), { admins: [ALICE] }));
    await assertSucceeds(setDoc(req(asBob()), body()));
    await assertSucceeds(setDoc(req(asBob()), body(BOB, { note: '영상 데이터도 필요해요' })), '다시 요청하면 덮어씀');
    await assertFails(setDoc(req(asBob(), CAROL), body(CAROL)), '남의 이름으로');
    await assertFails(setDoc(req(asBob(), BOB, 'other'), { ...body(), feature: 'other' }), '모르는 기능');
    await assertFails(setDoc(req(asBob()), body(BOB, { admin: true })), '모르는 필드');
    await assertFails(setDoc(req(anon(), BOB), body()));
    await assertSucceeds(getDoc(req(asBob())));
    await assertFails(getDoc(req(asCarol())));
    await assertFails(getDocs(collection(asBob().firestore(), 'feature_requests')));
    await assertSucceeds(getDocs(collection(asAlice().firestore(), 'feature_requests')));
    await assertSucceeds(deleteDoc(req(asAlice())));
  });
  test('의견: 로그인한 사용자가 본인 이름으로 보내고 본인 것만 읽으며, 운영자는 상태·답만 고치고 지운다', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'app_config/features'), { admins: [ALICE] }));
    const col = (ctx) => collection(ctx.firestore(), 'feedback');
    const fb = (uid = BOB, extra = {}) => ({ uid, kind: 'feature', text: '데스크톱에서도 Drive', created_at: serverTimestamp(), ...extra });
    const sent = await assertSucceeds(addDoc(col(asBob()), fb(BOB, { topic: 'desktop_drive', platform: 'windows', lang: 'ko' })));
    await assertFails(addDoc(col(asBob()), fb(CAROL)), '남의 이름으로');
    await assertFails(addDoc(col(anon()), fb()), '로그인 필요');
    await assertFails(addDoc(col(asBob()), fb(BOB, { kind: 'spam' })), '모르는 종류');
    await assertFails(addDoc(col(asBob()), fb(BOB, { text: '' })), '빈 글');
    await assertFails(addDoc(col(asBob()), fb(BOB, { text: 'x'.repeat(1001) })), '너무 긴 글');
    await assertFails(addDoc(col(asBob()), fb(BOB, { topic: 'nope' })), '모르는 주제');
    await assertFails(addDoc(col(asBob()), fb(BOB, { email: 'someone@else.com' })), '토큰과 다른 이메일');
    await assertFails(addDoc(col(asBob()), fb(BOB, { admin: true })), '모르는 필드');
    await assertFails(addDoc(col(asBob()), fb(BOB, { created_at: Timestamp.fromMillis(0) })), '서버 시각만');
    await assertSucceeds(addDoc(col(asBob()), fb(BOB, { topic: 'export_format' })));
    await assertSucceeds(addDoc(col(asCarol()), fb(CAROL)));
    const ref = (ctx) => doc(ctx.firestore(), `feedback/${sent.id}`);
    await assertSucceeds(getDoc(ref(asBob())), '보낸 사람은 읽음');
    await assertFails(getDoc(ref(asCarol())), '남은 읽지 못함');
    const mine = await assertSucceeds(getDocs(query(col(asBob()), where('uid', '==', BOB))));
    assert.equal(mine.size, 2);
    await assertFails(getDocs(query(col(asBob()), where('uid', '==', CAROL))), '남의 목록');
    await assertFails(getDocs(col(asBob())), '전체 목록');
    await assertFails(updateDoc(ref(asBob()), { text: 'x' }), '보낸 사람은 고치지 못함');
    await assertFails(updateDoc(ref(asBob()), { status: 'done', reply: '', updated_at: serverTimestamp() }), '보낸 사람은 상태를 못 바꿈');
    await assertFails(addDoc(col(asBob()), fb(BOB, { status: 'done' })), '만들 때 상태를 넣지 못함');
    await assertSucceeds(updateDoc(ref(asAlice()), { status: 'planned', reply: '다음 버전에 넣을게요', updated_at: serverTimestamp() }));
    await assertFails(updateDoc(ref(asAlice()), { status: 'nope', reply: '', updated_at: serverTimestamp() }), '모르는 상태');
    await assertFails(updateDoc(ref(asAlice()), { status: 'done', reply: 'x'.repeat(501), updated_at: serverTimestamp() }), '너무 긴 답');
    await assertFails(updateDoc(ref(asAlice()), { status: 'done', reply: '', text: 'changed', updated_at: serverTimestamp() }), '운영자도 글은 못 바꿈');
    assert.equal((await getDoc(ref(asBob()))).data().reply, '다음 버전에 넣을게요');
    await assertSucceeds(getDocs(col(asAlice())));
    await assertSucceeds(deleteDoc(doc(asAlice().firestore(), `feedback/${sent.id}`)));
  });

  test('의견: 같은 글은 한 번만(같은 id), 익명은 운영자가 켜야 하고 1분에 한 건', async () => {
    const GUEST = 'guest1';
    const asGuest = () => env.authenticatedContext(GUEST, { firebase: { sign_in_provider: 'anonymous' } });
    const body = (uid, extra = {}) => ({ uid, kind: 'feature', text: 'Add VOC export', created_at: serverTimestamp(), ...extra });
    const fbDoc = (ctx, id) => doc(ctx.firestore(), `feedback/${id}`);
    const limit = (ctx) => doc(ctx.firestore(), `feedback_limits/${GUEST}`);
    const anonSend = async (ctx, id, extra) => {
      const b = writeBatch(ctx.firestore());
      b.set(limit(ctx), { last_at: serverTimestamp() });
      b.set(fbDoc(ctx, id), body(GUEST, extra));
      return b.commit();
    };

    // 로그인 사용자: 같은 id로 두 번 보내면 두 번째는 덮어쓰기라 거부
    await assertSucceeds(setDoc(fbDoc(asBob(), `${BOB}_0000abcd`), body(BOB)));
    await assertFails(setDoc(fbDoc(asBob(), `${BOB}_0000abcd`), body(BOB)), '같은 글 다시');

    // 익명: 스위치가 꺼져 있으면 거부
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'app_config/features'), { admins: [ALICE] }));
    await assertFails(anonSend(asGuest(), `${GUEST}_00000001`), '스위치 꺼짐');
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'app_config/features'), { admins: [ALICE], anonymous_feedback: true }));
    await assertFails(setDoc(fbDoc(asGuest(), `${GUEST}_00000001`), body(GUEST)), '간격 기록 없이');
    await assertFails(anonSend(asGuest(), 'random-id'), '정해진 id만');
    await assertFails(anonSend(asGuest(), `${GUEST}_00000001`, { email: 'a@b.c' }), '익명은 이메일 없음');
    await assertSucceeds(anonSend(asGuest(), `${GUEST}_00000001`));
    await assertFails(anonSend(asGuest(), `${GUEST}_00000002`), '1분 안에 또');
    await assertSucceeds(getDoc(fbDoc(asGuest(), `${GUEST}_00000001`)), '본인 것은 읽음');
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), `feedback_limits/${GUEST}`), { last_at: Timestamp.fromMillis(Date.now() - 120000) }));
    await assertSucceeds(anonSend(asGuest(), `${GUEST}_00000002`), '1분 지나면');
    await assertFails(setDoc(limit(asBob()), { last_at: serverTimestamp() }), '남의 간격 문서');
  });

  test('운영자는 공유 프로젝트·초대 개수를 셀 수 있고, 다른 사용자는 전체를 볼 수 없다', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'app_config/features'), { admins: [CAROL] });
      await setDoc(shared(ctx), { owner: ALICE, member_ids: [ALICE], roles: { [ALICE]: 'owner' }, names: {}, updated_at: Timestamp.now() });
      await setDoc(invite(ctx), { project: 'sp1', role: 'editor', created_by: ALICE, expires_at: Timestamp.fromMillis(Date.now() + 86400000) });
    });
    const sharedCol = (ctx) => collection(ctx.firestore(), 'shared_projects');
    const inviteCol = (ctx) => collection(ctx.firestore(), 'invites');
    const n = async (q) => (await getCountFromServer(q)).data().count;
    assert.equal(await n(sharedCol(asCarol())), 1);
    assert.equal(await n(query(sharedCol(asCarol()), where('updated_at', '>=', Timestamp.fromMillis(Date.now() - 7 * 86400000)))), 1);
    assert.equal(await n(query(inviteCol(asCarol()), where('expires_at', '>', Timestamp.now()))), 1);
    await assertFails(getCountFromServer(sharedCol(asBob())), '운영자가 아니면 전체 목록 불가');
    await assertFails(getCountFromServer(inviteCol(asBob())));
    await assertFails(getCountFromServer(sharedCol(anon())));
  });
});

describe('Storage', () => {
  test('본인은 데이터 파일·라벨 스냅샷을 올리고 읽고 지울 수 있다', async () => {
    const s = asAlice();
    await assertSucceeds(uploadBytes(dataObj(s), bytes(16), { contentType: 'image/png' }));
    await assertSucceeds(uploadBytes(labelsJson(s), bytes(8), { contentType: 'application/json' }));
    await assertSucceeds(getBytes(dataObj(s)));
    await assertSucceeds(deleteObject(dataObj(s)));
  });

  test('다른 사용자·비로그인 사용자는 남의 파일에 접근할 수 없다', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await uploadBytes(dataObj(ctx), bytes(16));
    });
    await assertFails(getBytes(dataObj(asBob())));
    await assertFails(uploadBytes(dataObj(asBob()), bytes(4)));
    await assertFails(deleteObject(dataObj(asBob())));
    await assertFails(getBytes(dataObj(anon())));
    await assertFails(uploadBytes(dataObj(anon()), bytes(4)));
  });

  test('예전 비로그인 업로드 경로(users/guest)도 아무나 쓸 수 없다', async () => {
    await assertFails(uploadBytes(ref(anon().storage(), 'users/guest/projects/p1/data/x.png'), bytes(4)));
    await assertFails(uploadBytes(ref(asBob().storage(), 'users/guest/projects/p1/data/x.png'), bytes(4)));
  });

  test('100MB 이상 업로드는 거부된다', async () => {
    const s = asAlice();
    await assertSucceeds(uploadBytes(dataObj(s), bytes(1024 * 1024)));
    await assertFails(uploadBytes(dataObj(s), bytes(100 * 1024 * 1024)));
  });

  test('users/ 밖의 경로는 막혀 있다', async () => {
    const s = asAlice();
    await assertFails(uploadBytes(ref(s.storage(), 'public/x.png'), bytes(4)));
    await assertFails(uploadBytes(ref(s.storage(), 'data/x.png'), bytes(4)));
  });
});
