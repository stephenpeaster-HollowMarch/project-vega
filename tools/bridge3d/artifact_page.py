import sys
p=sys.argv[1]; s=open(p).read()
s=s.replace('"ensureCrossOriginIsolationHeaders":true','"ensureCrossOriginIsolationHeaders":false')
s=s.replace('<title>Bullet Belles</title>','<title>Bullet Belles</title>\n<meta name="claude:search" content="A playable build of Bullet Belles, a portrait 3D squad shooter. Steer Vega across a sea bridge, recruit blue soldiers from the side conveyors, hold back a red robot horde and beat the giant Dreadnought boss. Drag to move, tap the ability at the lower right, and send marked screenshots with Comment.">')
s=s.replace('<script src="index.js"></script>','''<script>
{
 const real = window.fetch.bind(window);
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
 // The engine is larger than one file may be here, so it ships in two parts.
 window.fetch = async (input, init) => {
  const url = String(input && input.url || input);
  if (url.endsWith('/playtest')) {
   try { return await saveComment(init && init.body || await input.text()); }
   catch (error) { console.warn('Comment not saved', error); return new Response('{}', { status: 500 }); }
  }
  if (url.endsWith('index.pck')) return real('game.bin', init);
  if (!url.endsWith('index.wasm')) return real(input, init);
  const parts = await Promise.all(['engine0.bin', 'engine1.bin'].map((p) => real(p).then((r) => {
   if (!r.ok) throw new Error('Could not load ' + p);
   return r.arrayBuffer();
  })));
  return new Response(new Blob(parts, { type: 'application/wasm' }), { status: 200, headers: { 'Content-Type': 'application/wasm' } });
 };
}
</script>
		<script src="index.js"></script>''')
open(p,'w').write(s)
