"""Instrument a fresh export only. Keep the actual title and scene settings."""
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[2]
stage = Path(subprocess.check_output(['bash','tools/bridge3d/prepare.sh'], cwd=root, text=True).strip())
print(stage, flush=True)

arcade = stage / 'src/arcade.gd'
code = arcade.read_text() + '\nvar paint_us:=0\n'
for part in ['back', 'body', 'front']:
    line = f'func paint_{part}():'
    assert code.count(line) == 1
    code = code.replace(line, f'''{line}
 var start:=Time.get_ticks_usec()
 measured_{part}()
 paint_us+=Time.get_ticks_usec()-start

func measured_{part}():''')
arcade.write_text(code)

main = stage / 'src/main.gd'
code = main.read_text()
assert code.count('func _ready():') == 1
code = code.replace('func _ready():', '''func _ready():
 bench_ready=Time.get_ticks_usec()
 RenderingServer.frame_post_draw.connect(first_frame,CONNECT_ONE_SHOT)''')
code = code.replace(' if cabinet_menu: arcade.open_menu(0,level)', ''' bench_open=Time.get_ticks_usec()
 if cabinet_menu: arcade.open_menu(0,level)''')
line = '  knock.draw_bodies(self,b.time,battlefield.HIT_SHEET)'
assert code.count(line)==1
code = code.replace(line, '''  var draw_start:=Time.get_ticks_usec()
''' + line + '''
  if knock.bodies.size()==26: bench_costs.append(Time.get_ticks_usec()-draw_start)''')
main.write_text(code+'\n'+Path(__file__).with_name('sample.gd.txt').read_text())
for command in [['--import'],['--check-only','-s','src/main.gd'],['--export-release','Web']]:
    with (stage/(command[0]+'.log')).open('w') as log:
        subprocess.run(['godot','--headless','--path',str(stage),*command],stdout=log,stderr=subprocess.STDOUT,check=True)
