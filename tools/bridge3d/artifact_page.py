import sys
p=sys.argv[1]; s=open(p).read()
s=s.replace('"ensureCrossOriginIsolationHeaders":true','"ensureCrossOriginIsolationHeaders":false')
s=s.replace('<title>Bullet Belles</title>','<title>Bullet Belles</title>\n<meta name="claude:search" content="A playable build of Bullet Belles, a portrait 3D squad shooter. Steer Vega across a sea bridge, recruit blue soldiers from the side conveyors, hold back a red robot horde and beat the giant Dreadnought boss. Drag to move, tap the ability at the lower right, and send marked screenshots with Comment.">')
s=s.replace('<script src="index.js"></script>','''<script>
{
 // The game is laid out on 540 by 960. Draw it at up to twice that, never at
 // the full density of a dense screen, which would cost far more than it shows.
 const density = window.devicePixelRatio || 1;
 window.belleSharp = 2;
 Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: () => {
  const tall = Math.min(innerHeight, innerWidth * 16 / 9) || 960;
  return Math.max(.5, Math.min(density, window.belleSharp * 960 / tall));
 } });
 const real = window.fetch.bind(window);
 // The recorder, see docs/optimization.md: when each step of the start was
 // done, and every frame of a fight. Only for the owner, on the owner's devices.
 const marks = [['page', performance.now()]];
 const slow = [];
 const device = { agent: navigator.userAgent, screen: innerWidth + 'x' + innerHeight, density, cores: navigator.hardwareConcurrency || 0, memory: navigator.deviceMemory || 0, line: (navigator.connection || {}).effectiveType || '' };
 try { new PerformanceObserver((list) => { for (const e of list.getEntries()) if (slow.length < 600) slow.push([Math.round(e.startTime), Math.round(e.duration), (e.scripts || []).slice(0, 3).map((s) => [s.invoker, s.sourceFunctionName, Math.round(s.duration)].join(' ').slice(0, 90))]); }).observe({ type: PerformanceObserver.supportedEntryTypes.includes('long-animation-frame') ? 'long-animation-frame' : 'longtask', buffered: true }); } catch (error) {}
 let drawer = null, sent = 0;
 const run = Date.now();
 const save = (body) => { const n = ++sent; if (drawer && n <= 80) drawer.doc('traces/' + run + '-' + String(n).padStart(2, '0')).set({ ...body, device, at: new Date().toISOString() }).catch(() => {}); };
 // The tracks that are not packed in the game, see src/tunes.gd.
SOUND_GUARDWEB_MUSIC
 window.belleTrace = {
  on: false,
  get early() { return early; }, // for learn_programs.cjs
  // The owner's starts take turns, so both ways are measured on the same phone.
  trial: location.hash === '#plain' ? 'plain' : 'early', // measured on his phone, December 30: first picture 0.8 to 1.4 s instead of 5.5
  mark(name) { marks.push([name, performance.now()]); if (name === 'drawn') { early.drawn(); setTimeout(() => early.stage(), 12000); } if (name === 'stage') { early.stage(); setTimeout(remember, 10000); setInterval(remember, 60000); } },
  put(json, frames) { const body = JSON.parse(json); body.page_ms = performance.now(); body.slow = slow.splice(0); body.programs = { ...early.sum, late: early.sum.late.splice(0) }; body.frames = frames; save(body); },
  begin() { try { navigator.wakeLock.request('screen').then((l) => { window.belleTrace.awake = l; }, () => {}); } catch (error) {} },
  done() { if (window.belleTrace.awake) window.belleTrace.awake.release().catch(() => {}); const t = document.getElementById('bbToast'); if (t) { t.textContent = 'Speed test done. Thank you!'; t.classList.add('on', 'ok'); setTimeout(() => t.classList.remove('on'), 6000); } },
 };
 for (const name of ['instantiate', 'instantiateStreaming']) {
  const before = WebAssembly[name];
  if (before) WebAssembly[name] = (...all) => { window.belleTrace.mark('compile'); const out = before.apply(WebAssembly, all); out.then(() => window.belleTrace.mark('compiled'), () => {}); return out; };
 }
 Promise.resolve(window.claude ? window.claude.use('user') : null).then((u) => u && u.isOwner()).then(async (mine) => {
  if (mine !== true) return;
  drawer = await store;
  window.belleTrace.on = !!drawer;
  const wait = () => { if (!marks.some((m) => m[0] === 'drawn')) return setTimeout(wait, 1000);
   setTimeout(() => save({ kind: 'start', trial: window.belleTrace.trial, programs: { ...early.sum, late: undefined }, marks: marks.map((m) => [m[0], Math.round(m[1])]), total, fresh, slow: slow.splice(0) }), 9000); };
  wait();
 }).catch(() => {});
 const store = (window.claude ? window.claude.use('db') : Promise.resolve(null)).catch(() => null);
 // Playtest notes stay with this page instead of leaving for another server.
 async function saveComment(body) {
  const db = await store;
  if (!db) return new Response('{}', { status: 503 });
  const text = typeof body === 'string' ? body : new TextDecoder().decode(body);
  const report = JSON.parse(text);
  const id = Date.now();
  const { screenshot, state, inputs, ...rest } = report;
  const steering = (state || {}).steering || '';
  if (state) delete state.steering;
  await db.doc('comments/' + id).set({ ...rest, state, inputs, steering, at: new Date().toISOString(), hasShot: !!screenshot });
  // Each document has a size limit, so the picture travels in pieces.
  const size = 180000;
  for (let i = 0; screenshot && i * size < screenshot.length; i++)
   await db.doc('comments/' + id + '-shot' + i).set({ part: i, png: screenshot.slice(i * size, (i + 1) * size) });
  return new Response(JSON.stringify({ id: id % 100000 }), { status: 200, headers: { 'Content-Type': 'application/json' } });
 }
EARLY_SHADERS // The engine and the game come in pieces named by their content. This device
 // keeps them, so only the first start loads them, and after an update only the
 // pieces that changed. Without room to keep them everything still loads.
 const PIECES = "PIECES_JSON";
 const wanted = [...PIECES.parts.map((p) => p[0]), PIECES.engine[0], ...Object.values(PIECES.films).map((f) => f[0])];
 const shelf = new Promise((done) => {
  try {
   const open = indexedDB.open('bullet-belles', 1);
   open.onupgradeneeded = () => open.result.createObjectStore('pieces');
   open.onsuccess = () => done(open.result);
   open.onerror = open.onblocked = () => done(null);
   setTimeout(() => done(null), 3000);
  } catch (error) { done(null); }
 });
 const ask = (mode, work) => shelf.then((db) => db && new Promise((done) => {
  if (mode === 'readonly') { let ticks = 0; const limit = setInterval(() => { if (++ticks > 50) { clearInterval(limit); done(null); } }, 200); } // storage that opens and then says nothing
  try {
   const deal = db.transaction('pieces', mode), request = work(deal.objectStore('pieces'));
   if (mode === 'readonly') { request.onsuccess = () => done(request.result); request.onerror = () => done(null); }
   else { deal.oncomplete = () => done(true); deal.onerror = deal.onabort = () => done(null); }
  } catch (error) { done(null); }
 }));
 // What the player sees: how much is here, and that it only happens once.
 const total = PIECES.parts.reduce((sum, p) => sum + p[1], 0) + PIECES.engine[1];
 let here = 0, fresh = 0;
 window.belleLoad = { total, get here() { return here; }, get fresh() { return fresh; }, marks: {} };
 const show = () => {
  const bar = document.getElementById('status-progress'), text = document.getElementById('bbLoad');
  if (bar) { bar.max = total; bar.value = here; }
  if (text) text.textContent = here >= total ? 'STARTING' : Math.floor(100 * here / total) + '%';
 };
 // Whoever gets stuck sees where, and a picture of the screen tells us.
 const STEPS = { page: 'loading', loaded: 'all files are here', 'engine asked': 'the engine is unpacked', compile: 'the engine is built', compiled: 'the engine is ready', 'pack asked': 'the game is unpacked', drawn: 'first picture' };
 const told = setInterval(() => {
  const text = document.getElementById('bbLoad');
  if (!text || !document.getElementById('status')) return clearInterval(told);
  if (here < total || performance.now() - (window.belleLoad.marks.loaded || Infinity) < 25000) return;
  const last = marks[marks.length - 1], system = (navigator.userAgent.match(/(iPhone|iPad|Android|Windows|Mac)[^;)]*/) || ['?'])[0];
  let help = document.getElementById('bbStuck');
  if (!help) { help = document.createElement('div'); help.id = 'bbStuck'; text.after(help); }
  help.textContent = 'This takes too long. Please send a picture of this screen. Step: ' + (STEPS[last[0]] || last[0]) + ', ' + Math.round((performance.now() - last[1]) / 1000) + ' s. ' + system + (window.belleStorage ? ', no storage' : '') + (window.belleWrong ? ', ' + window.belleWrong : '');
 }, 1000);
 addEventListener('error', (e) => { if (!window.belleWrong) window.belleWrong = String(e.message || 'error').slice(0, 120); });
 addEventListener('unhandledrejection', (e) => { if (!window.belleWrong) window.belleWrong = String(e.reason && e.reason.message || e.reason || 'error').slice(0, 120); });
 const waiting = []; let busy = 0;
 const turn = () => new Promise((go) => { if (busy < 6) { busy++; go(); } else waiting.push(go); });
 const next = () => { if (waiting.length) waiting.shift()(); else busy--; };
 async function piece(key, size, file, counts) {
  const kept = await ask('readonly', (s) => s.get(key));
  if (kept && kept.size === size) { if (counts) { here += size; show(); } return kept; }
  await turn();
  try {
   for (let go = 0; ; go++) {
    let got = 0;
    try {
     const answer = await real(file);
     if (!answer.ok) throw new Error('Could not load ' + file);
     const chunks = [];
     if (answer.body) {
      const reader = answer.body.getReader();
      for (;;) {
       const { done, value } = await reader.read();
       if (done) break;
       chunks.push(value); got += value.length;
       if (counts) { here += value.length; fresh += value.length; show(); }
      }
     } else { const all = await answer.arrayBuffer(); chunks.push(all); got = all.byteLength; if (counts) { here += got; fresh += got; show(); } }
     if (got !== size) throw new Error(file + ' is not complete');
     const blob = new Blob(chunks);
     ask('readwrite', (s) => s.put(blob, key));
     return blob;
    } catch (error) {
     if (counts) { here -= got; fresh -= got; show(); }
     if (go >= 3) throw error;
     await new Promise((r) => setTimeout(r, 600 * (go + 1)));
    }
   }
  } finally { next(); }
 }
 // The list of the update is small. Old memory alone if it does not come.
 const shared = typeof DecompressionStream === 'function' ? real('programs.bin').then((r) => (r.ok ? new Response(r.body.pipeThrough(new DecompressionStream('gzip'))).json() : null)).catch(() => null) : null;
 ask('readonly', (s) => s.get('programs')).catch(() => null).then((kept) => { early.start(kept, PIECES.engine[0], window.belleTrace.trial === 'early'); return shared; }).then((list) => early.share(list)).catch(() => {});
 let written = 0;
 const remember = () => { if (early.revision() === written) return; const all = early.memory(); if (all) { written = early.revision(); ask('readwrite', (s) => s.put(all, 'programs')); } };
 document.addEventListener('visibilitychange', () => { if (document.hidden) remember(); });
 // Everything starts to load at once, before the engine asks for it.
INFLATE_JS const engine = piece(PIECES.engine[0], PIECES.engine[1], PIECES.engine[0], true);
 const game = Promise.all(PIECES.parts.map((p) => piece(p[0], p[1], p[0], true)));
 game.then(() => { window.belleLoad.marks.loaded = performance.now(); window.belleTrace.mark('loaded'); }).catch(() => {});
 engine.catch(() => {});
 // What an update no longer uses makes room again, once the game is running.
 setTimeout(() => ask('readonly', (s) => s.getAllKeys()).then((keys) => {
  const old = (keys || []).filter((k) => k !== 'programs' && !wanted.includes(k));
  if (old.length) ask('readwrite', (s) => { old.forEach((k) => s.delete(k)); });
 }), 60000);
 window.fetch = async (input, init) => {
  const url = String(input && input.url || input);
  if (url.endsWith('/playtest')) {
   try { return await saveComment(init && init.body || await input.text()); }
   catch (error) { console.warn('Comment not saved', error); return new Response('{}', { status: 500 }); }
  }
  if (url.endsWith('index.pck')) {
   window.belleTrace.mark('pack asked');
   // One piece after the other into one place, and each is let go at once. As one answer that is read, joined and copied
   // again it lay in memory up to four times, 210 MB each: too much for a phone (193, Codex 941).
   const head = Uint8Array.from(atob(PIECES.head), (c) => c.charCodeAt(0)), parts = await game;
   const whole = new Uint8Array(head.length + PIECES.parts.reduce((sum, p) => sum + p[1], 0));
   whole.set(head); let at = head.length;
   for (let i = 0; i < parts.length; i++) {
    const p = PIECES.parts[i], blob = parts[i] || await piece(p[0], p[1], p[0], false); parts[i] = null;
    whole.set(new Uint8Array(await new Response(blob).arrayBuffer()), at); at += p[1];
   }
   return { ok: true, belleWhole: whole.buffer };
  }
  if (url.endsWith('index.wasm')) {
   window.belleTrace.mark('engine asked');
   const type = { status: 200, headers: { 'Content-Type': 'application/wasm' } };
   if (typeof DecompressionStream === 'function') return new Response((await engine).stream().pipeThrough(new DecompressionStream('gzip')), type);
   return new Response(unpack(new Uint8Array(await new Response(await engine).arrayBuffer())), type);
  }
  const film = Object.keys(PIECES.films).find((f) => url.endsWith(f));
  if (film) return new Response(await piece(PIECES.films[film][0], PIECES.films[film][1], film, false), { status: 200, headers: { 'Content-Type': 'video/mp4' } });
  return real(input, init);
 };
}
</script>
		<script src="index.js"></script>''')
