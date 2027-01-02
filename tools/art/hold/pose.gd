extends SceneTree
# ACT IT OUT FIRST (Stephen, January 1). Vega runs with the cannon on her right shoulder, held as a soldier holds a shoulder weapon: the body of the gun lies on the
# shoulder close to the neck, a part of it behind her; the right hand has the pistol grip just before the shoulder, elbow down; the left hand carries the barrel from below.
# Legs and body: her own running motion. Every number is in O, JSON from outside may change it.
const S="/tmp/claude-0/s/083671405296/scratchpad/shots/"
var sk:Skeleton3D; var gun:Node3D; var who:Node3D; var anim:AnimationPlayer
var O:={"lean":-.12,"twist":.75,"rise":.06,"toe":.0,"rx":-.030,"ry":.030,"rz":.098,"at":.43,"size":.48,"left":-.13,"ly":-.055,"gx":.035,"gy":-.075,"gz":.285,"head":.8,"tilt":.10,"out":.75,"roll":-3.14}
func _init(): call_deferred("run")
func glb(f):
 var d:=GLTFDocument.new(); var s:=GLTFState.new(); d.append_from_file("res://"+f,s); return d.generate_scene(s)
func strip(c): # the sheet's cannon has no curved magazine
 for n in c.find_children("*","MeshInstance3D"):
  var m:=ArrayMesh.new()
  for k in n.mesh.get_surface_count():
   var a:Array=n.mesh.surface_get_arrays(k); var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]; var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]; var keep:=PackedInt32Array()
   for t in range(0,ix.size(),3):
    var mid:=(v[ix[t]]+v[ix[t+1]]+v[ix[t+2]])/3.0
    if mid.y<-.012 and mid.z>-.14 and mid.z<.105 or mid.y<-.125: continue
    for q in 3: keep.append(ix[t+q])
   a[Mesh.ARRAY_INDEX]=keep; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(k,n.mesh.surface_get_material(k))
  n.mesh=m
func g(b): return sk.get_bone_global_pose(sk.find_bone("mixamorig_"+b))
func put(b:String,x:Transform3D):
 var i:=sk.find_bone("mixamorig_"+b); var p:=sk.get_bone_parent(i); var l:=sk.get_bone_global_pose(p).affine_inverse()*x; sk.set_bone_pose_rotation(i,l.basis.get_rotation_quaternion())
func turn(b:String,axis:Vector3,a:float): var t:Transform3D=g(b); put(b,Transform3D(Basis(axis.normalized(),a)*t.basis,t.origin))
func aim(b:String,tip:Vector3,to:Vector3):
 var t:Transform3D=g(b); var u:=(tip-t.origin).normalized(); var w:=(to-t.origin).normalized(); put(b,Transform3D(Basis(Quaternion(u,w))*t.basis,t.origin))
func arm(side:String,hand:Vector3,pole:Vector3):
 var a:Vector3=g(side+"Arm").origin; var e:Vector3=g(side+"ForeArm").origin; var h:Vector3=g(side+"Hand").origin; var l1:=a.distance_to(e); var l2:=e.distance_to(h); var d:=minf(a.distance_to(hand),(l1+l2)*.995); var n:=(hand-a).normalized()
 var x:=(l1*l1-l2*l2+d*d)/(2*d); var y:=sqrt(maxf(0,l1*l1-x*x)); var s:=(pole-n*pole.dot(n)).normalized(); var elbow:=a+n*x+s*y
 aim(side+"Arm",e,elbow); aim(side+"ForeArm",g(side+"Hand").origin,a+n*d)
 return a.distance_to(hand)-(l1+l2)
