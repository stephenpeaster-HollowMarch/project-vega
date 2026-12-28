import * as T from 'three'
import {OrbitControls} from 'three/addons/controls/OrbitControls.js'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
import {vega} from './model.js'
const $=id=>document.getElementById(id)
const r=new T.WebGLRenderer({antialias:true,alpha:true})
r.setPixelRatio(Math.min(devicePixelRatio,1.65));document.body.append(r.domElement)
r.domElement.style.background='radial-gradient(ellipse at 50% 42%, #4b5166 0%,#272c40 40%,#111522 75%)'
const scene=new T.Scene(),camera=new T.PerspectiveCamera(31,1,.02,130),ctl=new OrbitControls(camera,r.domElement)
ctl.enablePan=false;ctl.minDistance=.61;ctl.maxDistance=18;ctl.maxPolarAngle=1.71
scene.add(new T.HemisphereLight(0xfff5f1,0xe5cde0,1.52))
function light(color,p,power){const l=new T.DirectionalLight(color,power);l.position.set(...p);scene.add(l)}
light(0xffefe0,[-4,6,5],2.22);light(0x87ccff,[4,4,-5],2.65)
const models=[0,1,2].map(vega)
let dirty=true;ctl.addEventListener('change',()=>dirty=true)
let choice=0,view='front',battle=false,paused=false
const stage=new T.Group(),bridge=new T.Group()
scene.add(stage,bridge,...models)
function solid(parent,g,c,x,y,z){
 const m=new T.Mesh(g,new T.MeshStandardMaterial({color:c}));parent.add(m);m.position.set(x,y,z);return m
}
for(const [rad,y,col] of [[.93,-.072,0x171d2c],[.9,-.05,0xff8f21],[.89,-.034,0x31384b]]){
 solid(stage,new T.CylinderGeometry(rad,rad,.044,80),col,0,y,0)
}
for(let i=0;i<60;i++){
 const a=i*Math.PI/30
 solid(stage,new T.BoxGeometry(.007,.004,i%5?.029:.067),i%5?0x717888:0xffc948,Math.sin(a)*.84,-.011,Math.cos(a)*.84).rotation.y=a
}
const shadow=solid(scene,new T.CircleGeometry(.48,32),0x111625,0,-.008,0)
shadow.rotation.x=-Math.PI/2;shadow.scale.y=.55
const cube=new T.BoxGeometry(1,1,1)
function block(x,y,z,w,h,d,c){solid(bridge,cube,c,x,y,z).scale.set(w,h,d)}
block(0,-.17,-25,14,.3,58,0x252c40)
for(const s of [-1,1]){
 block(s*7,.05,-25,.24,.44,58,0x111520)
 block(s*6.81,.035,-25,.06,.03,58,0xffaa28)
 block(s*2.3,-.014,-25,.037,.013,58,0x576888)
}
for(let i=0;i<22;i++)block(0,-.014,3-i*2.65,14,.012,.032,0x141826)
// Merge each drone into a single colored mesh and move the formation on the GPU.
const parts=[]
function part(g,c,x,y,z){
 g.translate(x,y,z);const a=new Float32Array(g.attributes.position.count*3)
 const color=new T.Color(c);for(let i=0;i<a.length;i+=3)color.toArray(a,i)
 g.setAttribute('color',new T.BufferAttribute(a,3))
 parts.push(g.index?g.toNonIndexed():g)
}
part(new T.IcosahedronGeometry(.278,0),0xca183b,0,.61,0)
part(cube.clone().scale(.36,.29,.32),0xff3c40,0,.941,0)
part(cube.clone().scale(.337,.083,.074),0xffd059,0,.933,.16)
for(const s of [-1,1]){
 part(new T.CylinderGeometry(.092,.063,.434,5).rotateX(.31*s),0x452035,s*.118,.246,0)
 part(new T.IcosahedronGeometry(.154,0),0xff2844,s*.25,.682,.027)
}
const mat=new T.MeshStandardMaterial({vertexColors:true,flatShading:true}),clock={value:0}
mat.onBeforeCompile=sh=>{
 sh.uniforms.march=clock
 sh.vertexShader='uniform float march;\n'+sh.vertexShader.replace('#include <begin_vertex>',`
 vec3 transformed=position;
 float phase=instanceMatrix[3].x*12.+instanceMatrix[3].z*21.+march*10.;
 transformed.z+=mod(instanceMatrix[3].z+march*1.4,50.)-instanceMatrix[3].z-54.;
 transformed.y+=abs(sin(phase))*.076;
 if(position.y<.4)transformed.z+=sin(phase)*sign(position.x)*.096;
 `)
}
const enemies=new T.InstancedMesh(mergeGeometries(parts),mat,2048)
enemies.frustumCulled=false;bridge.add(enemies)
function populate(){
 dirty=true;enemies.count=Number($('count').value)
 const rows=Math.ceil(enemies.count/24)
 for(let i=0;i<enemies.count;i++){
  const j=Math.floor(i/24)
  enemies.setMatrixAt(i,new T.Matrix4().makeTranslation((i%24-11.5)*.552+.07*Math.sin(i*89),0,49.6-j*50/rows+.32*Math.sin(i*55)))
 }
 enemies.instanceMatrix.needsUpdate=true
}
populate();$('count').onchange=populate
function select(i){
 dirty=true;choice=i;models.forEach((m,k)=>{m.visible=i===k})
 document.querySelectorAll('main button').forEach((b,k)=>b.classList.toggle('on',k===i))
}
document.querySelectorAll('main button').forEach((b,k)=>b.onclick=()=>select(k))
function show(mode){
 dirty=true;view=mode;battle=mode==='horde';stage.visible=!battle;bridge.visible=battle
 $('stress').hidden=!battle
 $('studio').classList.toggle('on',!battle);$('horde').classList.toggle('on',battle)
 const narrow=innerWidth<=740
 const d=Math.max(narrow?5.32:4.4,1.94/camera.aspect)
 ctl.target.set(0,narrow?.842:.934,0)
 camera.position.set(mode==='front'?.14:0,1.163,mode==='back'?-d:d)
 if(mode==='closeup'){ctl.target.set(0,1.505,0);camera.position.set(.12,1.53,1.01)}
 for(const m of models)m.rotation.y=battle?Math.PI:0
 if(battle){
  ctl.autoRotate=false;$('spin').classList.remove('on')
  ctl.target.set(0,.7,narrow?-1.12:-2.05);camera.position.set(0,7,8)
 }
 if(mode==='front')camera.position.set(-d*.245,1.155,d*.97)
 ctl.update()
}
function resize(){r.setSize(innerWidth,innerHeight);camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();show(view)}
window.addEventListener('resize',resize);select(0);resize()
for(const id of ['front','back','closeup','studio','horde'])$(id).onclick=()=>show(id==='studio'?'front':id)
$('spin').onclick=()=>{$('spin').classList.toggle('on',ctl.autoRotate=!ctl.autoRotate)}
$('pause').onclick=()=>{$('pause').textContent=(paused=!paused)?'Resume':'Pause'}
$('save').onclick=async()=>{
 const model=models[choice].clone();model.visible=true;model.rotation.y=0
 const data=await new GLTFExporter().parseAsync(model,{binary:true})
 const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([data]));a.download='Vega-'+model.name+'.glb';a.click()
 setTimeout(()=>URL.revokeObjectURL(a.href),5000)
}
let last=performance.now(),start=last,frames=0
function animate(now){
 const dt=Math.min(.1,(now-last)/1e3);last=now
 if(battle&&!paused)clock.value+=dt
 if(battle)frames++;else{start=now;frames=0}
 if(now-start>1000){$('stats').textContent=enemies.count+' ENEMIES  /  '+Math.round(1000*frames/(now-start))+' FPS';start=now;frames=0}
 ctl.update(dt);if(dirty||battle&&!paused){r.render(scene,camera);dirty=false}requestAnimationFrame(animate)
}
requestAnimationFrame(animate)
