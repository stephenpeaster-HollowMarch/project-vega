 // The songs lie beside the game. The browser unpacks them beside the running picture and plays them
 // itself, through the same limiter as everything else (sound_guard.js). src/web_tune.gd talks to this.
 window.belleTunes = (() => {
  const get = (id) => real('music_' + id + '.bin').then((r) => r.ok ? r.arrayBuffer() : null);
  const kept = {}; let all = 1, away = false, master = null;
  const ctx = () => window.belleSound;
  const door = () => { if (!master) { master = ctx().createGain(); master.gain.value = all; master.connect(ctx().destination); } return master; };
  const loud = () => { if (master) master.gain.setTargetAtTime(away ? 0 : all, ctx().currentTime, 0.015); };
  document.addEventListener('visibilitychange', () => { away = document.hidden; loud(); });
  const at = (k) => { if (!k.source) return k.from; const p = k.from + (ctx().currentTime - k.began) * k.rate, long = k.buffer.duration; return p < long ? p : k.loop + (p - long) % Math.max(0.05, long - k.loop); };
  const halt = (k) => { if (!k.source) return; const s = k.source; k.source = null; try { s.stop(); } catch (error) {} s.disconnect(); };
  const run = (k) => { const s = ctx().createBufferSource(); s.buffer = k.buffer; s.loop = true; s.loopStart = k.loop; s.loopEnd = k.buffer.duration; s.playbackRate.value = k.rate; s.connect(k.gain); k.began = ctx().currentTime; k.source = s; s.start(0, Math.min(k.from, k.buffer.duration - 0.05)); };
  return {
   can() { return !!ctx() && typeof ctx().decodeAudioData === 'function'; },
   bring(id, done) { get(id).then((b) => done(id, b), () => done(id, null)); }, // for the engine, when the browser cannot
   ready(id, loop, done) { get(id).then((b) => b ? ctx().decodeAudioData(b) : null).then((buffer) => {
     if (!buffer) return done(id, 0);
     const gain = ctx().createGain(); gain.gain.value = 0; gain.connect(door()); kept[id] = { buffer, loop, gain, rate: 1, from: 0, began: 0, source: null, held: false }; done(id, buffer.duration); }).catch(() => done(id, 0)); },
   play(id, from) { const k = kept[id]; if (!k) return; halt(k); k.from = from; k.held = false; run(k); },
   stop(id) { const k = kept[id]; if (k) { halt(k); k.from = 0; } },
   level(id, to) { const k = kept[id]; if (k) k.gain.gain.setTargetAtTime(to, ctx().currentTime, 0.012); },
   rate(id, to) { const k = kept[id]; if (!k) return; k.from = at(k); k.began = ctx().currentTime; k.rate = to; if (k.source) k.source.playbackRate.value = to; },
   hold(id, on) { const k = kept[id]; if (!k || on === k.held) return; if (on) { k.was = !!k.source; k.from = at(k); halt(k); } else if (k.was) run(k); k.held = on; },
   at(id) { const k = kept[id]; return k ? at(k) : 0; },
   drop(id) { const k = kept[id]; if (!k) return; halt(k); k.gain.disconnect(); delete kept[id]; },
   master(to) { all = to; loud(); },
  };
 })();
