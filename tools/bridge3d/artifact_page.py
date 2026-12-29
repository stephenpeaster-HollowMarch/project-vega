import sys
gzip_engine = "--gzip-engine" in sys.argv[1:]
if gzip_engine: sys.argv.remove("--gzip-engine")
p=sys.argv[1]; s=open(p).read()
pieces=int(sys.argv[2]) if len(sys.argv)>2 else 2 # how many files the game was split into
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
 // The engine and the game are larger than one file may be here, so each ships in parts.
 window.fetch = async (input, init) => {
  const url = String(input && input.url || input);
  if (url.endsWith('/playtest')) {
   try { return await saveComment(init && init.body || await input.text()); }
   catch (error) { console.warn('Comment not saved', error); return new Response('{}', { status: 500 }); }
  }
  const pack = url.endsWith('index.pck');
  if (!pack && !url.endsWith('index.wasm')) return real(input, init);
  const type = pack ? 'application/octet-stream' : 'application/wasm';
  const parts = await Promise.all((pack ? PIECES : ['engine0.bin', 'engine1.bin']).map((p) => real(p).then((r) => {
   if (!r.ok) throw new Error('Could not load ' + p);
   return r.arrayBuffer();
  })));
  return new Response(new Blob(parts, { type }), { status: 200, headers: { 'Content-Type': type } });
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
s=s.replace('PIECES',str(['game%d.bin'%i for i in range(pieces)]))
if gzip_engine:
 import gzip
 folder=pathlib.Path(p).parent
 marker="  const parts = await Promise.all("
 if s.count(marker)!=1: raise ValueError("Unknown artifact template")
 raw=(folder/"index.wasm").read_bytes()
 if raw[:4]!=b"\0asm": raise ValueError("Missing WASM header")
 compressed=gzip.compress(raw,compresslevel=9,mtime=0)
 if gzip.decompress(compressed)!=raw: raise ValueError("Engine round trip failed")
 (folder/"engine-gzip.bin").write_bytes(compressed)
 s=s.replace(marker,"""  if (!pack && typeof DecompressionStream === 'function') {
   try {
    const decoder = new DecompressionStream('gzip');
    const response = await real('engine-gzip.bin');
    if (response.ok && response.body) {
     return new Response(response.body.pipeThrough(decoder), { headers: { 'Content-Type': type } });
    }
   } catch (error) { console.warn('Using split engine files', error); }
  }
"""+marker)
open(p,'w').write(s)
