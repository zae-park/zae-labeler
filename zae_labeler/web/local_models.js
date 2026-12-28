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

// 여러 파일을 받는 진행을 합쳐서 (받은 바이트, 전체 바이트)로 알려 줍니다.
function tracker(onProgress) {
  const files = new Map();
  return (e) => {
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
  };
}

// 작업·모델마다 한 번만 불러옵니다.
function remember(key, make) {
  let p = pipes.get(key);
  if (!p) {
    p = make();
    pipes.set(key, p);
    p.catch(() => pipes.delete(key));
  }
  return p;
}

function pipe(task, repo, onProgress) {
  return remember(task + '|' + repo, () =>
    lib().then((t) => t.pipeline(task, repo, { device: 'wasm', dtype: 'q8', progress_callback: tracker(onProgress) })),
  );
}

// SAM: 이미지 분석(인코더)과 점 → 영역(디코더)을 나눠 쓰므로 파이프라인 대신 모델·전처리기를 직접 씁니다.
function sam(repo, onProgress) {
  return remember('sam|' + repo, async () => {
    const t = await lib();
    const cb = tracker(onProgress);
    const [model, processor] = await Promise.all([
      t.SamModel.from_pretrained(repo, { device: 'wasm', dtype: 'q8', progress_callback: cb }),
      t.AutoProcessor.from_pretrained(repo, { progress_callback: cb }),
    ]);
    return { t, model, processor, dispose: () => model.dispose() };
  });
}

export async function load(task, repo, onProgress) {
  if (task === 'sam') await sam(repo, onProgress);
  else await pipe(task, repo, onProgress);
}

// 메모리의 모델을 내리고, 받아 둔 파일을 지웁니다.
export async function remove(repo) {
  for (const [k, p] of [...pipes]) {
    if (!k.endsWith('|' + repo)) continue;
    if (embedded && embedded.repo === repo) embedded = null;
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

// 마지막으로 분석한 이미지(같은 이미지를 여러 번 누르면 분석을 다시 하지 않음)
let embedded = null;

// rgba(width×height) 이미지에서 (nx, ny) 점(0~1)의 물체 영역을 n×n 마스크(0/1)로 돌려줍니다.
export async function segment(repo, rgba, width, height, key, nx, ny, n) {
  const { t, model, processor } = await sam(repo);
  if (!embedded || embedded.repo !== repo || embedded.key !== key) {
    embedded = null;
    const rgb = new Uint8ClampedArray(width * height * 3);
    for (let i = 0, j = 0; i < width * height; i++, j += 4) {
      rgb[i * 3] = rgba[j];
      rgb[i * 3 + 1] = rgba[j + 1];
      rgb[i * 3 + 2] = rgba[j + 2];
    }
    const inputs = await processor(new t.RawImage(rgb, width, height, 3));
    const emb = await model.get_image_embeddings(inputs);
    embedded = { repo, key, inputs, emb };
  }
  const { inputs, emb } = embedded;
  const [rh, rw] = inputs.reshaped_input_sizes[0];
  const input_points = new t.Tensor('float32', new Float32Array([nx * rw, ny * rh]), [1, 1, 1, 2]);
  const input_labels = new t.Tensor('int64', BigInt64Array.from([1n]), [1, 1, 1]);
  const out = await model({ ...emb, input_points, input_labels });
  const masks = await processor.post_process_masks(out.pred_masks, inputs.original_sizes, inputs.reshaped_input_sizes);
  const m = masks[0];
  const [, k, H, W] = m.dims;
  // 후보 마스크 중 모델이 가장 자신 있는 것
  const scores = out.iou_scores.data;
  let best = 0;
  for (let i = 1; i < k; i++) if (scores[i] > scores[best]) best = i;
  // 칸마다 절반 이상 덮이면 칠합니다.
  const data = m.data;
  const off = best * H * W;
  const hit = new Uint32Array(n * n);
  const all = new Uint32Array(n * n);
  for (let y = 0; y < H; y++) {
    const cy = Math.min(n - 1, Math.floor((y * n) / H));
    for (let x = 0; x < W; x++) {
      const c = cy * n + Math.min(n - 1, Math.floor((x * n) / W));
      all[c]++;
      if (data[off + y * W + x]) hit[c]++;
    }
  }
  const mask = new Uint8Array(n * n);
  for (let i = 0; i < n * n; i++) mask[i] = all[i] > 0 && hit[i] * 2 >= all[i] ? 1 : 0;
  return mask;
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
