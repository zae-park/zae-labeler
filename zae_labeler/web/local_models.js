// web/local_models.js
//
// 오픈 모델(Apache·MIT)을 이 브라우저에서 돌립니다. 앱은 이 파일만 가지고 있고,
// 라이브러리(Transformers.js)와 모델 가중치는 사용자가 모델 탭에서 고를 때 처음 받습니다.
// - 라이브러리: cdn.jsdelivr.net (버전 고정)
// - 가중치: huggingface.co (브라우저 Cache Storage "transformers-cache"에 보관)
// - 실행: WebGPU(그래픽카드)를 쓸 수 있고 켜 두었으면 WebGPU, 아니면 CPU(wasm).
//   WebGPU로 불러오거나 돌리다 실패하면 이번 세션은 CPU로 바꿔 다시 합니다.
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

// ── 실행 장치 ────────────────────────────────────────────────────────────────

let wantGpu = true;
let gpuOk = null; // null: 아직 모름

// 이 브라우저에서 WebGPU를 쓸 수 있는지(그래픽카드 어댑터를 받을 수 있는지).
export async function gpuAvailable() {
  if (gpuOk !== null) return gpuOk;
  try {
    gpuOk = !!(self.navigator && navigator.gpu && (await navigator.gpu.requestAdapter()));
  } catch (_) {
    gpuOk = false;
  }
  return gpuOk;
}

// WebGPU를 쓸지 정합니다. 바꾸면 불러 둔 모델을 내립니다(파일은 남김).
export async function setGpu(on) {
  if (wantGpu === on) return;
  wantGpu = on;
  await unload(() => true);
}

// 이 기기 정보: WebGPU, 그래픽카드 제조사·구조, 대략의 메모리(GB), 이 사이트가 더 쓸 수 있는 저장 공간(MB).
export async function deviceInfo() {
  const out = { gpu: await gpuAvailable(), gpuName: null, memoryGb: null, freeMb: null };
  try {
    if (out.gpu) {
      const a = await navigator.gpu.requestAdapter();
      const info = a && (a.info || (a.requestAdapterInfo && (await a.requestAdapterInfo())));
      if (info) out.gpuName = [info.vendor, info.architecture].filter(Boolean).join(' ') || null;
    }
  } catch (_) {
    // 제조사를 몰라도 됩니다.
  }
  if (typeof navigator.deviceMemory === 'number') out.memoryGb = navigator.deviceMemory;
  try {
    if (navigator.storage && navigator.storage.estimate) {
      const { quota, usage } = await navigator.storage.estimate();
      if (quota) out.freeMb = Math.max(0, Math.floor((quota - (usage || 0)) / (1024 * 1024)));
    }
  } catch (_) {
    // 저장 공간을 몰라도 됩니다.
  }
  return JSON.stringify(out);
}

// 받아 둔 모델을 작은 시험 이미지(회색 64×64)로 한 번 돌려 걸린 시간(ms)과 쓴 장치를 돌려줍니다.
export async function selfTest(task, repo) {
  const t = await lib();
  const w = 64;
  const rgb = new Uint8ClampedArray(w * w * 3).fill(128);
  const img = new t.RawImage(rgb, w, w, 3);
  return withDevice(async (dev) => {
    const start = performance.now();
    if (task === 'sam') {
      const { model, processor } = await sam(dev, repo);
      const inputs = await processor(img);
      const emb = await model.get_image_embeddings(inputs);
      const [rh, rw] = inputs.reshaped_input_sizes[0];
      await model({
        ...emb,
        input_points: new t.Tensor('float32', new Float32Array([rw / 2, rh / 2]), [1, 1, 1, 2]),
        input_labels: new t.Tensor('int64', BigInt64Array.from([1n]), [1, 1, 1]),
      });
    } else {
      const p = await pipe(dev, task, repo);
      if (task === 'object-detection') await p(img, { threshold: 0.9 });
      else await p(img, ['cat', 'dog']);
    }
    return JSON.stringify({ ms: Math.round(performance.now() - start), device: dev });
  });
}

