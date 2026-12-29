"""Instrument only the disposable Web player. Pass a baseline revision to compare."""
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
stage = Path(subprocess.check_output(['bash','tools/bridge3d/prepare.sh'],cwd=root,text=True).strip())
print(stage, flush=True)
main = stage/'src/main.gd'
if len(sys.argv)>1:
    for src, dest in [('src/main.gd', main), ('tools/bridge3d/bridge.gd',stage/'stage/bridge.gd'), ('tools/bridge3d/heroine.gd',stage/'stage/heroine.gd')]:
        dest.write_bytes(subprocess.check_output(['git','show',sys.argv[1]+':'+src],cwd=root))
s = main.read_text()
s = s.replace('func _ready():','func _ready():\n print("CPU ready ",Time.get_ticks_msec())\n RenderingServer.frame_post_draw.connect(sample_startup)')
main.write_text(s+'''
var frame_count:=0
var start_play:=0
func sample_startup():
 frame_count+=1
 if frame_count==1:
  print("CPU menu ",Time.get_ticks_msec())
 if frame_count==2:
  print("CPU bridge ",Time.get_ticks_msec())
 if frame_count==8:
  if not battlefield or battlefield.warm_frames>=0 or not menu.visible:
   print("CPU FAIL warmup")
   return
  get_tree().process_frame.connect(begin_play,CONNECT_ONE_SHOT)
 if frame_count==9:
  if not playing or not in_3d() or not b.fierce or menu.visible:
   print("CPU FAIL deploy")
   return
  print("CPU DONE deploy ms ",Time.get_ticks_msec()-start_play)

func begin_play():
 start_play=Time.get_ticks_msec()
 menu.deploy.emit()
''')
for command in [['--import'],['--export-release','Web']]:
    with (stage/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(stage),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
