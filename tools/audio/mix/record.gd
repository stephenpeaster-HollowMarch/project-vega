extends SceneTree
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 var out:={}
 for run_no in 3:
  var g=Game.new(); root.add_child(g); await process_frame
  g.set_physics_process(false); g.set_process(false); g.sound.set_process(false); g.menu.hide(); g.select(run_no%2); g.steer(Vector2(270,700),true); g.lesson.done=true
  if run_no==2: g.dev_choice("wave",1); g.dev_choice("fill",0); g.dev.hide()
  g.b.unbeaten=true
  g.sound.heardlog.clear(); g.sound.clock=0
  var levels:=[]
  for i in 60*75:
   var time:=i/60.0
   g.sound.clock=time
   if i%200==0: g.steer(Vector2([74,270,466,270][(i/200)%4],700),true)
   g._physics_process(1.0/60); g.knock.hold=0
   g.sound.duck=move_toward(g.sound.duck,0,9.0/60)
   if i%6==0: levels.append([snappedf(-15.0-g.sound.duck-g.sound.hush,.1),g.sound.track,g.b.recruits])
  out[str(run_no)]={"plays":g.sound.heardlog,"music":levels}
  g.queue_free(); await process_frame
 FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE).store_string(JSON.stringify(out)); print("MIX ok"); quit()