// 지금 쓰는 장치: 'webgpu' 또는 'wasm'
export async function device() {
  return wantGpu && (await gpuAvailable()) ? 'webgpu' : 'wasm';
}

// WebGPU는 양자화 연산을 잘 못 돌려서 원본(fp32), CPU는 가벼운 8비트(q8)를 받습니다.
function opts(dev) {
  return dev === 'webgpu' ? { device: 'webgpu', dtype: 'fp32' } : { device: 'wasm', dtype: 'q8' };
}

// WebGPU에서 실패하면 CPU로 한 번 더 합니다(이후에도 CPU).
async function withDevice(fn) {
  const dev = await device();
  try {
    return await fn(dev);
  } catch (e) {
    if (dev !== 'webgpu') throw e;
    console.warn('[local_models] WebGPU failed, using CPU:', e);
    gpuOk = false;
    await unload((k) => k.startsWith('webgpu|'));
    return fn('wasm');
  }
}

// ── 불러오기 ─────────────────────────────────────────────────────────────────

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

// 장치·작업·모델마다 한 번만 불러옵니다.
function remember(key, make) {
  let p = pipes.get(key);
  if (!p) {
    p = make();
    pipes.set(key, p);
    p.catch(() => pipes.delete(key));
  }
  return p;
}

function pipe(dev, task, repo, onProgress) {
  return remember(dev + '|' + task + '|' + repo, () =>
    lib().then((t) => t.pipeline(task, repo, { ...opts(dev), progress_callback: tracker(onProgress) })),
  );
}

// SAM: 이미지 분석(인코더)과 점 → 영역(디코더)을 나눠 쓰므로 파이프라인 대신 모델·전처리기를 직접 씁니다.
function sam(dev, repo, onProgress) {
  return remember(dev + '|sam|' + repo, async () => {
    const t = await lib();
    const cb = tracker(onProgress);
    const [model, processor] = await Promise.all([
      t.SamModel.from_pretrained(repo, { ...opts(dev), progress_callback: cb }),
      t.AutoProcessor.from_pretrained(repo, { progress_callback: cb }),
    ]);
    return { t, model, processor, dispose: () => model.dispose() };
  });
}

export async function load(task, repo, onProgress) {
  await withDevice((dev) => (task === 'sam' ? sam(dev, repo, onProgress) : pipe(dev, task, repo, onProgress)));
}

async function unload(match) {
  embedded = null;
  for (const [k, p] of [...pipes]) {
    if (!match(k)) continue;
    pipes.delete(k);
    try {
      const m = await p;
      if (m && m.dispose) await m.dispose();
    } catch (_) {
      // 불러오다 실패한 모델은 내릴 것이 없습니다.
    }
  }
}

// 메모리의 모델을 내리고, 받아 둔 파일(CPU용·GPU용 모두)을 지웁니다.
export async function remove(repo) {
  await unload((k) => k.endsWith('|' + repo));
  if (!('caches' in self)) return;
  const c = await caches.open(CACHE);
  for (const r of await c.keys()) {
    if (r.url.includes('/' + repo + '/')) await c.delete(r);
  }
}

// ── 영역 따기(SAM) ──────────────────────────────────────────────────────────

// 마지막으로 분석한 이미지(같은 이미지를 여러 번 누르면 분석을 다시 하지 않음)
let embedded = null;

