// web/local_models.js
//
// 오픈 모델(Apache·MIT)을 이 브라우저에서 돌립니다. 앱은 이 파일만 가지고 있고,
// 라이브러리(Transformers.js)와 모델 가중치는 사용자가 모델 탭에서 고를 때 처음 받습니다.
// - 라이브러리: cdn.jsdelivr.net (버전 고정)
// - 가중치: huggingface.co (브라우저 Cache Storage "transformers-cache"에 보관)
// 파일은 이 기기 밖으로 나가지 않습니다. 앱(Dart)은 local_model_engine_web.dart에서 이 모듈을 불러 씁니다.
const LIB = 'https://cdn.jsdelivr.net/npm/@huggingface/transformers@3.8.1/dist/transformers.min.js';
const CACHE = 'transformers-cache';

let libPromise = null;
const pipes = new Map();

function lib() {
  if (!libPromise) {
    libPromise = import(LIB).then((t) => {
      t.env.allowLocalModels = false;
      t.env.useBrowserCache = true;
      return t;
    });
    libPromise.catch(() => {
      libPromise = null;
    });
  }
  return libPromise;
}

// 작업·모델마다 한 번만 불러옵니다. 받는 중이면 진행(받은 바이트, 전체 바이트)을 알려 줍니다.
function pipe(task, repo, onProgress) {
  const key = task + '|' + repo;
  let p = pipes.get(key);
  if (!p) {
    const files = new Map();
    p = lib().then((t) =>
      t.pipeline(task, repo, {
        device: 'wasm',
        dtype: 'q8',
        progress_callback: (e) => {
          if (!onProgress || !e || !e.file) return;
          if (e.status !== 'progress' && e.status !== 'done') return;
          const f = files.get(e.file) || { loaded: 0, total: 0 };
          if (e.status === 'progress') {
            f.loaded = e.loaded || f.loaded;
            f.total = e.total || f.total;
          } else {
            f.loaded = f.total;
          }
          files.set(e.file, f);
          let loaded = 0;
          let total = 0;
          for (const v of files.values()) {
            loaded += v.loaded;
            total += v.total;
          }
          onProgress(loaded, total);
        },
      }),
    );
    pipes.set(key, p);
    p.catch(() => pipes.delete(key));
  }
  return p;
}

export async function load(task, repo, onProgress) {
  await pipe(task, repo, onProgress);
}

// 메모리의 모델을 내리고, 받아 둔 파일을 지웁니다.
export async function remove(repo) {
  for (const [k, p] of [...pipes]) {
    if (!k.endsWith('|' + repo)) continue;
    pipes.delete(k);
    try {
      const m = await p;
      if (m && m.dispose) await m.dispose();
    } catch (_) {
      // 불러오다 실패한 모델은 내릴 것이 없습니다.
    }
  }
  if (!('caches' in self)) return;
  const c = await caches.open(CACHE);
  for (const r of await c.keys()) {
    if (r.url.includes('/' + repo + '/')) await c.delete(r);
  }
}

async function image(bytes) {
  const t = await lib();
  return t.RawImage.fromBlob(new Blob([bytes]));
}

// 결과는 JSON 문자열로 돌려줍니다(앱에서 풀기 쉽게).
export async function classify(task, repo, bytes, labels) {
  const p = await pipe(task, repo);
  const out = await p(await image(bytes), labels, { hypothesis_template: 'a photo of {}.' });
  return JSON.stringify(out.map((o) => ({ label: o.label, score: o.score })));
}

// labels가 있으면 이름으로 찾기(zero-shot), 없으면 모델이 아는 물체(COCO)를 찾습니다. 상자는 이미지 크기 대비 0~1.
export async function detect(task, repo, bytes, labels, threshold) {
  const p = await pipe(task, repo);
  const img = await image(bytes);
  const opts = { threshold, percentage: true };
  let out = labels ? await p(img, labels, opts) : await p(img, opts);
  if (out.length && Array.isArray(out[0])) out = out[0];
  return JSON.stringify(out.map((o) => ({ label: o.label, score: o.score, box: o.box })));
}