import pathlib
notes=pathlib.Path(__file__).with_name('notes.html').read_text()
import base64
assert notes.count('PIXELFONT')==1
notes=notes.replace('PIXELFONT',base64.b64encode(pathlib.Path(__file__).with_name('pixel.woff').read_bytes()).decode())
# Draw behind the camera of a phone too, instead of leaving a black strip there.
assert s.count('initial-scale=1.0">')==1
s=s.replace('initial-scale=1.0">','initial-scale=1.0, viewport-fit=cover">')
assert s.count('</body>')==1
s=s.replace('</body>',notes+'\n\t</body>')
import json,os
# The engine copies a whole recording every time it starts to play, 40 MB for the
# battle music: 43 ms in one picture on the owner's phone. Web Audio lets any
# number of players share one recording, so it is handed over as it is.
from audio_staging import direct_channels
engine=pathlib.Path(p).with_name('index.js')
original=engine.read_text()
e=direct_channels(original)
if 'getAudioBuffer(){return this._audioBuffer}' not in e:
    assert e.count('getAudioBuffer(){return this._duplicateAudioBuffer()}')==1
    e=e.replace('getAudioBuffer(){return this._duplicateAudioBuffer()}','getAudioBuffer(){return this._audioBuffer}')
# An iPhone hung for ever at the full bar (Stephen's friend, December 31, 193). The engine asks the browser's storage for the
# saved scores and waits without any limit, and WebKit is known not to answer inside a frame. Twenty ticks of a fifth of a second, then it goes on.
# Ticks and not one long timer: a phone that is busy building shaders must not count as a storage that does not answer.
_wait="return new Promise(function(resolve,reject){FS.syncfs(true,function(err){if(err){"
_limit="return new Promise(function(resolve,reject){var over=false,ticks=0,limit=setInterval(function(){if(++ticks<20)return;clearInterval(limit);over=true;GodotFS._mount_points=[];GodotFS._idbfs=false;window.belleStorage='silent';GodotRuntime.print('The storage does not answer, the game goes on without it');resolve(new Error('The storage does not answer'))},200);FS.syncfs(true,function(err){if(over)return;clearInterval(limit);if(err){"
if _limit not in e:
    assert e.count(_wait)==1
    e=e.replace(_wait,_limit)
