// Two lists of prepared programs become one: merge_programs.cjs <main> <more> <out>
// For a learning run that did not reach every scene. The order of the main list stays.
const fs=require('fs'),zlib=require('zlib');const [,,main,more,out]=process.argv;
const read=(f)=>{const p=JSON.parse(zlib.gunzipSync(fs.readFileSync(f)));p.texts=p.texts.map((t)=>t.map((n)=>p.lines[n]).join('\n'));delete p.lines;return p;};
const a=read(main),b=read(more);if(a.engine!==b.engine)throw new Error('two different engines');
const at=new Map(a.texts.map((t,i)=>[t,i])),have=new Set(a.list.map((l)=>JSON.stringify(l)));let added=0;
for(const l of b.list){const m=l.slice();for(const i of [0,1]){const t=b.texts[l[i]];if(!at.has(t)){at.set(t,a.texts.length);a.texts.push(t);}m[i]=at.get(t);}const k=JSON.stringify(m);if(!have.has(k)){have.add(k);a.list.push(m);added++;}}
const lines=[],seen=new Map();a.texts=a.texts.map((t)=>t.split('\n').map((x)=>{if(!seen.has(x)){seen.set(x,lines.length);lines.push(x);}return seen.get(x);}));a.lines=lines;
fs.writeFileSync(out,zlib.gzipSync(JSON.stringify(a),{level:9}));console.log('programs',a.list.length,'added',added);
