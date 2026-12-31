extends RefCounted

# The Hive Queen hovers, beats her wings and dives at one lane per strike.
const HEIGHT:=3.0
const Battle=preload("res://src/battle.gd")
var body:=MeshInstance3D.new()
var paint:=ShaderMaterial.new()
var focus:=Vector3.ZERO
var strike_at:=Vector3.ZERO
var last_pose:=Transform3D.IDENTITY

func _init(parent:Node3D):
 var source:Node3D=preload("res://stage/queen.glb").instantiate()
 var shape:MeshInstance3D=source.find_children("*","MeshInstance3D",true,false)[0]
 var arrays:=shape.mesh.surface_get_arrays(0)
 var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var marks:=PackedVector2Array()
 var low:=INF
 var high:=-INF
 for v in points:
  low=minf(low,v.y)
  high=maxf(high,v.y)
 var unit:=HEIGHT/(high-low)
 for i in points.size():
  var v:=points[i]
  points[i]=Vector3(-v.z,v.y,v.x)*unit
  normals[i]=Vector3(-normals[i].z,normals[i].y,normals[i].x)
  var out:=absf(v.z)
  var wing:=smoothstep(.13,.42,out) if v.x<-.05 and v.y>.02 else 0.0
  if wing>0 and v.y<.27-.12*smoothstep(.3,.42,out) and out>.13: wing+=1.0
  var arm:=smoothstep(.17,.27,out)*(1.0-smoothstep(.12,.24,v.y)) if v.x>-.05 else 0.0
  var tail:=smoothstep(.02,.44,-v.y) if out<.2 and arm<=0 else 0.0
  marks.append(Vector2(wing,arm if arm>0 else -tail))
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TANGENT]=null
 arrays[Mesh.ARRAY_TEX_UV2]=marks
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 paint.shader=preload("res://stage/queen.gdshader")
 paint.set_shader_parameter("skin",shape.mesh.surface_get_material(0).albedo_texture)
 paint.set_shader_parameter("unit",unit)
 mesh.surface_set_material(0,paint)
 body.mesh=mesh
 body.extra_cull_margin=6
 body.visible=false
 parent.add_child(body)
 source.free()

# A lunge peaks on the strike and eases home before the next mark locks.
func pose(b:Battle,ground:Vector3,scale:float,lane_x:float,reach:float):
 var t:float=b.time
 var since:float=t-b.last_strike
 var wind:=0.0
 if b.strike_left>0: wind=smoothstep(.15,.9,1-b.strike_left/b.strike_time)
 elif b.special_on: wind=smoothstep(.1,.9,b.special_wind())
 elif b.interrupted_strike>0 and b.boost>0: wind=.6*b.boost/Battle.REPULSE_TIME
 var lunge:=0.0
 if since<.62 and b.boss>0: lunge=smoothstep(0,.09,since)*(1-smoothstep(.12,.62,since))
 var slash:=smoothstep(0,.07,since)*(1-smoothstep(.1,.5,since)) if since<.5 else 0.0
 if b.special and b.special.kind=="scythe" and t-b.special_at<.5: slash=maxf(slash,b.special_blow())
 paint.set_shader_parameter("clock",t)
 paint.set_shader_parameter("raise",-1.05*wind*(1-slash)+1.0*slash)
 paint.set_shader_parameter("sting",lunge+.3*wind)
 var hover:=.62+.07*sin(t*2.3)+.10*wind-.16*lunge
 body.scale=Vector3.ONE*scale
 body.position=Vector3(lerpf(ground.x,lane_x,lunge*.62),ground.y,ground.z)+Vector3(sin(t*1.1)*.22*scale*(1-wind),hover*HEIGHT*scale,reach*lunge)
 # From any distance, the lunge carries her all the way onto the squad.
 if lunge>0: body.position=body.position.lerp(strike_at+Vector3(0,hover*HEIGHT*scale*.7,0),lunge*.8)
 body.rotation=Vector3(.10-.12*wind+.34*lunge,0,-signf(lane_x-ground.x)*lunge*.22+sin(t*1.7)*.035)
 last_pose=body.transform
 focus=body.position+Vector3(0,.14*HEIGHT*scale,.2*scale)

# Arms wide, tail forward, the whole body trembling.
func cry(force:float,now:float):
 paint.set_shader_parameter("raise",-1.25*force)
 paint.set_shader_parameter("sting",.6*force)
 body.rotation+=Vector3(-.26*force,0,.03*force*sin(now*170))
 last_pose=body.transform

func fall(time:float):
 body.visible=time>=0 and time<.95
 if not body.visible: return
 # Sample from the final live pose. Repeated redraws at the same time
 # (including feedback capture) must never sink or shrink her further.
 var unit:=last_pose.basis.get_scale().y
 var spin:=Basis.from_euler(Vector3(time*1.4,time*7,time*2.2))
 var shrink:=1.0-.82*smoothstep(.3,.95,time)
 body.transform=Transform3D(spin*last_pose.basis.scaled(Vector3.ONE*shrink),
  last_pose.origin+Vector3.DOWN*(4.8*time*time*unit))

func claw(side:int)->Vector3:
 return body.to_global(Vector3(side*1.05,-.55,.75))