// rgba(width×height) 이미지에서 점들의 물체 영역을 n×n 마스크(0/1)로 돌려줍니다.
// points: JSON [[x, y, 1(포함)|0(제외)], ...], x·y는 0~1.
export async function segment(repo, rgba, width, height, key, points, n) {
  return withDevice(async (dev) => {
    const { t, model, processor } = await sam(dev, repo);
    if (!embedded || embedded.repo !== repo || embedded.key !== key || embedded.dev !== dev) {
      embedded = null;
      const rgb = new Uint8ClampedArray(width * height * 3);
      for (let i = 0, j = 0; i < width * height; i++, j += 4) {
        rgb[i * 3] = rgba[j];
        rgb[i * 3 + 1] = rgba[j + 1];
        rgb[i * 3 + 2] = rgba[j + 2];
      }
      const inputs = await processor(new t.RawImage(rgb, width, height, 3));
      const emb = await model.get_image_embeddings(inputs);
      embedded = { repo, key, dev, inputs, emb };
    }
    const { inputs, emb } = embedded;
    const [rh, rw] = inputs.reshaped_input_sizes[0];
    const pts = JSON.parse(points);
    const xy = new Float32Array(pts.length * 2);
    pts.forEach(([x, y], i) => {
      xy[i * 2] = x * rw;
      xy[i * 2 + 1] = y * rh;
    });
    const input_points = new t.Tensor('float32', xy, [1, 1, pts.length, 2]);
    const input_labels = new t.Tensor('int64', BigInt64Array.from(pts.map((p) => BigInt(p[2] ? 1 : 0))), [1, 1, pts.length]);
    const out = await model({ ...emb, input_points, input_labels });
    const masks = await processor.post_process_masks(out.pred_masks, inputs.original_sizes, inputs.reshaped_input_sizes);
    return downsample(masks[0], out.iou_scores.data, n);
  });
}

// 후보 마스크 중 모델이 가장 자신 있는 것을 골라, 칸의 절반 이상 덮이면 칠합니다.
function downsample(m, scores, n) {
  const [, k, H, W] = m.dims;
  let best = 0;
  for (let i = 1; i < k; i++) if (scores[i] > scores[best]) best = i;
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

// ── 분류·박스 ────────────────────────────────────────────────────────────────

async function image(bytes) {
  const t = await lib();
  return t.RawImage.fromBlob(new Blob([bytes]));
}

// 결과는 JSON 문자열로 돌려줍니다(앱에서 풀기 쉽게).
export async function classify(task, repo, bytes, labels) {
  const img = await image(bytes);
  return withDevice(async (dev) => {
    const p = await pipe(dev, task, repo);
    const out = await p(img, labels, { hypothesis_template: 'a photo of {}.' });
    return JSON.stringify(out.map((o) => ({ label: o.label, score: o.score })));
  });
}

// 분류 모델(CLIP)로 이미지와 클래스 이름의 특징 벡터를 구합니다(길이 1로 맞춤). 사람이 붙인 예시의 기준점을 만들 때 씁니다.
// 분류와 같은 파이프라인(같은 모델 파일)을 쓰므로 더 받는 것이 없습니다.
export async function embed(task, repo, bytes, labels) {
  const img = await image(bytes);
  return withDevice(async (dev) => {
    const p = await pipe(dev, task, repo);
    const texts = labels.map((l) => `a photo of ${l}.`);
    const textInputs = p.tokenizer(texts, { padding: true, truncation: true });
    const { pixel_values } = await p.processor([img]);
    const out = await p.model({ ...textInputs, pixel_values });
    if (!out.image_embeds || !out.text_embeds) throw new Error('This model does not give embeddings.');
    const rows = (t) => {
      const [n, d] = t.dims;
      const data = t.data;
      const res = [];
      for (let i = 0; i < n; i++) {
        let norm = 0;
        for (let j = 0; j < d; j++) norm += data[i * d + j] ** 2;
        norm = Math.sqrt(norm) || 1;
        const row = new Array(d);
        for (let j = 0; j < d; j++) row[j] = data[i * d + j] / norm;
        res.push(row);
      }
      return res;
    };
    return JSON.stringify({ image: rows(out.image_embeds)[0], text: rows(out.text_embeds) });
  });
}

// labels가 있으면 이름으로 찾기(zero-shot), 없으면 모델이 아는 물체(COCO)를 찾습니다. 상자는 이미지 크기 대비 0~1.
export async function detect(task, repo, bytes, labels, threshold) {
  const img = await image(bytes);
  return withDevice(async (dev) => {
    const p = await pipe(dev, task, repo);
    const o = { threshold, percentage: true };
    let out = labels ? await p(img, labels, o) : await p(img, o);
    if (out.length && Array.isArray(out[0])) out = out[0];
    return JSON.stringify(out.map((x) => ({ label: x.label, score: x.score, box: x.box })));
  });
}
