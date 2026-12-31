 // THE PROGRAMS FOR THE GRAPHICS CHIP, BUILT AHEAD (docs/optimization.md). The
 // engine builds more than a hundred of them one after the other inside the first
 // picture and waits for each, and others in the middle of a fight, the first time
 // an effect is seen. This device remembers their sources. At the next start they
 // are handed over all at once while the engine is still loading, and nobody
 // waits. What is not known yet is built the way the engine asked.
 const early = (() => {
  const P = WebGL2RenderingContext.prototype, raw = {};
  for (const n of ['createShader', 'shaderSource', 'compileShader', 'getShaderParameter', 'getShaderInfoLog', 'deleteShader', 'attachShader', 'detachShader', 'bindAttribLocation', 'transformFeedbackVaryings', 'linkProgram', 'createProgram', 'deleteProgram', 'getProgramParameter']) raw[n] = P[n];
  const COMPILED = 0x8B81, LINKED = 0x8B82, VERTEX = 0x8B31;
  const pool = new Map(), known = new Set(), learned = new Map();
  const sum = { hits: 0, misses: 0, miss_ms: 0, late: [], shared: 0, shared_hits: 0 };
  // When a program was met: 1 before the first picture, 2 while the bridge is built
  // behind the menu, 0 later, in a fight.
  let phase = 1, staged = false, context = null, asked = null;
  let repeatCount = 0;
  const foreign = new Set(), handed = new Set();
  const key = (v, f, b, t) => v.length + '|' + f.length + '|' + JSON.stringify([b, t]) + v + f;
  const get = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function (type, how) {
   const out = get.call(this, type, how);
   if (this.id === 'canvas' && type === 'webgl2' && out && !asked) { asked = { ...how }; context = out; }
   return out;
  };
  const build = (gl, s) => { if (s.bbDone) return; raw.shaderSource.call(gl, s, s.bbText); raw.compileShader.call(gl, s); s.bbDone = true; };
  const really = (gl, p) => {
   for (const s of p.bbParts || []) { build(gl, s); raw.attachShader.call(gl, p, s); }
   for (const [i, n] of p.bbNames || []) raw.bindAttribLocation.call(gl, p, i, n);
   if (p.bbOut) raw.transformFeedbackVaryings.call(gl, p, ...p.bbOut);
   raw.linkProgram.call(gl, p);
  };
  P.shaderSource = function (s, text) { s.bbText = text; s.bbDone = false; };
  P.compileShader = function (s) { s.bbDone = false; };
  P.getShaderParameter = function (s, what) {
   if (!s.bbDone && s.bbText !== undefined) { if (what === COMPILED && known.has(s.bbText)) return true; build(this, s); }
   return raw.getShaderParameter.call(this, s, what);
  };
  P.getShaderInfoLog = function (s) { if (!s.bbDone && known.has(s.bbText)) return ''; build(this, s); return raw.getShaderInfoLog.call(this, s); };
  P.attachShader = function (p, s) { (p.bbParts = p.bbParts || []).push(s); };
  P.detachShader = function (p, s) { if (p.bbParts) p.bbParts = p.bbParts.filter((x) => x !== s); if (p.bbReal) raw.detachShader.call(this, p, s); };
  P.bindAttribLocation = function (p, i, n) { (p.bbNames = p.bbNames || []).push([i, n]); };
  P.transformFeedbackVaryings = function (p, names, mode) { p.bbOut = [[...names], mode]; };
  P.linkProgram = function (p) {
   const parts = p.bbParts || [], v = parts.find((s) => raw.getShaderParameter.call(this, s, 0x8B4F) === VERTEX), f = parts.find((s) => s !== v);
   const k = v && f ? key(v.bbText, f.bbText, p.bbNames || [], p.bbOut || null) : null, ready = k && pool.get(k);
   if (staged && phase === 2) { phase = 3; setTimeout(() => { phase = 0; }, 2500); }
   if (k) {
    const prior = learned.get(k);
    if (prior) {
     if (prior.first === 1 && prior.repeat !== 2 && repeatCount < 8) {
      prior.repeat = 2;
      repeatCount++;
     }
    }
    else learned.set(k, { v: v.bbText, f: f.bbText, b: p.bbNames || [], t: p.bbOut || null, first: phase === 3 ? 2 : phase, idle: 0 });
   }
   if (ready && ready.length) { p.bbStand = ready.pop(); sum.hits++; if (foreign.has(k)) sum.shared_hits++; return; }
   const t = performance.now();
   p.bbReal = true; really(this, p);
   raw.getProgramParameter.call(this, p, LINKED);
   const ms = performance.now() - t; sum.misses++; sum.miss_ms += ms;
   if (phase !== 1 && sum.late.length < 60) sum.late.push([Math.round(t), Math.round(ms)]);
  };
  P.getProgramParameter = function (p, what) {
   if (p.bbStand) {
    const out = raw.getProgramParameter.call(this, p.bbStand, what);
    if (what !== LINKED || out) return out;
    // It did not work ahead of time. Do it as the engine asked.
    raw.deleteProgram.call(this, p.bbStand); p.bbStand = null; p.bbReal = true; really(this, p);
   }
   return raw.getProgramParameter.call(this, p, what);
  };
  P.deleteProgram = function (p) { if (p && p.bbStand) raw.deleteProgram.call(this, p.bbStand); return raw.deleteProgram.call(this, p); };
  for (const n of ['useProgram', 'getUniformLocation', 'getUniformBlockIndex', 'uniformBlockBinding', 'getActiveUniform', 'getActiveUniforms', 'getUniformIndices', 'getActiveUniformBlockParameter', 'getActiveUniformBlockName', 'getActiveAttrib', 'getAttribLocation', 'getProgramInfoLog', 'validateProgram', 'getFragDataLocation', 'getTransformFeedbackVarying', 'getUniform']) {
   const f = P[n];
   P[n] = function (p, a, b) { return f.call(this, p && p.bbStand || p, a, b); };
  }
  const ahead = (gl, one) => {
   const made = [[VERTEX, one.v], [0x8B30, one.f]].map(([type, text]) => { const s = raw.createShader.call(gl, type); raw.shaderSource.call(gl, s, text); raw.compileShader.call(gl, s); known.add(text); return s; });
   const p = raw.createProgram.call(gl);
   for (const s of made) raw.attachShader.call(gl, p, s);
   for (const [i, n] of one.b) raw.bindAttribLocation.call(gl, p, i, n);
   if (one.t) raw.transformFeedbackVaryings.call(gl, p, ...one.t);
   raw.linkProgram.call(gl, p);
   // Only the preloader owns these shaders. The linked executable survives
   // detachment, and a failed link still falls back to the engine's own pair.
   for (const s of made) { raw.detachShader.call(gl, p, s); raw.deleteShader.call(gl, s); }
   const k = key(one.v, one.f, one.b, one.t);
   if (pool.has(k)) pool.get(k).push(p); else pool.set(k, [p]);
  };
  return {
   sum,
   // What this device knows goes out at once, while the engine loads.
   start(kept, engine, on) {
    this.engine = engine; this.on = on;
    const box = kept && kept.engine === engine ? kept : null;
    this.kept = box; this.alien = !!(box && box.alien);
    if (!box || !on) return;
    this.opened(box.how);
    this.hand((one) => +one.first === 1);
   },
   opened(how) { if (!context) { asked = how; context = get.call(document.getElementById('canvas'), 'webgl2', how); } sum.given = sum.given || 0; },
   // What the update brings along: the list learned by playing every scene once
   // (learn_programs.cjs), so nothing is ever new to a fight. Every line of text is
   // in it once, the texts are lists of lines.
   share(list) {
    if (!list || !this.on || list.engine !== this.engine || this.alien) return;
    if (!this.kept) this.kept = { engine: this.engine, how: list.how, list: [] };
    const box = this.kept, mine = new Map(box.list.map((one) => [key(one.v, one.f, one.b, one.t), one])), texts = list.texts.map((t) => t.map((n) => list.lines[n]).join('\n'));
    for (const [v, f, b, t, first] of list.list) {
     const one = { v: texts[v], f: texts[f], b, t, first, idle: 0 }, k = key(one.v, one.f, one.b, one.t), own = mine.get(k);
     if (!own) { box.list.push(one); foreign.add(k); sum.shared++; }
     // An older record of this device does not know yet that it is needed so early.
     else if (first && (!own.first || first < +own.first)) own.first = first;
    }
    this.opened(box.how);
    this.hand((one) => +one.first === 1);
    if (phase !== 1) this.feed((one) => +one.first === 2, 16, 0);
    if (staged) this.feed((one) => !+one.first, 2, 60);
   },
   wants(one) { const k = key(one.v, one.f, one.b, one.t); return !learned.has(k) && !handed.has(k) && !(this.alien && foreign.has(k)); },
   give(one) { handed.add(key(one.v, one.f, one.b, one.t)); ahead(context, one); sum.given++; },
   hand(which) { if (!context) return; for (const one of this.kept.list) if (which(one) && this.wants(one)) this.give(one); context.flush(); },
   // The first picture is there: what comes now belongs to the bridge.
   // Handed over before it, they would hold the menu up (Codex, 1.6 s in the test browser).
   drawn() {
    if (phase !== 1) return;
    phase = 2;
    this.feed((one) => +one.first === 2, 16, 0);
    // A startup program can be requested again in combat. Only trust local
    // repeat demand. Keep the second link off the first picture's path.
    if (!this.on || !this.kept || !context) return;
    const spares = [];
    for (const one of this.kept.list) {
     if ((one.repeat === 1 || one.repeat === 2) && +one.first === 1 && !one.idle) spares.push(one);
     if (spares.length === 8) break;
    }
    if (spares.length) setTimeout(() => {
     for (const one of spares) {
      const k = key(one.v, one.f, one.b, one.t);
      if (handed.has(k) && learned.get(k)?.repeat !== 2) this.give(one);
     }
     context.flush();
    }, 0);
   },
   // So many at a time, so the menu keeps moving.
   feed(which, many, pause) {
    if (!this.on || !this.kept || !context) return;
    const rest = this.kept.list.filter((one) => which(one) && this.wants(one));
    const next = () => { let n = 0; while (n < many && rest.length) { const one = rest.shift(); if (this.wants(one)) { this.give(one); n++; } } context.flush(); if (rest.length) setTimeout(next, pause); };
    setTimeout(next, pause);
   },
   // The bridge stands. The rest follows a few at a time, so the fight has it ready.
   stage() {
    if (staged) return;
    // It is ready, not drawn yet. Its programs are asked for in one go with the first
    // picture of a fight, so what comes right after the first of them is still the bridge.
    staged = true;
    // This device writes its programs differently: the list we ship does not help here.
    if (sum.shared && !sum.shared_hits && sum.misses > 10) this.alien = true;
    this.feed((one) => !+one.first, 2, 60);
   },
   // Everything met this time, and what was not met for up to a dozen starts.
   memory() {
    // Retain the spare through one short session without a repeat request.
    // Saving twice during the same session must not age the record twice.
    const list = [...learned.values()];
    for (const one of (this.kept || { list: [] }).list) {
     const k = key(one.v, one.f, one.b, one.t), used = learned.get(k);
     if (used) {
      if (one.repeat === 2 && used.first === 1 && !used.repeat) used.repeat = 1;
     } else if (!foreign.has(k) && one.idle < 12) list.push({ ...one, idle: one.idle + 1 });
    }
    return asked && list.length ? { engine: this.engine, how: asked, list, alien: this.alien } : null;
   },
   count: () => learned.size,
   revision: () => learned.size + repeatCount,
   // The same as a list to ship: every line once.
   parcel() {
    const all = this.memory(); if (!all) return null;
    const book = () => { const list = [], at = new Map(); return { list, no: (x) => { if (!at.has(x)) { at.set(x, list.length); list.push(x); } return at.get(x); } }; };
    const texts = book(), lines = book(), list = all.list.map((one) => [texts.no(one.v), texts.no(one.f), one.b, one.t, one.first]);
    return { engine: all.engine, how: all.how, lines: lines.list, texts: texts.list.map((t) => t.split('\n').map(lines.no)), list };
   },
  };
 })();
