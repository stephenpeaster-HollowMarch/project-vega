"""Instrument the disposable bridge copy once, leaving shipped scripts untouched."""
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
if root.parent != Path('build').resolve() or not (root/'stage/bridge.gd').is_file():
    raise ValueError('expected disposable bridge directory')
main = root/'src/main.gd'
s = main.read_text()
assert s.count('func _ready():') == 1
s = s.replace('func _ready():', '''var boot_marks:=[]
func boot_mark(label):
 boot_marks.append([label,Time.get_ticks_usec()])
func _ready():
 boot_mark("ready")
 RenderingServer.frame_post_draw.connect(boot_sample)''')
line = '  battlefield = load("res://stage/bridge.gd").new()'
assert s.count(line) == 1
s = s.replace(line, '''  boot_mark("before_load")
  var bridge_class=load("res://stage/bridge.gd")
  boot_mark("loaded")
  battlefield=bridge_class.new()
  boot_mark("created")''')
for marker, label in [('  add_child(battlefield)','world'),(' add_child(sound)','sound'),
                      (' add_child(arcade)','cabinet'),(' sound.music("menu")\n fit_screen()','initialized')]:
    assert s.count('\n'+marker+'\n') == 1, marker
    s = s.replace('\n'+marker+'\n','\n'+marker+'\n'+('  ' if marker.startswith('  ') else ' ')+f'boot_mark("{label}")\n')
main.write_text(s+'''
var boot_frames:=[]
func boot_sample():
 if not in_3d() or not arcade.visible or playing:
  print("CPU FAIL missing cabinet")
  return
 if boot_frames.is_empty(): boot_mark("first_draw")
 boot_frames.append([Time.get_ticks_usec(),JavaScriptBridge.eval("performance.now()"),battlefield.warm_frames])
 if boot_frames.size()==12:
  print("CPU ",JSON.stringify([boot_marks,boot_frames,battlefield.film.sheets.size(),battlefield.nyx_film.sheets.size()]))
  print("CPU DONE")
  RenderingServer.frame_post_draw.disconnect(boot_sample)
''')
bridge = root/'stage/bridge.gd'
s = bridge.read_text()
for line, label in [(' coast()', 'coast'), (' supply_tracks()', 'tracks'), (' init_fragments()', 'fragments'),
                    (' boss=place(dreadnought(),Vector3.ZERO)', 'boss'),
                    (' feet=preload("res://stage/heroine.gd").new(hero)', 'vega'),
                    (' nyx_feet=preload("res://stage/heroine.gd").new(alternate,1)', 'nyx')]:
    assert s.count('\n'+line+'\n') == 1, line
    s = s.replace('\n'+line+'\n', '\n'+line+f'\n get_parent().boot_mark("{label}")\n')
bridge.write_text(s)
film = root/'stage/film.gd'
s = film.read_text()
line = ' if sheets.is_empty(): sheets=[load("res://stage/%s_play.png"%who),load("res://stage/%s_scene.png"%who)]'
if line in s:
    s = s.replace(line, ''' if sheets.is_empty():
  var main=quad.get_tree().current_scene
  main.boot_mark("before_play")
  sheets.append(load("res://stage/%s_play.png"%who))
  main.boot_mark("play")
  sheets.append(load("res://stage/%s_scene.png"%who))
  main.boot_mark("scene")''')
film.write_text(s)