func pose(t:float):
 var o:=O
 anim.play("run"); anim.seek(t,true); anim.pause() # held still, or the motion takes the arms back in the next picture
 var fwd:=Vector3.RIGHT; var up:=Vector3.UP
 for b in ["Spine","Spine1","Spine2"]: turn(b,Vector3.BACK,-o.lean/3.0); turn(b,up,-o.twist/3.0)
 turn("Neck",up,o.twist*o.head); turn("Neck",Vector3.BACK,o.lean*.7); turn("Neck",Vector3.RIGHT,-o.tilt)
 var sh:Vector3=g("RightArm").origin; var dir:=(Basis(Vector3.BACK,o.rise)*fwd).normalized(); dir=(Basis(up,o.toe)*dir).normalized()
 var b:=Basis(); b.z=-dir; b.y=(up-dir*up.dot(dir)).normalized(); b.x=b.y.cross(b.z).normalized()
 var top:Vector3=g("Neck").origin+Vector3(o.rx,o.ry,o.rz) # close to the neck, the body is turned: left shoulder forward, right one back
 gun.transform=Transform3D(b.scaled(Vector3.ONE*o.size),Vector3.ZERO); gun.position=top-gun.basis*Vector3(0,-.02,o.at)
 var far:=[arm("Right",gun.transform*Vector3(o.gx,o.gy,o.gz),Vector3(-.5,-1,o.out)),arm("Left",gun.transform*Vector3(-.02,o.ly,o.left),Vector3(.1,-1,-.35))]
 var hr:Vector3=g("RightHand").origin; aim("RightHand",hr+(hr-g("RightForeArm").origin),gun.transform*Vector3(.01,-.025,o.gz-.12))
 var hl:Vector3=g("LeftHand").origin; aim("LeftHand",hl+(hl-g("LeftForeArm").origin),gun.transform*Vector3(.03,o.ly+.03,o.left-.10))
 # the left palm looks up: the forearm turns with it, the wrist only does the rest
 var along:Vector3=(hl-g("LeftForeArm").origin).normalized(); var lf:Transform3D=g("LeftForeArm"); put("LeftForeArm",Transform3D(Basis(along,o.roll*.5)*lf.basis,lf.origin))
 var ax:Vector3=(gun.transform*Vector3(.03,o.ly+.03,o.left-.10)-hl).normalized(); var lh:Transform3D=g("LeftHand"); put("LeftHand",Transform3D(Basis(ax,o.roll*.5)*lh.basis,lh.origin))
 return far
func run():
 var W:=1500; var H:=900; root.size=Vector2i(W,H); root.msaa_3d=Viewport.MSAA_4X
 var w:=Node3D.new(); root.add_child(w)
 var e:=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.0,.7,.16); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color.WHITE; e.environment.ambient_light_energy=.8; w.add_child(e)
 var l:=DirectionalLight3D.new(); l.rotation=Vector3(-.8,.5,0); l.light_energy=.6; w.add_child(l)
 var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; w.add_child(cam)
 who=glb("vega.glb"); w.add_child(who); sk=who.find_children("*","Skeleton3D")[0]; anim=who.find_children("*","AnimationPlayer")[0]
 gun=glb("cannon.glb"); strip(gun); sk.add_child(gun)
 var more=JSON.parse_string(OS.get_environment("O")); if more is Dictionary: O.merge(more,true)
 var job:=OS.get_environment("JOB"); var sheet:Image=null; var n:=0
 # yaw 0: seen from her right side (she runs to the right of the picture). PI/2: from behind. -PI/2: from the front. PI: from her left side
 var views:=[[.65,.16]] if job=="run" else [[0.0,.0],[.5,.14],[PI*.5,.14],[PI,.0],[-PI*.5,.0]]
 if job=="show": views=[[.65,.16],[PI*.5,.14],[0.0,.0],[-PI*.5,.0]]
 var times:=[]; var long:float=anim.get_animation("run").length
 if job=="run": for k in 10: times.append(long*k/10.0)
 else: times=[long*float(OS.get_environment("AT") if OS.get_environment("AT") else ".1")]
 for t in times:
  for v in views:
   var far=pose(t); var mid:Vector3=sk.global_transform*g("Hips").origin
   cam.size=1.3; cam.transform=Transform3D(Basis(Vector3.UP,-v[0])*Basis(Vector3.RIGHT,-v[1]),Vector3.ZERO); cam.position=mid+Vector3(0,.0,0)+cam.basis.z*5
   for i in 3: await process_frame
   if job=="show":
    cam.size=.86 if OS.get_environment("NEAR") else 1.25; cam.position+=cam.basis.y*(.16 if OS.get_environment("NEAR") else -.03)+cam.basis.x*(.13 if v[0]<1.0 and v[0]>-1.0 else 0.0)
    for i in 2: await process_frame
    var big:=root.get_texture().get_image(); big=big.get_region(Rect2i(W/2-450,0,900,900)); big.convert(Image.FORMAT_RGB8)
    if sheet==null: sheet=Image.create(1800,1800,false,Image.FORMAT_RGB8)
    sheet.blit_rect(big,Rect2i(0,0,900,900),Vector2i(n%2*900,n/2*900)); n+=1; continue
   var im:=root.get_texture().get_image(); im=im.get_region(Rect2i(W/2-400,0,800,H)); im.resize(480,540,Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8)
   if sheet==null: sheet=Image.create(480*5,540*(2 if times.size()>1 else 1),false,Image.FORMAT_RGB8)
   sheet.blit_rect(im,Rect2i(0,0,480,540),Vector2i(n%5*480,n/5*540)); n+=1
   if n<2: print("reach short by ",far," (below 0: the hand gets there)")
 sheet.save_png(S+"hold_%s.png"%job); print("done"); quit()
