// Nyx gameplay study. Run with Node 24 from the installed vega-lab workspace.
// The fixed bridge camera looks down toward -Z. Merge geometry per moving joint.
import * as T from 'three'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
import {mergeGeometries, mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js'
import {writeFile} from 'node:fs/promises'
const model=new T.Group()
model.name='Nyx'
// Match Vega's hip space (+Z forward, -X screen right). Author the
// shapes in the original camera coordinates and convert at each pivot.
model.rotation.y=Math.PI
model.scale.setScalar(.22)
const material=new T.MeshStandardMaterial({vertexColors:true})
const joints=new Map()
let active
function joint(parent,name,pivot){
 const node=new T.Group()
 node.name=name
 const origin=v(pivot)
 node.position.copy(origin).sub(joints.get(parent)?.origin??new T.Vector3())
 node.position.multiply(new T.Vector3(-1,1,-1))
 parent.add(node)
 joints.set(node,{origin,parts:[]})
 active=node
 return node
}
const ink=0x18152e, steel=0x484065, violet=0x7641de, pale=0xd6acff, ice=0x6efaff
const white=0xeeeaff, hair=0x9952ef, skin=0xf4b494
const v=p=>new T.Vector3(...p)
function bake(g,c){
 if(!g.attributes.position.array.every(Number.isFinite)) throw new Error("Nonfinite geometry")
 const part=g.index?g.toNonIndexed():g
 part.deleteAttribute('uv')
 part.computeVertexNormals()
 const colors=new Float32Array(part.attributes.position.count*3)
 const color=new T.Color(c)
 for(let i=0;i<colors.length;i+=3) color.toArray(colors,i)
 part.setAttribute('color',new T.BufferAttribute(colors,3))
 joints.get(active).parts.push(part)
}
function box(c,x,y,z,w,h,d){
 bake(new T.BoxGeometry(w,h,d).translate(x,y,z),c)
}
function oval(c,x,y,z,w,h,d){
 bake(new T.SphereGeometry(1,12,9).scale(w,h,d).translate(x,y,z),c)
}
function link(c,a,b,r,t=r){
 const axis=v(b).sub(v(a))
 const q=new T.Quaternion().setFromUnitVectors(v([0,1,0]),axis.clone().normalize())
 const center=v(a).lerp(v(b),.5)
 bake(new T.CylinderGeometry(t,r,axis.length(),10).applyQuaternion(q).translate(...center),c)
}
const hips=joint(model,'Hips',[0,0,0])
const spine=joint(hips,'Spine',[0,5.48,0])
// Split coat and staggered stance.
for(const s of [-1,1]){
 const hip=[.45*s,5,0], knee=[.78*s,3,.12*s], heel=[1.06*s,.5,.42*s]
 const side=s>0?'R':'L'
 const thigh=joint(hips,'Thigh'+side,hip)
 link(ink,hip,knee,.54,.31)
 const shin=joint(thigh,'Shin'+side,knee)
 oval(ink,...knee,.34,.34,.34)
 link(steel,knee,heel,.34,.25)
 link(violet,knee,[.83*s,2.54,.18*s],.37,.39)
 joint(shin,'Foot'+side,heel)
 box(ink,heel[0],.31,heel[2]-.22,.62,.6,1.08)
 box(ice,heel[0],.19,heel[2]+.32,.46,.1,.04)
 joint(hips,'Coat'+side,[.42*s,5.88,.25])
 link(white,[.42*s,5.88,.25],[1.04*s,3.86,.98],.42,.55)
 link(violet,[1.04*s,3.86,.98],[1.1*s,3.62,1.02],.55,.55)
}
active=hips
oval(ink,0,5.24,0,.99,.76,.67)
active=spine
link(ink,[0,5.48,0],[0,7.21,-.28],.63,.94)
link(violet,[0,5.37,0],[0,5.7,0],.88,.82)
oval(white,0,7,-.23,1.1,.72,.68)
link(skin,[0,7.32,-.25],[0,8.16,-.3],.31)
for(const s of [-1,1]){
 const shoulder=[.91*s,7,-.21], elbow=[1.31*s,6.03,-.54]
 const grip=s>0?[1.21,6.37,-1.28]:[.64,6.58,-1.87]
 link(white,shoulder,elbow,.43,.32)
 oval(violet,...shoulder,.46,.47,.51)
 link(ink,elbow,grip,.34,.26)
 oval(steel,...grip,.28,.29,.3)
}
// Twin accelerator rails with an exposed cyan core.
box(ink,1.48,6.9,-1.09,1.05,1.03,3.2)
box(steel,1.48,7.36,-1.08,.92,.28,2.65)
box(ice,1.48,7.52,-1.08,.28,.05,2.13)
for(const x of [1.16,1.8]){
 box(violet,x,6.99,-3.69,.35,.62,3.95)
 box(white,x,7.3,-3.9,.31,.12,3.3)
 box(ink,x,7,-5.49,.44,.78,.58)
 box(ice,x,7.41,-5.5,.28,.07,.37)
}
box(ice,1.48,6.99,-3.64,.19,.22,2.68)
oval(skin,0,8.1,-.35,.65,.77,.65)
oval(hair,0,8.44,-.19,.81,.82,.76)
for(const s of [-1,1]){
 active=spine
 oval(ink,.26*s,8.14,-.95,.09,.13,.045)
 link(violet,[.51*s,8.82,-.54],[.69*s,7.65,-.54],.23,.035)
 link(ink,[.58*s,8.62,.02],[.98*s,8.85,.34],.26,.3)
 link(ice,[.88*s,8.79,.27],[1.01*s,8.85,.35],.32)
 const tie=[s,8.85,.35], bend=[1.74*s,8.22,1.07], end=[1.94*s,6.75,1.81]
 joint(spine,s>0?"TailR":"TailL",tie)
 link(hair,tie,bend,.32,.49)
 link(hair,bend,end,.49,.31)
 link(pale,end,[1.45*s,5.26,2.26],.32,.01)
 link(pale,[1.32*s,8.66,.97],[1.96*s,7.04,2.05],.14,.035)
}
let triangles=0
for(const [node,{origin,parts}] of joints){
 const geo=mergeVertices(mergeGeometries(parts))
 geo.translate(-origin.x,-origin.y,-origin.z).scale(-1,1,-1)
 triangles+=geo.index.count/3
 node.add(new T.Mesh(geo,material))
}
globalThis.FileReader=class{
 async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer();this.onloadend()}
}
const glb=await new GLTFExporter().parseAsync(model,{binary:true})
await writeFile(new URL('../bridge3d/nyx.glb',import.meta.url),new Uint8Array(glb))
console.log(triangles,'triangles',glb.byteLength,'bytes')
