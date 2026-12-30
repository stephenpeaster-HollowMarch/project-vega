"""Add one-shot browser timing signals to a disposable bridge export only."""
import os
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve()
if not (root / 'stage/sword_sweep.ogv').exists() or not root.name.startswith('bridge.'):
    sys.exit('Expected disposable bridge stage')

def insert(file, anchors, suffix=''):
    path = root / file
    source = path.read_text()
    if 'BBMARK ' in source:
        sys.exit('Already instrumented')
    for anchor, label in anchors:
        assert source.count(anchor+'\n') == 1, anchor
        indent = anchor[:len(anchor)-len(anchor.lstrip())]
        if anchor.endswith(':'): indent += ' '
        source = source.replace(anchor+'\n', anchor+'\n'+indent+f'print("BBMARK {label}")\n')
    path.write_text(source + suffix)

insert('src/main.gd', [
    ('func _ready():','ready'),
    ('  battlefield = load("res://stage/bridge.gd").new()', 'bridge-loaded'),
    ('  add_child(battlefield)', 'bridge-ready'),
    (' add_child(menu)', 'menu-built'),
    (' add_child(sound)', 'sound-built'),
    (' add_child(arcade)', 'arcade-built'),
    (' if cabinet_menu: arcade.open_menu(0,level)', 'menu-open'),
    ('func play_again():','deploy'),
    ('   steer_keys[e.keycode]=true','steer')
], '''
var measured:={}
func stamp_once(label:String):
 if not measured.has(label):
  measured[label]=true
  print("BBMARK ",label)

func measure_frame():
 stamp_once("first-draw")
 if not playing:
  if arcade.age>=.3: stamp_once("coin-ready")
  if arcade.coin_at>=0: stamp_once("coin-in")
  if arcade.picking: stamp_once("pick-ready")
  if arcade.press_at>=0: stamp_once("pressed")
 else:
  stamp_once("playing")
  if steer_keys.has(KEY_RIGHT) and x>270.0:
   stamp_once("moved")
   RenderingServer.frame_post_draw.disconnect(measure_frame)
''')
p=root/'src/main.gd'
p.write_text(p.read_text().replace(' print("BBMARK ready")',' print("BBMARK ready")\n RenderingServer.frame_post_draw.connect(measure_frame)'))
insert('stage/bridge.gd', [
    ('func _ready():','bridge-enter'),(' fort()', 'fort'),(' init_fragments()', 'supplies'),
    (' boss=place(dreadnought(),Vector3.ZERO)','boss'),
    (' hero=Node3D.new()', 'boss-rigs'),(' init_threats()', 'heroes'),
    (' yard=preload("res://stage/yard.gd").new(self,siege,thresher)', 'yard')
])

if os.getenv('SPLIT_PROBE') == '1':
    code = p.read_text()
    for hook, body in [
        ('func _process(_dt):', ' if OS.has_feature("web"): probe_packs()'),
        ('func _physics_process(dt):', ''' if part>0 and b.time>=deadline:
  blocked=true
  stamp_once("waiting")
  return
 if part<0 and blocked and b.time>deadline: stamp_once("resumed")''')
    ]:
        assert code.count(hook) == 1
        code = code.replace(hook, hook+'\n'+body)
    p.write_text(code+'\n'+Path(__file__).with_name('split.gd').read_text())
