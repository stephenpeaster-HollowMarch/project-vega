"""Run after stage.py. Compare ordered panel commands without drawing or snapshot files."""
from pathlib import Path
import re
import subprocess
import sys

stage = Path(sys.argv[1]).resolve()
src = (stage/'src/main.gd').read_text()
assert 'func old_draw_holograms(' in src
functions = []
for prefix in ['old_', '']:
    start = src.index('func '+prefix+'draw_holograms(')
    fragment = src[start:src.index('func '+prefix+'draw_pickups(',start)]
    fragment = fragment.replace('func '+prefix+'draw_holograms(', 'func trace_'+prefix+'labels(')
    fragment = fragment.replace(": pickup_burst(",":\n    pickup_burst(")
    fragment, count = re.subn(r'(?m)^( +)(draw_rect|draw_string_outline|draw_string|pickup_burst)\((.*)\)$',
                              r'\1events.append(["\2",\3])',fragment)
    assert count==5
    functions.append(fragment)
test = stage/'label_trace.gd'
driver = stage/'label_check.gd'
assert not test.exists() and not driver.exists()
try:
    test.write_text('extends "res://src/main.gd"\nvar events:=[]\n'+''.join(functions))
    driver.write_text('''extends SceneTree
func _init(): call_deferred("run")
func run():
 var game=preload("res://label_trace.gd").new()
 root.add_child(game)
 game.menu.deploy.emit()
 game.set_physics_process(false)
 game.set_process(false)
 var b=game.b
 var draws:=0
 var bursts:=0
 for i in 320:
  b.time=i*.145
  b.belt.set_maxed(i%80>=55)
  b.belt.advance(b.time,64)
  for lane in [0,2]:
   var item=b.belt.tracks[lane][i%10]
   item.y=[219.99,220,240,600,671.99,672,740,1000][i%8]
   if i%3==0:
    item.hp=0
    item.broken_at=b.time-.1
   game.events.clear()
   game.trace_old_labels(lane)
   var expected=game.events.duplicate()
   game.events.clear()
   game.trace_labels(lane)
   if expected!=game.events:
    print("Mismatch ",i," ",lane)
    quit(1)
    return
   for event in expected:
    draws+=1
    if event[0]=="pickup_burst": bursts+=1
 print("Matched 640 panel traces, ",draws," commands, ",bursts," bursts")
 game.free()
 await create_timer(.6).timeout
 quit(0 if draws>0 and bursts>0 else 1)
''')
    subprocess.run(['godot','--headless','--path',str(stage),'-s',driver.name],check=True,timeout=30)
finally:
    test.unlink(missing_ok=True)
    driver.unlink(missing_ok=True)
