extends SceneTree
const Battle=preload("res://src/battle.gd")
const Powers=preload("res://src/powers.gd")
const Sound=preload("res://src/sound.gd")
# The announcer names the power-up she walks through, the right one, once, and nothing when she cannot pay (Stephen, January 1, 204).
# "-- plant" gives him the wrong power-up and wants this test to find it.
const WORD:={"BARRICADE":"barricade","SPREAD SHOT":"spread","ORBITAL STRIKE":"orbital","ALLY ARMOR":"armor","BOSS BREAKER":"breaker","REINFORCE":"reinforce","OVERCHARGE":"overcharge","FEWER TRAPS":"traps"}
var bad:=[]
func _init(): call_deferred("run")
func run():
 var wrong:=1 if "plant" in OS.get_cmdline_user_args() else 0
 var s=Sound.new()
 root.add_child(s)
 await process_frame
 for n in Powers.LIST.size():
  var name:String="p_"+WORD[Powers.LIST[n].name]
  var b:=Battle.new(0,true)
  b.set_level(1)
  b.time=30
  s.reset(b)
  s.last_play.clear()
  s.listen(b)
  b.picked=(n+wrong)%Powers.LIST.size()
  b.picked_at=b.time
  s.listen(b)
  for i in 30: s._process(1.0/60)
  var said:Array=s.last_play.keys().filter(func(k): return k.begins_with("p_"))
  if said!=[name]: bad.append("%s: he says %s"%[Powers.LIST[n].name,said])
  s.last_play.clear()
  for i in 60: s.listen(b); s._process(1.0/60)
  if s.last_play.keys().any(func(k): return k.begins_with("p_")): bad.append("%s: he says it twice"%Powers.LIST[n].name)
  var file:AudioStream=load("res://assets/audio/"+name+".ogg") if ResourceLoader.exists("res://assets/audio/"+name+".ogg") else null
  if file==null or file.get_length()<.8 or file.get_length()>2.6: bad.append(name+": no recording, or much too long")
 if wrong: print("PLANTED FAULT FOUND" if bad.size()>=Powers.LIST.size() else "FAILED: the planted fault was not found"); quit(0 if bad.size()>=Powers.LIST.size() else 1); return
 for line in bad: print("FAILED: ",line)
 print("names: passed, %d power-ups"%Powers.LIST.size() if bad.is_empty() else "names: failed")
 quit(0 if bad.is_empty() else 1)
