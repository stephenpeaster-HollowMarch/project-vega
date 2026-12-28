import * as T from 'three'
import {mergeVertices,mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js'
const V=(...a)=>new T.Vector3(...a),pi=Math.PI
const black=0x221e2b,ink=0x120e1c,leather=0x393342,gold=0xffb43c,skin=0xbd613d,orange=0xff5612,hair=0xfff4ec,shade=0xd9babc
export function vega(style){
 const arcade=style===1,flat=style===2,N=flat?10:24
 const root=new T.Group(), mats=new Map()
 function group(parent,name,x=0,y=0,z=0){
  const g=new T.Group();g.name=name;g.position.set(x,y,z);parent.add(g);return g
 }
 function mesh(p,geo,c,x=0,y=0,z=0){
  if(!mats.has(c))mats.set(c,new T.MeshStandardMaterial({color:c,roughness:c===gold?.34:.78,metalness:c===gold?.45:0,side:T.DoubleSide,flatShading:flat,emissive:c===0xffec56?0xff9011:0}))
  const m=new T.Mesh(geo,mats.get(c));p.add(m);m.position.set(x,y,z);return m
 }
 function ball(p,c,x,y,z,w,h,d){
  const m=mesh(p,new T.SphereGeometry(1,w<.13?12:N,flat?7:w<.13?8:14),c,x,y,z);m.scale.set(w,h,d);return m
 }
 function box(p,c,x,y,z,w,h,d,r=.03){
  return mesh(p,new RoundedBoxGeometry(w,h,d,1,r),c,x,y,z)
 }
 function hoop(p,c,x,y,z,r,t){
  return mesh(p,new T.TorusGeometry(r,t,6,N),c,x,y,z)
 }
 function line(p,c,w,...pts){
  return mesh(p,new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(a=>V(...a))),Math.max(3,pts.length*3),w,6,false),c)
 }
 // Rings run from bottom to top. Each row is height, half width, half depth and center offsets.
 function loft(p,c,rows,n=N){
  const points=[],idx=[]
  rows.forEach(([y,w,d,x=0,z=0],i)=>{
   for(let j=0;j<n;j++){
    const a=2*pi*j/n
    points.push(x+w*Math.sin(a),y,z+d*Math.cos(a))
    const k=i*n+j,l=i*n+(j+1)%n
    if(i) idx.push(k-n,l-n,k,k,l-n,l)
   }
  })
  const end=(rows.length-1)*n
  for(let i=1;i<n-1;i++)idx.push(0,i+1,i,end,end+i,end+i+1)
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(points,3));g.setIndex(idx);g.computeVertexNormals()
  return mesh(p,g,c)
 }
 const hips=group(root,'Hips')
 const torso=group(hips,'Spine',0,5.48)
 const head=group(torso,'Head',0,2.91,.03)
 head.scale.setScalar(arcade?1.43:flat?1.16:1.04)
 head.rotation.z=-.06
 const stance=arcade?1.16:flat?1.08:1
 loft(hips,black,[[4.99,.78,.54],[5.24,.99,.63],[5.49,.93,.57],[5.88,.69,.45]])
 for(const s of [-1,1]){
  const leg=group(hips,s<0?'Thigh.R':'Thigh.L',s*.49,5.14,0)
  leg.rotation.z=s*.138*stance
  loft(leg,skin,[[-1.98,.275,.281,0,.097],[-1.76,.31,.34,0,.08],[-1.36,.381,.392],[-.88,.478,.48],[-.51,.51,.511],[-.2,.5,.495],[.08,.43,.45]])
  loft(leg,black,[[-.36,.52,.53],[-.25,.536,.55],[.09,.528,.574],[.33,.418,.46]])
  loft(leg,leather,[[-.366,.523,.538],[-.29,.533,.549]])
  const shin=group(leg,s<0?'Shin.R':'Shin.L',0,-1.94,.096)
  shin.rotation.z=s*.025
  loft(shin,skin,[[-.81,.291,.297,0,-.12],[-.63,.305,.317,0,-.1],[-.29,.261,.28],[0,.279,.29],[.22,.27,.279,0,-.035]])
  const boot=group(shin,'Boot',0,0,0)
  boot.rotation.y=s*.23;boot.scale.x=arcade?1.15:1
  loft(boot,black,[[-2.83,.264,.34,0,-.12],[-2.43,.23,.245,0,-.1],[-2.04,.226,.236,0,-.11],[-1.45,.279,.303,0,-.13],[-1.06,.339,.37,0,-.14],[-.76,.324,.349,0,-.13]])
  for(const [y,w,z] of [[-.99,.35,.245],[-2.28,.258,.144]]){
   loft(boot,leather,[[y-.084,w,w+.028,0,-.115],[y+.084,w,w+.028,0,-.115]])
   box(boot,gold,s*.19,y,z-.058,.167,.144,.054)
   box(boot,ink,s*.19,y,z-.022,.105,.083,.022)
  }
  for(let i=0;i<7;i++){
   const y=-1.14-i*.15,z=.24-i*.016
   for(const j of [-1,1]){
    line(boot,0x8c6450,.019,[.105*j,y,z-.022],[0,y-.075,z+.006],[-.105*j,y-.15,z-.029])
    ball(boot,gold,.117*j,y,z-.02,.029,.029,.029)
   }
  }
  const foot=group(boot,'Foot',0,-2.68,-.04);foot.rotation.z=-s*.163*stance
  box(foot,black,0,-.005,.195,.577,.452,1.064,.19)
  box(foot,ink,0,-.203,.21,.615,.162,1.13,.065)
  box(foot,ink,0,-.302,-.15,.57,.20,.42)
  box(foot,ink,0,-.307,.49,.601,.144,.55)
  box(foot,leather,0,.065,.47,.579,.20,.51,.09)
 }
 loft(torso,skin,[[.15,.77,.46],[.47,.637,.407],[.83,.581,.375],[1.31,.735,.471],[1.93,.778,.457],[2.096,.726,.35],[2.24,.28,.24],[2.81,.235,.224]])
 ball(torso,0x853a2e,0,.69,.396,.019,.045,.017)
 loft(torso,black,[[1.14,.68,.451],[1.29,.72,.503],[1.55,.856,.552,0,.06],[1.78,.855,.552,0,.06],[1.94,.737,.41],[2.11,.401,.335]])
 loft(torso,ink,[[1.13,.696,.473],[1.25,.721,.50]])
 loft(torso,black,[[2.107,.38,.323],[2.22,.317,.283]])
 box(torso,gold,0,2.179,.307,.19,.115,.046)
 // Open cropped jacket, with a dark elastic hem and metallic zipper piping.
 for(const s of [-1,1]){
  loft(torso,orange,[[.80,.128,.369,.647*s,-.072],[1.21,.138,.478,.737*s,-.01],[1.69,.139,.571,.803*s,.022],[1.991,.254,.465,.748*s,0],[2.125,.214,.332,.509*s,-.043],[2.2,.093,.248,.334*s,-.05]])
  loft(torso,black,[[.706,.143,.386,.65*s,-.08],[.866,.142,.401,.65*s,-.08]])
  line(torso,gold,.033,[s*.532,.74,.308],[s*.58,1.23,.475],[s*.617,1.71,.589],[s*.56,1.96,.449],[s*.32,2.199,.234])
 }
 ball(torso,orange,0,1.48,-.318,.849,.744,.229)
 box(torso,black,0,.839,-.354,1.338,.172,.277)
 loft(torso,black,[[2.145,.377,.328],[2.335,.339,.299]])
 for(const s of [-1,1])for(const y of [1.29,1.57]){
  box(torso,black,.244*s,y,-.545,.61,.123,.035).rotation.z=s*.51
 }
 loft(hips,ink,[[5.586,.906,.568],[5.798,.784,.51]])
 for(const s of [-1,1]){
  ball(torso,black,s*.329,1.566,.388,.393,.347,.287)
  line(torso,ink,.022,[s*.32,2.158,.235],[s*.474,1.98,.392],[s*.559,1.81,.553])
  line(torso,leather,.014,[0,1.179,.476],[s*.274,1.222,.513],[s*.61,1.278,.363])
 }
 box(hips,gold,0,5.711,.545,.33,.224,.075)
 box(hips,0x9f5526,0,5.711,.591,.204,.108,.026)
 for(const s of [-1,1]){
  box(hips,gold,s*.448,5.696,.465,.095,.193,.062).rotation.y=s*.58
  box(hips,leather,s*.929,5.457,.065,.291,.57,.396,.061).rotation.z=-s*.21
  box(hips,gold,s*.924,5.546,.273,.11,.072,.047)
  const arm=group(torso,s<0?'UpperArm.R':'UpperArm.L',s*.881,1.921)
  arm.rotation.z=s*(s<0?.36:.27)
  loft(arm,orange,[[-1.42,.245,.238],[-1.27,.367,.351],[-1.16,.308,.311],[-1.055,.391,.371],[-.82,.321,.326],[-.41,.334,.335],[-.067,.304,.314],[.128,.208,.234],[.188,.081,.093]])
  for(const y of [-.45,-.69])for(const k of [-1,1]){
   line(arm,black,.06,[s*.177,y+.07,.264*k],[s*.303,y-.014,.144*k],[s*.344,y-.086,0])
  }
  loft(arm,black,[[-1.549,.226,.236],[-1.359,.276,.259]])
  const elbow=group(arm,'Forearm',0,-1.5)
  elbow.rotation.x=s<0?-.35:-.147
  loft(elbow,skin,[[-.798,.131,.146],[-.426,.166,.182],[-.151,.211,.219],[.032,.199,.212]])
  loft(elbow,black,[[-.914,.153,.171],[-.728,.16,.17]])
  box(elbow,gold,0,-.82,.164,.116,.069,.038)
  const hand=group(elbow,'Hand',0,-1.096)
  ball(hand,black,0,0,0,.171,.258,.159)
  for(let i=0;i<4;i++)ball(hand,skin,(i-1.5)*.064,-.232,.062,.039,.127-Math.abs(i-1.5)*.018,.059)
  ball(hand,black,-s*.139,-.028,.115,.074,.145,.082)
  if(s<0){
   const gun=group(hand,'Plasma cannon',0,-.18,.015)
   gun.rotation.z=.36;gun.rotation.x=.81;gun.rotation.y=-.163
   box(gun,leather,0,.122,0,.231,.233,.571)
   gun.scale.setScalar(arcade?1.14:flat?1.07:1)
   box(gun,black,0,-.39,.72,.715,.826,3.39,.123)
   box(gun,ink,0,-.41,1.71,.848,.909,1.62,.138)
   box(gun,leather,0,-.36,.053,.79,.766,1.22,.105)
   box(gun,black,0,-.395,-1.18,.574,.739,.684)
   box(gun,gold,0,-.39,-1.49,.595,.75,.092)
   box(gun,leather,0,-.39,2.45,.928,.971,.211,.089)
   for(const side of [-1,1]){
    for(let i=-1;i<=1;i++)box(gun,0xffec56,.429*side,-.397+i*.184,1.715,.058,.088,.914)
    box(gun,gold,side*.413,-.478,-.286,.055,.654,.126)
   }
   for(const [z,r,c] of [[2.566,.399,ink],[2.598,.317,orange],[2.634,.202,0xffec56]])
    ball(gun,c,0,-.39,z,r,r,.049)
  }
 }
 // Face features follow the curved surface of the jaw and forehead.
 const face=[[-.468,.014,.022,0,.26],[-.444,.092,.123,0,.168],[-.411,.159,.186,0,.13],[-.298,.292,.286,0,.083],[-.156,.374,.368,0,.053],[.044,.418,.433,0,.003],[.24,.42,.436],[.419,.344,.341],[.523,.176,.211]]
 loft(head,skin,face,36)
 function surf(x,y,d=.01){
  const i=face.findIndex(r=>r[0]>y),a=face[i-1],b=face[i]
  const t=(y-a[0])/(b[0]-a[0]),f=k=>T.MathUtils.lerp(a[k]||0,b[k]||0,t)
  return [x,y,f(4)+f(2)*Math.sqrt(Math.max(0,1-(x/f(1))**2))+d]
 }
 function patch(c,points,d){
  const a=points.map(([x,y])=>new T.Vector2(x,y))
  const g=new T.BufferGeometry().setFromPoints(a.map(q=>V(...surf(q.x,q.y,d))))
  g.setIndex(T.ShapeUtils.triangulateShape(a,[]).flat());g.computeVertexNormals()
  mesh(head,g,c)
 }
 for(const s of [-1,1]){
  const eye=arcade?1.15:1
  const shape=(c,d,...a)=>patch(c,a.map(([x,y])=>[x*s,y*eye]),d)
  shape(ink,.021,[.055,-.072],[.118,.013],[.247,.044],[.331,.087],[.307,.032],[.357,.066],[.271,-.037],[.211,-.078],[.109,-.081])
  shape(0xfff5e8,.029,[.072,-.064],[.14,-.003],[.221,.015],[.277,.019],[.239,-.044],[.177,-.076],[.11,-.077])
  for(const [w,h,c,d,x,y] of [[.063,.057,ink,.036,.174,-.026],[.05,.047,0xffb11a,.044,.174,-.026],[.024,.04,ink,.055,.174,-.021],[.013,.013,0xffffff,.064,.157,.001]]){
   const iris=ball(head,c,...surf(s*x,y,d),w,h*eye,.012);iris.rotation.y=s*.413
  }
  shape(black,.024,[.057,.129],[.102,.116],[.241,s>0?.18:.157],[.322,.158],[.245,s>0?.211:.194],[.182,.152])
  ball(head,skin,s*.393,-.119,0,.085,.126,.068)
  hoop(head,gold,s*.42,-.29,.094,.105,.017).scale.x=.715
 }
 ball(head,skin,0,-.147,.414,.029,.035,.037)
 line(head,0x833e2e,.008,surf(-.026,-.174,.018),surf(.006,-.181,.027),surf(.031,-.166,.017))
 patch(0x66252a,[[-.135,-.252],[-.038,-.259],[.064,-.241],[.155,-.193],[.107,-.264],[.055,-.298],[-.002,-.311],[-.067,-.298]],.028)
 patch(0xfff6ea,[[-.106,-.262],[.005,-.268],[.129,-.231],[.074,-.276],[-.026,-.289]],.04)
 const comm=group(head,'Headset',.427,-.093,.09)
 ball(comm,black,0,0,0,.128,.171,.171)
 hoop(comm,orange,.104,0,0,.084,.015).rotation.y=pi/2
 line(comm,black,.016,[.04,-.033,.092],[.019,-.117,.216],[-.107,-.158,.295],[-.193,-.162,.306])
 ball(comm,ink,-.193,-.162,.306,.06,.025,.029)
 // Swept, tapered locks with individually modeled braid segments.
 function lock(p,c,w,...a){
  const curve=new T.CatmullRomCurve3(a.map(q=>V(...q))),g=new T.TubeGeometry(curve,10,w,flat?5:9,false)
  const ps=g.attributes.position,seg=flat?6:10
  for(let i=0;i<ps.count;i++){
   const u=Math.floor(i/seg)/10
   const pt=V().fromBufferAttribute(ps,i).lerp(curve.getPointAt(u),1-(.34+.66*Math.sin(pi*(u**.7)))*(1-u**4))
   ps.setXYZ(i,pt.x,pt.y,pt.z)
  }
  g.computeVertexNormals();mesh(p,g,c)
 }
 ball(head,shade,0,.076,-.18,.528,.625,.467)
 ball(head,hair,0,.323,-.084,.508,.411,.511)
 for(const s of [-1,1]){
  for(let j=0;j<7;j++){
   const z=.286-j*.117,y=.21-j*.11,tip=(flat?.85:.726)+.082*Math.sin(j*3)
   lock(head,j%3===1?0xf4deda:hair,.116+j*.011,[0,.536,z*.65],[s*.308,.54-j*.045,z],[s*.508,y+.092,z-.05],[s*tip,y+(j<3?.175:.013),z-.12])
  }
  for(let j=0;j<3;j++){
   lock(head,j===0?hair:0xf6ded9,.123,[-.079,.58,.287-j*.078],[.15*s,.468,.427-j*.076],[s*(.35+.061*j),.222,.337-j*.058],[s*(.5+.102*j),.018+j*.115,.245-j*.085],[s*(.625+.065*j),.126+j*.108,.2-j*.075])
  }
 }
 lock(head,hair,.092,[-.189,.612,.17],[-.094,.493,.457],[-.061,.223,.495],[.063,.036,.485])
 lock(head,hair,.055,[-.241,.59,.265],[.003,.815,.066],[.277,.83,-.044],[.449,.68,-.034])
 lock(head,hair,.044,[.093,.612,.248],[-.221,.736,.181],[-.494,.638,.155],[-.63,.682,.102])
 const braid=group(torso,'Braid',0,2.85,arcade?-.81:-.635)
 const size=arcade?1.37:flat?1.2:1
 for(let i=0;i<8;i++){
  const x=.062*i+.055*Math.sin(i),z=-.13-.052*i
  const m=ball(braid,i%2?hair:0xe8ccc8,x,-i*.289,z,.179*size,.279,.195*size)
  m.rotation.z=i%2?.61:-.61
  const twist=ball(braid,i%2?0xf6ddd7:hair,x+(i%2?1:-1)*.077,-i*.289,z-.116,.101*size,.21,.118*size)
  twist.rotation.z=i%2?-.53:.53
  if(i%3===1)hoop(braid,gold,x+.019,-i*.289-.145,z-.018,.182*size,.046).rotation.x=1.75
 }
 lock(braid,hair,.123,[.455,-2.092,-.514],[.539,-2.384,-.579],[.664,-2.502,-.522],[.56,-2.764,-.537])
 if(arcade)hips.scale.set(1.07,.91,1.04)
 // Batch rigid parts by joint and bake colors into vertices.
 root.updateMatrixWorld(true)
 const joints=[];root.traverse(o=>{if(o.isGroup)joints.push(o)})
 for(const j of joints){
  const parts=j.children.filter(o=>o.isMesh)
  if(!parts.length)continue
  const geometries=parts.map(o=>{
   const g=o.geometry.index?o.geometry.toNonIndexed():o.geometry.clone()
   g.applyMatrix4(o.matrix);g.deleteAttribute('uv')
   if(flat)g.computeVertexNormals()
   const a=new Float32Array(g.attributes.position.count*3)
   for(let i=0;i<a.length;i+=3)o.material.color.toArray(a,i)
   g.setAttribute('color',new T.BufferAttribute(a,3));j.remove(o)
   return g
  })
  const m=new T.Mesh(mergeVertices(mergeGeometries(geometries)),new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:.76}))
  j.add(m)
 }
 root.name=['Sunset','Arcade','Facet'][style]
 root.scale.setScalar(.18)
 return root
}
