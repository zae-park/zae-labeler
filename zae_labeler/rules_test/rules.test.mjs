// Firestore / Storage 보안 규칙 테스트 (Firebase 에뮬레이터)
//
// 실행: cd zae_labeler/rules_test && npm install && npm test
// (firebase emulators:exec가 에뮬레이터를 띄운 뒤 node --test로 이 파일을 실행합니다)
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, getDocs, collection, setDoc } from 'firebase/firestore';
import { deleteObject, getBytes, ref, uploadBytes } from 'firebase/storage';

const PROJECT_ID = 'demo-zae-labeler';
const ALICE = 'alice';
const BOB = 'bob';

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

// 앱이 실제로 쓰는 Storage 경로
const dataObj = (ctx, uid = ALICE) => ref(ctx.storage(), `users/${uid}/projects/p1/data/1700000000000_a.png`);
const labelsJson = (ctx, uid = ALICE) => ref(ctx.storage(), `users/${uid}/projects/p1/labels/latest.json`);
const bytes = (n) => new Uint8Array(n);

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
