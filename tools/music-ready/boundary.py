"""Partition the disposable combined probe's synchronous wave gate."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
assert root.name.startswith('bridge.') and (root/'stage/sword_sweep.ogv').is_file()
path = root/'src/main.gd'
code = path.read_text()
assert code.count('func finish_boundary()->bool:') == 1
assert 'func trace_frame():' in code and 'trace_last=now' in code
start = code.index('func finish_boundary()->bool:')
end = code.index(' between_waves=true', start)
# trace_last changes only after a completed draw. The engine can run
# multiple physics steps per draw, including while the knockout holds.
path.write_text(code[:start]+'''var gate_step:=0
var gate_draw:=-1
func finish_boundary()->bool:
 var stage:=pending_wave
 if gate_draw==trace_last: return knock.hold>0
 var begin:=Time.get_ticks_usec()
 match gate_step:
  0:
   if not JavaScriptBridge.eval("window.wavePacks.stage(%d)"%stage): return false
   if not ProjectSettings.load_resource_pack("/tmp/wave%d.pck"%stage,false):
    push_error("Wave pack mount failed")
    return false
  1:
   battlefield.prepare_wave(stage)
  2:
   battlefield.get_ready(selected)
 gate_draw=trace_last
 print("BBSTEP ",stage," ",gate_step," ",gate_draw," ",knock.hold," ",Time.get_ticks_usec()-begin)
 gate_step+=1
 if gate_step<3: return knock.hold>0
 gate_step=0
'''+code[end:])

# Keep the wave-two sheet alive until get_ready consumes it on the third
# draw. The bridge normally drops its reference on the first draw.
if '--retain' in sys.argv:
    code = path.read_text()
    for old,new in [
        ('var gate_step:=0', 'var gate_sheet:Texture2D\nvar gate_step:=0'),
        ('  1:\n   battlefield.prepare_wave(stage)',
         '   gate_sheet=battlefield.next_celebration\n  1:\n   battlefield.prepare_wave(stage)'),
        ('  2:\n   battlefield.get_ready(selected)',
         '  2:\n   battlefield.get_ready(selected)\n   gate_sheet=null')
    ]:
        assert code.count(old)==1
        code = code.replace(old,new)
    path.write_text(code)
