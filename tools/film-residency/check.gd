extends Node3D
const Stock=preload("res://stage/film.gd")
const Lazy=preload("res://stage/lazy.gd")
const Candidate=preload("res://stage/candidate.gd")
var hero:=Node3D.new()
var alternate:=Node3D.new()
var film
var nyx_film
var mode:String
var retry_sheet:Texture2D
var b:={"hero":0}

func _ready():
 mode=JavaScriptBridge.get_interface("window").filmMode
 var script=Stock if mode in ["stock","retry_cache","eager","lazy"] else Candidate
 if mode=="lazy": script=Lazy
 add_child(hero)
 add_child(alternate)
 film=script.new(hero)
 nyx_film=script.new(alternate,"nyx")
 var camera:=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=12
 camera.rotation.x=deg_to_rad(-14)
 camera.position=camera.basis.z*14+Vector3.UP*2.6
 add_child(camera)
 for i in 4: await RenderingServer.frame_post_draw
 if mode in ["eager","lazy"]:
  for item in [[0,"bare"],[0,"armed"],[0,"hop"],[0,"hurt"],[1,"armed"],[1,"hurt"],
               [0,"armed"],[1,"hop"],[0,"fall"],[1,"win"]]:
   await sample(item[0],item[1])
  print("CPU DONE")
  return
 for item in [[0,"idle"],[0,"bare"],[1,"idle"],[0,"bare"],[0,"armed"],
              [0,"preload"],[0,"victory"],[0,"retry"],[0,"bare"],[0,"armed"],
              [1,"bare"],[1,"armed"],[1,"preload"],[1,"victory"],[0,"idle"],
              [1,"return"],[1,"preload"],[1,"victory"],[1,"exit"],[1,"idle"],
              [0,"preload"],[0,"victory"],[0,"run"],[0,"idle"],[1,"idle"]]:
  await sample(item[0],item[1])
 print("CPU DONE")

func sample(who:int,action:String):
 var f=film if who==0 else nyx_film
 var start:=Time.get_ticks_usec()
 b.hero=who
 f.bare=action=="bare"
 f.after=2 if action=="victory" else 0
 f.proud=1.2 if action in ["victory","run"] else 5.0 if action=="exit" else -1.0
 if action=="preload": f.get_ready()
 f.hop=.25 if action=="hop" else -1.
 f.pose(8,.8 if action=="run" else 0,0,0,.2 if action=="win" else -1.,
        .3 if action=="fall" else -1.,.2 if action=="hurt" else -1.)
 if mode=="retry_cache" and f.bare: retry_sheet=f.bare_sheet
 if mode in ["stock","retry_cache","eager","lazy"]:
  hero.visible=who==0
  alternate.visible=not hero.visible
 else:
  switch()
  if mode=="evict":
   var hidden=nyx_film if who==0 else film
   hidden.sheets.clear()
   hidden.paint.set_shader_parameter("sheet",null)
 var submit:=Time.get_ticks_usec()-start
 await RenderingServer.frame_post_draw
 var image:=get_viewport().get_texture().get_image()
 var elapsed:=Time.get_ticks_usec()-start
 for i in 3: await RenderingServer.frame_post_draw
 var held:=[]
 for name in ["vega","nyx"]:
  for page in ["play","scene","bare","hip"]:
   if ResourceLoader.has_cached("res://stage/%s_%s.png"%[name,page]): held.append(name+"_"+page)
 var mem:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
 if image.is_empty() or not f.quad.is_visible_in_tree() or mem<=0:
  print("CPU FAIL frame ",action)
  return
 print("CPU film ",JSON.stringify([mode,who,action,submit,elapsed,mem,held,hash(image.get_data())]))

func switch():
