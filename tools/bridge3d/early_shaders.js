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
  const sum = { hits: 0, misses: 0, miss_ms: 0, late: [] };
  let first = true, context = null, asked = null;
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
   if (k) learned.set(k, { v: v.bbText, f: f.bbText, b: p.bbNames || [], t: p.bbOut || null, first, idle: 0 });
   if (ready && ready.length) { p.bbStand = ready.pop(); sum.hits++; return; }
   const t = performance.now();
   p.bbReal = true; really(this, p);
   raw.getProgramParameter.call(this, p, LINKED);
   const ms = performance.now() - t; sum.misses++; sum.miss_ms += ms;
   if (!first && sum.late.length < 60) sum.late.push([Math.round(t), Math.round(ms)]);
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
   const k = key(one.v, one.f, one.b, one.t);
   if (pool.has(k)) pool.get(k).push(p); else pool.set(k, [p]);
  };
  return {
   sum,
   // Read what this device knows and hand over what the first picture needs.
   async start(kept, engine, on) {
    this.kept = kept && kept.engine === engine ? kept : null; this.engine = engine;
    if (!this.kept || !on) return;
    if (!context) { asked = kept.how; context = get.call(document.getElementById('canvas'), 'webgl2', kept.how); }
    if (!context) return;
    sum.given = 0;
    for (const one of kept.list) if (one.first) { ahead(context, one); sum.given++; }
    context.flush();
   },
   // The menu stands. The rest follows one at a time, so the fight has it ready.
   drawn(on) {
    first = false;
    if (!on || !this.kept || !context) return;
    const rest = this.kept.list.filter((one) => !one.first && !learned.has(key(one.v, one.f, one.b, one.t)));
    const next = () => { const one = rest.shift(); if (!one) return; if (!learned.has(key(one.v, one.f, one.b, one.t))) ahead(context, one); setTimeout(next, 120); };
    setTimeout(next, 400);
   },
   // Everything met this time, and what was not met for up to a dozen starts.
   memory() {
    const list = [...learned.values()];
    for (const one of (this.kept || { list: [] }).list) { const k = key(one.v, one.f, one.b, one.t); if (!learned.has(k) && one.idle < 12) list.push({ ...one, idle: one.idle + 1 }); }
    return asked && list.length ? { engine: this.engine, how: asked, list } : null;
   },
   count: () => learned.size,
  };
 })();