# The joined game goes from the page to the engine's files as it is, without being read, joined and copied once more.
for _a,_b in (("\t\treturn fetch(file).then(function (response) {\n","\t\treturn fetch(file).then(function (response) {\n\t\t\tif (response.belleWhole) { const whole = response.belleWhole; response.belleWhole = null; tracker[file].loaded = whole.byteLength; tracker[file].done = true; return whole; }\n"),
              ("FS.writeFile(path,new Uint8Array(buffer))","FS.writeFile(path,new Uint8Array(buffer),{canOwn:buffer instanceof ArrayBuffer})")):
    if _b not in e:
        assert e.count(_a)==1,_a
        e=e.replace(_a,_b)
if e!=original:
    engine.write_text(e)
assert s.count('SOUND_GUARD')==1
s=s.replace('SOUND_GUARD',pathlib.Path(__file__).with_name('sound_guard.js').read_text())
s=s.replace('WEB_MUSIC',pathlib.Path(__file__).with_name('web_music.js').read_text())
# Each voice told the page its position 345 times a second, 17 voices at once. Eleven times is enough.
_w=pathlib.Path(sys.argv[1]).with_name('index.audio.position.worklet.js')
if _w.exists():
    _t=_w.read_text(); _a="this.port.postMessage({ type: 'position', data: this.position });"
    if 'this.turn' not in _t:
        assert _t.count(_a)==1; _w.write_text(_t.replace(_a,"this.turn = ((this.turn || 0) + 1) % 32;\n\t\t\t\tif (this.turn === 1) { "+_a+" }"))
