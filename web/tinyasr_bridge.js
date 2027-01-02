// Easy Pocket — Local TinyASR (WebAssembly + Silero VAD) bridge for Spanish (+ inline English).
// Uses the official Apache-2.0 prebuilt WASM & quantized INT4 en-es-it-pt model (~30.7 MiB),
// cached permanently in CacheStorage so recognition runs 100% on-device and offline after first load.
(function () {
  const WASM_BASE = "https://dkaraush.github.io/tinyasr/web/";
  const MODEL_BASE = "https://dkaraush.github.io/tinyasr/models/";
  const MODEL_FILE = "en-es-it-pt.tzf";
  const CACHE_NAME = "easypocket-tinyasr-v1";

  const WORKER_SRC = `
let MEM = null, x = null, vad = null, M = 0, S = 0, G = 0;
const BEAM = 0; // library default (4)
const mem = () => new Uint8Array(MEM.buffer);
function str(p) {
  if (!p) return "";
  const m = mem();
  let e = p;
  while (m[e]) e++;
  return new TextDecoder().decode(m.slice(p, e));
}
function put(b) {
  const p = x.tinyasr_alloc(b.length);
  mem().set(b, p);
  return [p, b.length];
}
function cstr(s) { return put(new TextEncoder().encode(s + "\\0")); }
function free([p, n]) { x.tinyasr_dealloc(p, n); }
function withPcm(a, f) {
  const p = x.tinyasr_alloc(a.length * 4);
  new Float32Array(MEM.buffer, p, a.length).set(a);
  try { return f(p); } finally { x.tinyasr_dealloc(p, a.length * 4); }
}
function loadModel(buf) {
  if (M) return;
  const a = put(new Uint8Array(buf)), v = put(vad), err = x.tinyasr_alloc(256);
  const m = x.tinyasr_load(a[0], a[1], v[0], v[1], err, 256);
  free(a); free(v);
  const e = str(err); x.tinyasr_dealloc(err, 256);
  if (!m) throw new Error(e || "No se pudo cargar el modelo de voz");
  M = m;
}
function newSession(lang) {
  const l = cstr(lang || "es"), err = x.tinyasr_alloc(512);
  mem()[err] = 0;
  const p = x.tinyasr_session_new(M, l[0], x.tinyasr_clock(), BEAM, 0, err, 512);
  const e = str(err);
  free(l); x.tinyasr_dealloc(err, 512);
  if (!p) throw new Error(e || "No se pudo iniciar la sesión de voz");
  return p;
}
function finishSession() {
  if (!S) return;
  const s = S; S = 0;
  try {
    const raw = str(x.tinyasr_session_finish(s));
    postMessage({ type: "events", gen: G, ev: raw ? JSON.parse(raw) : [] });
  } finally {
    x.tinyasr_session_free(s);
  }
}
onmessage = async ev => {
  const m = ev.data;
  try {
    if (m.type === "init") {
      vad = new Uint8Array(m.vad);
      const now = () => performance.now() / 1000;
      const inst = new WebAssembly.Instance(new WebAssembly.Module(m.wasm), { env: { now } });
      x = inst.exports;
      MEM = x.memory;
      loadModel(m.model);
      postMessage({ type: "ready" });
    } else if (m.type === "start") {
      finishSession();
      G = m.gen;
      S = newSession(m.lang || "es");
      postMessage({ type: "started", gen: G });
    } else if (m.type === "audio") {
      if (S && m.gen === G) {
        const raw = str(withPcm(m.x, p => x.tinyasr_session_push(S, p, m.x.length)));
        if (raw) {
          const parsed = JSON.parse(raw);
          if (parsed && parsed.length) postMessage({ type: "events", gen: G, ev: parsed });
        }
      }
    } else if (m.type === "stop") {
      finishSession();
      postMessage({ type: "stopped", gen: m.gen });
    } else if (m.type === "cancel") {
      if (S) { x.tinyasr_session_free(S); S = 0; }
      postMessage({ type: "cancelled", gen: m.gen });
    }
  } catch (err) {
    postMessage({ type: "error", text: String(err && err.message || err) });
  }
};
`;

  async function cachedFetch(url, onProgress) {
    let cache = null;
    try {
      if ("caches" in window) cache = await caches.open(CACHE_NAME);
    } catch (_) {}

    if (cache) {
      const hit = await cache.match(url);
      if (hit && hit.ok) {
        if (onProgress) onProgress(1);
        return await hit.arrayBuffer();
      }
    }

    const resp = await fetch(url, { mode: "cors" });
    if (!resp.ok) throw new Error("HTTP " + resp.status + " al descargar " + url);

    const total = Number(resp.headers.get("content-length")) || 0;
    if (!resp.body || !onProgress) {
      const buf = await resp.arrayBuffer();
      if (cache) {
        try { await cache.put(url, new Response(buf.slice(0))); } catch (_) {}
      }
      if (onProgress) onProgress(1);
      return buf;
    }

    const reader = resp.body.getReader();
    const chunks = [];
    let got = 0;
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      chunks.push(value);
      got += value.length;
      if (total > 0) onProgress(Math.min(0.99, got / total));
    }
    const blob = new Blob(chunks);
    const buf = await blob.arrayBuffer();
    if (cache) {
      try { await cache.put(url, new Response(buf.slice(0))); } catch (_) {}
    }
    onProgress(1);
    return buf;
  }

  async function gunzip(buf) {
    const head = new Uint8Array(buf, 0, Math.min(2, buf.byteLength));
    if (head[0] !== 0x1f || head[1] !== 0x8b) return buf;
    const ds = new DecompressionStream("gzip");
    return await new Response(new Blob([buf]).stream().pipeThrough(ds)).arrayBuffer();
  }

  function wordsToText(list) {
    if (!list || !list.length) return "";
    let out = "";
    for (let i = 0; i < list.length; i++) {
      const w = list[i];
      if (!w || !w.text) continue;
      if (w.text === "\n" || w.text === "\n\n") {
        out += " ";
      } else {
        out += (out.length > 0 && !w.join ? " " : "") + w.text;
      }
    }
    return out.trim();
  }

  let worker = null;
  let initPromise = null;
  let recording = null;
  let gen = 0;
  let frozenWords = [];
  let openWords = [];
  let tailWords = [];
  let activeCallbacks = null;

  function buildFullText() {
    const combined = [...frozenWords, ...openWords, ...tailWords];
    return wordsToText(combined);
  }

  async function ensureEngine(onStatus) {
    if (worker && initPromise) {
      await initPromise;
      return;
    }
    initPromise = (async () => {
      onStatus("loading", "Preparando dictado por voz…", 0.03);
      // Try relaxed SIMD wasm first, fallback to standard wasm
      let wasmBuf = null;
      try {
        const relaxed = await cachedFetch(WASM_BASE + "tinyasr-relaxed.wasm");
        if (WebAssembly.validate(relaxed)) wasmBuf = relaxed;
      } catch (_) {}
      if (!wasmBuf) {
        wasmBuf = await cachedFetch(WASM_BASE + "tinyasr.wasm");
      }
      onStatus("loading", "Cargando detector de voz…", 0.12);
      const vadGz = await cachedFetch(MODEL_BASE + "silero_vad.onnx.gz");
      const vadBuf = await gunzip(vadGz);

      onStatus("loading", "Descargando voz en español (solo la primera vez, 31 MB)…", 0.15);
      const modelGz = await cachedFetch(MODEL_BASE + MODEL_FILE + ".gz", p => {
        const pct = 0.15 + p * 0.78;
        const mb = (p * 30.7).toFixed(1);
        onStatus(
          "loading",
          p >= 1
            ? "Activando voz en español…"
            : `Descargando voz en español (${mb} / 30.7 MB)…`,
          pct
        );
      });
      onStatus("loading", "Activando voz en español…", 0.95);
      const modelBuf = await gunzip(modelGz);

      const url = URL.createObjectURL(new Blob([WORKER_SRC], { type: "text/javascript" }));
      worker = new Worker(url);
      URL.revokeObjectURL(url);

      await new Promise((resolve, reject) => {
        worker.onmessage = ev => {
          const m = ev.data;
          if (m.type === "ready") {
            resolve();
          } else if (m.type === "error") {
            reject(new Error(m.text));
          }
        };
        worker.onerror = e => reject(new Error(e.message || "Error en worker de voz"));
        worker.postMessage(
          { type: "init", wasm: wasmBuf, vad: vadBuf, model: modelBuf },
          [wasmBuf, vadBuf, modelBuf]
        );
      });

      worker.onmessage = ev => {
        const m = ev.data;
        const cb = activeCallbacks;
        if (!cb) return;
        if (m.type === "events" && m.gen === gen) {
          for (const e of m.ev) {
            if (e.type === "commit") {
              frozenWords.push(...(e.words || []));
              openWords = [];
              tailWords = [];
            } else if (e.type === "replace") {
              frozenWords = [...(e.words || [])];
              openWords = [];
              tailWords = [];
            } else if (e.type === "partial") {
              openWords = e.open || [];
              tailWords = e.tail || [];
            }
          }
          cb.onTranscript(buildFullText(), false);
        } else if (m.type === "stopped" && m.gen === gen) {
          cb.onTranscript(buildFullText(), true);
          cb.onStatus("stopped", "Listo", 1);
        } else if (m.type === "error") {
          cb.onStatus("error", m.text || "Error al transcribir", 0);
        }
      };
    })();

    try {
      await initPromise;
    } catch (err) {
      initPromise = null;
      if (worker) { worker.terminate(); worker = null; }
      throw err;
    }
  }

  async function openMic(raw, onChunk) {
    const stream = await navigator.mediaDevices.getUserMedia({
      audio: raw
        ? { echoCancellation: false, noiseSuppression: false, autoGainControl: false }
        : true,
    });
    let ctx, node, modUrl;
    try {
      ctx = new AudioContext();
      const proc = `class P extends AudioWorkletProcessor{constructor(){super();this.r=sampleRate/16000;this.t=0;this.p=0;this.q=0;this.o=[]}
process(i){const c=i[0][0];if(!c)return true;const r=this.r,n=c.length,x=new Float32Array(n);
for(let j=0;j<n;j++){const a=j>0?c[j-1]:this.p,b=c[j],d=j+1<n?c[j+1]:c[j];x[j]=r>=2?(a+b+d)/3:b}
let t=this.t;while(t<n-1){const k=Math.floor(t),f=t-k,a=k<0?this.q:x[k];this.o.push(a+(x[k+1]-a)*f);t+=r}
this.t=t-n;this.p=c[n-1];this.q=x[n-1];
if(this.o.length>=640){const o=Float32Array.from(this.o);this.o=[];this.port.postMessage(o,[o.buffer])}return true}}
registerProcessor("ep-tinyasr-proc",P)`;
      modUrl = URL.createObjectURL(new Blob([proc], { type: "text/javascript" }));
      await ctx.audioWorklet.addModule(modUrl);
      const src = ctx.createMediaStreamSource(stream);
      node = new AudioWorkletNode(ctx, "ep-tinyasr-proc");
      node.port.onmessage = ev => onChunk(ev.data);
      src.connect(node);
      if (ctx.state === "suspended") await ctx.resume();
      return { stream, ctx, node };
    } catch (err) {
      if (node) node.port.onmessage = null;
      stream.getTracks().forEach(t => t.stop());
      if (ctx) ctx.close().catch(() => {});
      throw err;
    } finally {
      if (modUrl) URL.revokeObjectURL(modUrl);
    }
  }

  function closeMic(m) {
    if (!m) return;
    if (m.node) m.node.port.onmessage = null;
    if (m.stream) m.stream.getTracks().forEach(t => t.stop());
    if (m.ctx) m.ctx.close().catch(() => {});
  }

  window.EasyPocketTinyASR = {
    isSupported() {
      return Boolean(
        typeof WebAssembly === "object" &&
        typeof AudioContext !== "undefined" &&
        typeof AudioWorkletNode !== "undefined" &&
        typeof DecompressionStream !== "undefined" &&
        navigator.mediaDevices &&
        navigator.mediaDevices.getUserMedia
      );
    },

    async start(callbacks) {
      activeCallbacks = callbacks;
      try {
        await ensureEngine((st, msg, prog) => callbacks.onStatus(st, msg, prog));
        if (recording) {
          closeMic(recording);
          recording = null;
        }
        frozenWords = [];
        openWords = [];
        tailWords = [];
        const myGen = ++gen;
        let peak = 0, heard = 0, raw = true;

        const onChunk = chunk => {
          if (!recording || recording.gen !== myGen) return;
          let sumSq = 0;
          for (let i = 0; i < chunk.length; i++) {
            const v = Math.abs(chunk[i]);
            if (v > peak) peak = v;
            sumSq += v * v;
          }
          const rms = Math.sqrt(sumSq / chunk.length);
          const normLevel = Math.min(1, rms * 7.5);
          callbacks.onLevel(normLevel);

          heard += chunk.length;
          if (heard >= 2 * 16000 && peak < 0.001 && raw && recording && recording.gen === myGen) {
            raw = false;
            heard = 0;
            closeMic(recording);
            openMic(false, onChunk)
              .then(m => {
                if (recording && recording.gen === myGen) Object.assign(recording, m);
                else closeMic(m);
              })
              .catch(() => {});
          }
          worker.postMessage({ type: "audio", gen: myGen, x: chunk }, [chunk.buffer]);
        };

        const mic = await openMic(true, onChunk);
        recording = { ...mic, gen: myGen };
        worker.postMessage({ type: "start", gen: myGen, lang: "es" });
        callbacks.onStatus("listening", "Escuchando offline (español)… habla con calma y toca Listo", 1);
      } catch (err) {
        callbacks.onStatus("error", String(err && err.message || err), 0);
      }
    },

    stop() {
      if (recording) {
        closeMic(recording);
        recording = null;
      }
      if (worker && activeCallbacks) {
        activeCallbacks.onStatus("finishing", "Afinando transcripción…", 1);
        worker.postMessage({ type: "stop", gen });
      }
    },

    cancel() {
      if (recording) {
        closeMic(recording);
        recording = null;
      }
      if (worker) {
        worker.postMessage({ type: "cancel", gen });
      }
      activeCallbacks = null;
    },
  };
})();
