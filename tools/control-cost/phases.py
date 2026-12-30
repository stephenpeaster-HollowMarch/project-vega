"""Subdivide Web trace intervals on disposable export scripts only."""
from pathlib import Path
import sys

p = Path(sys.argv[1])/'src/main.gd'
s = p.read_text()
assert 'func trace_frame():' in s and 'BBFRAME ' in s


def replace(anchor, text):
    global s
    assert s.count(anchor)==1, anchor
    s=s.replace(anchor,text)


replace('func trace_frame():', '''var phase_us:={}
func trace_frame():''')
replace(' if not playing or trace_done: return',''' if not playing or trace_done:
  phase_us.clear()
  trace_tick=0
  trace_sync=0
  trace_count=0
  return''')
for signature, name, args in [
    ('_physics_process(dt)', 'physics','dt'),
    ('_process(_dt)', 'idle','_dt'),
    ('_draw()', 'canvas','')
]:
    replace(f'func {signature}:', f'''func {signature}:
 var at_us:=Time.get_ticks_usec()
 phase_{name}({args})
 phase_us["{name}"]=phase_us.get("{name}",0)+Time.get_ticks_usec()-at_us
 phase_us["{name}_end"]=Time.get_ticks_usec()

func phase_{name}({args}):''')
replace('  sound.listen(b)', '''  var at_audio:=Time.get_ticks_usec()
  sound.listen(b)
  phase_us["audio"]=phase_us.get("audio",0)+Time.get_ticks_usec()-at_audio''')
replace('   battlefield.get_ready(selected)', '''   var at_sheets:=Time.get_ticks_usec()
   battlefield.get_ready(selected)
   phase_us["sheets"]=Time.get_ticks_usec()-at_sheets''')
replace(' trace_last=now',''' phase_us["wake"]=start
 phase_us["pre"]=render
 phase_us["post"]=now
 print("BBPHASE ",JSON.stringify(phase_us))
 phase_us.clear()
 trace_last=now''')
p.write_text(s)

audio = p.with_name('sound.gd')
s = audio.read_text()
replace(' if name!="" and not players[name].playing: players[name].play()', ''' if name!="" and not players[name].playing:
  var started:=Time.get_ticks_usec()
  players[name].play()
  print("BBTRACK ",name," ",Time.get_ticks_usec()-started)''')
audio.write_text(s)
s = p.read_text()
replace('  if arcade.age>=.3: stamp_once("coin-ready")','''  if arcade.age>=.3: stamp_once("coin-ready")
  if arcade.coin_at>=0 and not measured.has("probe"):
   measured["probe"]=true
   var mode=JavaScriptBridge.eval("window.audioTrial")
   var player:AudioStreamPlayer=sound.players["battle"]
   var start:=Time.get_ticks_usec()
   if mode=="register" and not AudioServer.is_stream_registered_as_sample(player.stream):
    AudioServer.register_stream_as_sample(player.stream)
   if mode=="stream": player.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
   print("BBPREP ",mode," ",Time.get_ticks_usec()-start)''')
p.write_text(s)
