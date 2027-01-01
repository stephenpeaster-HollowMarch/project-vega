extends SceneTree
# One sweep of boss 1 in the running game. args: old | gray | skin
const Game=preload("res://src/main.gd")
const Moves=preload("res://tests/moves.gd")
func _init(): call_deferred("run")
# the picture of the movement in which the blade reaches the first soldiers, and how far he is moved sideways for it
const BLOWS:={"sweep":50.0,"chop":56.0}
var kind:=OS.get_environment("MOVE") if OS.has_environment("MOVE") else "sweep"
var him
var g
var keys:Array=Moves.chop() if kind=="chop" else Moves.sweep()
var reaches:float=BLOWS.get(kind,0.0)
var blow:=-1.0
var start=null
func hide_film():
 # Right before the picture is drawn: the drawn film is put away, the moving body stands in its place.
 if him==null or g.battlefield==null: return
 g.battlefield.sword.quad.visible=false
 g.battlefield.sword.edge.visible=false
func put():
 # At the start of a frame, so skin, blade and light are all of the same moment.
 if him==null or g.battlefield==null: return
 var f=g.battlefield
 var aside:float=f.sword.aside*.75+.10 if kind=="sweep" else -.26
 if kind=="charge":
  # He runs in at a slant. (Before, he glided into the lane first, with both feet on the ground.)
  aside=f.sword.aside-f.sword.lane*.80*clampf(f.sword.forward/.94,0,1)
 him.parent.position=f.boss.position-Vector3(aside,0,{"sweep":0.0,"chop":1.15,"charge":.8}[kind])
 him.parent.scale=f.boss.scale
 # He comes forward with two long steps and goes back with two. A foot stays on its spot until it is its turn.
 var fwd:float=clampf(f.sword.forward/f.sword.LUNGE,0,1)
 if start==null: start=f.boss.position
 var ahead:bool=g.b.time<blow+.25 # the rush itself is in the poses, only the way back needs steps
 if fwd>.03 and not (kind=="charge" and ahead):
  var whole:Vector3=(f.boss.position-start)/fwd/f.boss.scale.y
  for side in ["Left","Right"]:
   var done:=smoothstep(0.0,.55,fwd) if side=="Left" else smoothstep(.42,1.0,fwd)
   him.stride[side]=Vector3(0,sin(PI*done)*.22,whole.z*(done-fwd))
 else:
  for side in him.stride: him.stride[side]=Vector3.ZERO
 var frame:=0.0
 if blow>=0: frame=reaches+(g.b.time-blow)*60
 # A longer warning is a longer stillness, not a slower movement.
 if frame<0: frame=0
 him.show_at(keys,clampf(frame,0,Moves.length(keys)))
 him.keep_behind(f.hero.global_position+Vector3.UP*.9)
func run():
 seed(5)
 var mode:String=OS.get_cmdline_user_args()[0]
 var out:String=OS.get_environment("OUT")+({"sweep":"m3_","chop":"m4_","charge":"m5_"}[kind])+mode; DirAccess.make_dir_recursive_absolute(out)
 g=Game.new(); g.save_records=false; root.add_child(g); await process_frame
 g.touch_seen=true; g.menu.hide(); g.select(0); g.lesson.done=true; g.choose_level(1)
 for i in 6: await process_frame
 RenderingServer.render_loop_enabled=false # needs --fixed-fps, no GPU particles
 g.dev_choice("sword",0)
 var b=g.b
 var shot:=0
 var from:=-1
 var x:=270.0
 var seen:=-1
 for i in 9000:
  b=g.b
  b.health=5
  if i==0: b.recruits=170
  if b.boss>0: b.boss=maxf(b.boss,b.boss_max*.7)
  b.boss_locked=true
  var c=b.special
  if b.dueling():
   for k in b.duel.hits.size(): if b.duel.is_open(k): b.mark(b.PLACES+k)
  if c and b.special_on and c.phase==0 and c.kind==kind and c.serial!=seen and b.ward==b.Ward.BROKEN and from<0:
   seen=c.serial; from=i
   blow=b.time+c.ticks_left/60.0
   if kind=="charge":
    keys=Moves.charge(c.ticks_left)
    reaches=Moves.strikes_at(keys,4)
   print("sweep at ",kind," ",snappedf(b.time,.01)," blow in ",c.ticks_left," pictures")
   if mode!="old":
    var spot:=Node3D.new(); g.battlefield.add_child(spot)
    var skin:Material=null
    if mode=="gray":
     skin=StandardMaterial3D.new(); skin.albedo_color=Color(.42,.42,.48); skin.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON; skin.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
    elif mode=="sharp": skin=Moves.painted(OS.get_environment("SKIN"))
    else: skin=g.battlefield.titan.hull
    him=Moves.new(spot,g.battlefield.BOSS_HEIGHT,skin)
    him.broad=kind=="chop"
    RenderingServer.frame_pre_draw.connect(hide_film)
    process_frame.connect(put)
  if c and b.special_on and not c.zones.is_empty():
   var here:=Vector2(b.stand(),b.stand_y)
   if c.phase==0 or c.kind=="laser":
    var way:Vector2=c.refuge(here); x=move_toward(x,way.x,30); if i%2==0: g.steer(Vector2(way.x,way.y),true)
    g.formation.goal_row=way.y
  elif i%3==0: g.steer(Vector2(262,731),true); g.formation.goal_row=731
  RenderingServer.render_loop_enabled=from>=0
  await process_frame
  if from>=0: root.get_texture().get_image().save_jpg("%s/%03d.jpg"%[out,shot],.9); shot+=1
  if shot>=(165 if kind=="sweep" else 185): break
 print("done ",mode," shots ",shot); quit()