assert s.count('INFLATE_JS')==1
s=s.replace('INFLATE_JS',pathlib.Path(__file__).with_name('inflate.js').read_text())
assert s.count('EARLY_SHADERS')==1
s=s.replace('EARLY_SHADERS',pathlib.Path(__file__).with_name('early_shaders.js').read_text())
assert s.count('"PIECES_JSON"')==1
s=s.replace('"PIECES_JSON"',json.dumps(json.load(open(os.path.join(os.path.dirname(p),'pieces.json')))))
# Its own bar shows what really arrives. The engine's counter knows nothing of the pieces.
a=s.index("\t\t\t'onProgress': function (current, total) {"); z=s.index('\t\t}).then(() => {',a)
s=s[:a]+s[z:]
s=s.replace('<progress id="status-progress"></progress>','<progress id="status-progress"></progress><div id="bbLoad"></div>')
s=s.replace('\t\t</style>','#status-progress{appearance:none;-webkit-appearance:none;height:16px;border:3px solid #7ff6ff;background:#0b051f;border-radius:0;color:#ffe14a}#status-progress::-webkit-progress-bar{background:#0b051f}#status-progress::-webkit-progress-value{background:#ffe14a}#status-progress::-moz-progress-bar{background:#ffe14a}#bbLoad{position:absolute;left:0;right:0;bottom:calc(10% + 30px);text-align:center;color:#ffe14a;font:22px/1 BellesPixel,ui-monospace,monospace;text-shadow:0 2px 0 #000,0 0 10px #000}#bbStuck{position:absolute;left:8%;right:8%;bottom:calc(10% + 66px);text-align:center;color:#fff;font:14px/1.35 system-ui,sans-serif;text-shadow:0 1px 2px #000}\n\t\t</style>',1)
open(p,'w').write(s)
