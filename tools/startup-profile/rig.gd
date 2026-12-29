extends SceneTree

const Heroine=preload("res://stage/heroine.gd")

func _initialize(): run.call_deferred()

func run():
 for who in 2:
  var samples:=[[],[]]
  for trial in 11:
   var reference:=[]
   for mode in [trial%2,1-trial%2]:
    var parent:=Node3D.new()
    root.add_child(parent)
    var start:=Time.get_ticks_usec()
    var rig=Heroine.new(parent,who,mode==1)
    var elapsed:=Time.get_ticks_usec()-start
    if trial>0: samples[mode].append(elapsed)
    var pose:=[rig.sole,rig.hip_height,rig.up,rig.tip()]
    for bone in rig.skeleton.get_bone_count():
     pose.append(rig.skeleton.get_bone_global_pose(bone))
    if reference.is_empty(): reference=pose
    elif reference!=pose:
     print("FAIL pose ",who)
     quit(1)
     return
    parent.free()
  for times in samples: times.sort()
  print("Commander ",who," median us ",(samples[0][4]+samples[0][5])*.5," -> ",(samples[1][4]+samples[1][5])*.5)
 quit()
