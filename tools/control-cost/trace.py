"""Add per-frame counters only to the disposable full-run export."""
from pathlib import Path
import sys
p = Path(sys.argv[1])/'src/main.gd'
s = p.read_text()
assert 'BBMARK ready' in s
def replace(anchor, text):
    global s
    assert s.count(anchor)==1, anchor
    s=s.replace(anchor,text)
replace('func _ready():','''const Pilot=preload("res://src/pilot.gd")
var trace_last:=0
var trace_first:=0
var trace_tick:=0
var trace_sync:=0
var trace_count:=0
var trace_render:=0
var trace_start:=0
var trace_done:=false
func trace_frame():
 if not playing or trace_done: return
 var now:=Time.get_ticks_usec()
 if trace_first==0: trace_first=now
 var start:=trace_start if trace_start>trace_last else now
 var render:=trace_render if trace_render>=start else now
 print("BBFRAME ",JSON.stringify([now-trace_first,b.stage,b.time,b.boss>0,b.alive(),b.recruits,
  start-trace_last if trace_last else 0,render-start,now-render,trace_tick,trace_sync,trace_count,
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
  b.opened,b.special_on,knock.hold>0]))
 trace_last=now
 trace_tick=0
 trace_count=0
 trace_sync=0
 if b.result!="":
  trace_done=true
  print("BBEND ",b.result)

func _ready():
 RenderingServer.frame_post_draw.connect(trace_frame)''')
replace(' lesson.ready_to_run(save_records)',' lesson.done=true # Returning player fixture')
replace(' woke_us=Time.get_ticks_usec()', ' woke_us=Time.get_ticks_usec()\n trace_start=woke_us')
replace('  if not steer_keys.is_empty():\n    var climb', '''  formation.goal=Pilot.choose(b,x)
   formation.goal_row=b.WEAPON_SPOT.y if b.bare() else Formation.HOME
   b.lane=0 if formation.goal<138 else 2 if formation.goal>402 else 1
   pending_skill=b.charge>=1 and (b.strike_left>0 or b.seconds_to_line()<1.3)
   pending_orbital=b.powers.strikes>0 and (b.boss>0 or b.alive()>90)
   if not steer_keys.is_empty():
    var climb''')
replace('  b.tick(dt)\n  sound.listen(b)', '''  var before_tick:=Time.get_ticks_usec()
  b.tick(dt)
  trace_tick+=Time.get_ticks_usec()-before_tick
  trace_count+=1
  sound.listen(b)''')
replace('  battlefield.sync(b,x,formation)','''  var before_sync:=Time.get_ticks_usec()
  battlefield.sync(b,x,formation)
  trace_sync+=Time.get_ticks_usec()-before_sync''')
replace('func _ready():\n RenderingServer.frame_post_draw.connect(trace_frame)', '''func _ready():
 RenderingServer.frame_pre_draw.connect(func(): trace_render=Time.get_ticks_usec())
 RenderingServer.frame_post_draw.connect(trace_frame)''')
p.write_text(s)

# Select independently of normal one-run frame tracing.
import os
if os.environ.get("MEMORY_RUN") == "1":
    s = s[:s.index('func trace_frame():')] + Path(__file__).with_name('memory.gd').read_text() + '\n' + s[s.index('func _ready():'):]
    replace('func begin_run():', '''func begin_run():
 cycles+=1
 trace_done=false
 board_handled=false
 menu_handled=false
 next_sample=0''')
    p.write_text(s)
