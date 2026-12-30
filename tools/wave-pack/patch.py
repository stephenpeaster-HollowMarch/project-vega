"""Apply only to a disposable, already instrumented bridge stage before export."""
import sys
from pathlib import Path

root = Path(sys.argv[1])
assert root.name.startswith('bridge.') and (root/'stage/sword_sweep.ogv').exists()
bridge = root/'stage/bridge.gd'
main = root/'src/main.gd'
s = bridge.read_text()


def change(old, new):
    global s
    assert s.count(old) == 1, old
    s = s.replace(old,new)


for line in [
    ' queen=preload("res://stage/queen.gd").new(self)',
    ' hive=preload("res://stage/hive.gd").new(self,siege,queen)',
    ' thresher=preload("res://stage/thresher.gd").new(self,BOSS_HEIGHT)',
    ' yard=preload("res://stage/yard.gd").new(self,siege,thresher)',
    ' queen.body.visible=showing',
    ' queen.body.position=world(270,600)',
    ' queen.body.scale=Vector3.ONE*.002',
    ' if showing: thresher.roll(world(270,600),0,0,0,0)',
    ' else: thresher.hide()',
    ' thresher.drum_node.scale=Vector3.ONE*(.002 if showing else 1.0)',
]:
    change(line+'\n','')
change('for thing in [thresher.root,walkers', 'for thing in [walkers')
change('if thresher.root.visible:', 'if thresher and thresher.root.visible:')
change('if queen.body.visible else', 'if queen and queen.body.visible else')
change(' queen.body.visible=b.boss', ' if queen: queen.body.visible=b.boss')
change(' if queen.body.visible:', ' if queen and queen.body.visible:')
change(' if warm_frames<0: thresher.hide()', ' if thresher: thresher.hide()')
s += '''
func prepare_wave(stage:int):
 if stage>=1 and not queen:
  queen=load("res://stage/queen.gd").new(self)
  queen.body.hide()
  hive=load("res://stage/hive.gd").new(self,siege,queen)
 if stage>=2 and not thresher:
  thresher=load("res://stage/thresher.gd").new(self,BOSS_HEIGHT)
  thresher.hide()
  yard=load("res://stage/yard.gd").new(self,siege,thresher)
'''
bridge_code = s
s = main.read_text()
change('  if arcade.age>=.3: stamp_once("coin-ready")','''  if arcade.age>=.3 and not measured.has("coin-ready"):
   stamp_once("coin-ready")
   JavaScriptBridge.eval("window.wavePacks.prefetch()")''')
change('func play_again():','''func play_again():
 JavaScriptBridge.eval("window.wavePacks.start()")''')
change('func _physics_process(dt):','''func _physics_process(dt):
 if pending_wave>0:
  if not finish_boundary(): return
 if loaded_wave==1 and between_waves and b.time-b.cleared_at>=b.rest():
  between_waves=false
  JavaScriptBridge.eval("window.wavePacks.fight()")''')
change('   battlefield.get_ready(selected)', '''   if b.stage>loaded_wave:
    pending_wave=b.stage
    JavaScriptBridge.eval("window.wavePacks.boundary(%d)"%b.stage)
    finish_boundary()
   else: battlefield.get_ready(selected)''')
s += '''
var between_waves:=false
var loaded_wave:=0
var pending_wave:=0
func finish_boundary()->bool:
 var stage:=pending_wave
 if not JavaScriptBridge.eval("window.wavePacks.stage(%d)"%stage): return false
 var begin:=Time.get_ticks_usec()
 var ok:=ProjectSettings.load_resource_pack("/tmp/wave%d.pck"%stage,false)
 var mounted:=Time.get_ticks_usec()
 if not ok:
  push_error("Wave pack mount failed")
  return false
 battlefield.prepare_wave(stage)
 var built:=Time.get_ticks_usec()
 battlefield.get_ready(selected)
 print("BBWAVE ",stage," ",mounted-begin," ",built-mounted," ",Time.get_ticks_usec()-built)
 between_waves=true
 loaded_wave=stage
 pending_wave=0
 JavaScriptBridge.eval("window.wavePacks.done(%d)"%stage)
 return true
'''
bridge.write_text(bridge_code)
main.write_text(s)
