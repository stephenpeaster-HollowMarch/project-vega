extends Node3D
const Jet=preload("res://stage/jet.gd")
var cores:={"FIRE":0,"arm":0,"armed_at":1.0,"HOLD":10.0,"hit_at":0.0,"hits":[]}
var time:=3.0
var drops:=true
var result:=""
var boss:=0
var head:=0
var threats:=[610.0]
var cam:=Camera3D.new()

func beam_x(): return 270.0

func _ready():
 add_child(cam)
 cam.keep_aspect=Camera3D.KEEP_WIDTH
 cam.fov=rad_to_deg(2*atan(tan(deg_to_rad(FOV)*.5)*540.0/960.0))
 cam.near=2.0
 cam.position=Vector3(0,sin(ANGLE),cos(ANGLE))*FOCAL/(ZOOM*SCALE)
 cam.rotation.x=-ANGLE
 var jet=Jet.new(self)
 var base:ShaderMaterial=jet.batch.mesh.material
 var edge:ShaderMaterial=base.duplicate()
 edge.shader=preload("res://stage/edge.gdshader")
 edge.set_shader_parameter("sheet",base.get_shader_parameter("sheet"))
 for i in 12: cores.hits.append(Vector2(210+i%4*40,400+i/4*50))
 var muzzle:=world(270,730)+Vector3(0,3,-2.2)
 for step in range(-3,30):
  time=4+step*.047
  cores.hit_at=time-fposmod(time,.15)
  jet.sort_us=0
  var start:=Time.get_ticks_usec()
  for i in 8: jet.sync(self,self,muzzle)
  var sync_us:=Time.get_ticks_usec()-start
  # Estimate projected overlap using a 54 by 96 grid of layout points.
  var cover:=PackedInt32Array()
  cover.resize(54*96)
  var scale:=Vector2(54,96)/get_viewport().get_visible_rect().size
  for p in jet.puffs:
   var width:=cam.unproject_position(p[1]+Vector3.RIGHT).x-cam.unproject_position(p[1]).x
   var center:=cam.unproject_position(p[1])*scale
   var half:=Vector2(p[2],p[3])*width*scale*.5
   var radius:=half.length()
   var rot:=Transform2D(p[4],Vector2.ZERO)
   for y in range(maxi(0,floori(center.y-radius)),mini(96,ceili(center.y+radius))):
    for x in range(maxi(0,floori(center.x-radius)),mini(54,ceili(center.x+radius))):
     var local:Vector2=(rot*(Vector2(x+.5,y+.5)-center)).abs()
     if local.x<half.x and local.y<half.y: cover[y*54+x]+=1
  var samples:=0
  var peak:=0
  for value in cover:
   samples+=value
   peak=maxi(value,peak)
  for i in 3:
   var mode:=(step+3+i)%3
   jet.node.visible=mode!=0
   jet.batch.mesh.material=edge if mode==2 else base
   start=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   var image:=get_viewport().get_texture().get_image()
   var elapsed:=Time.get_ticks_usec()-start
   if step>=0:
    print("CPU jet ",JSON.stringify([step,mode,jet.puffs.size(),sync_us,jet.sort_us,samples/5184.0,peak,elapsed,hash(image.get_data())]))
 print("CPU DONE")
