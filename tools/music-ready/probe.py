"""Instrument only the temporary export. The normal game contains no trial code."""
from pathlib import Path
import os
import sys

root = Path(sys.argv[1])
assert root.name.startswith('bridge.') and (root/'stage/sword_sweep.ogv').is_file()
source = Path('src/sound.gd').read_text()
source += '\n'+Path('tools/music-ready/pace.gd.inc').read_text()
source=source.replace('# Only the reviewed', 'if OS.has_feature("web") and JavaScriptBridge.eval("window.bbPaced === true"): prepare_battle()\n # Only the reviewed')
source=source.replace(' clock+=dt',' clock+=dt\n if slices and track=="battle": boss_slice()')
source=source.replace('func listen(b):','func listen(b):\n if slices and b.charge>0: prepare_ability(b.hero)')
if os.getenv("OPENING_COST") == "1":
    source += '\nvar mix_ahead:=false\n'
    source = source.replace('func prepare_battle():','func prepare_battle():\n mix_ahead=JavaScriptBridge.eval("window.mixAhead === true")')
    source = source.replace('if slices and track=="battle": boss_slice()', 'if slices and mix_ahead and track=="battle": boss_slice()')
anchor = ' if name!="" and not players[name].playing: players[name].play()'
assert source.count(anchor)==1
source = source.replace(anchor, ''' if name!="" and not players[name].playing:
  var ready_before:=AudioServer.is_stream_registered_as_sample(players[name].stream)
  print("BBREQUEST ",name)
  var start:=Time.get_ticks_usec()
  players[name].play()
  print("BBTRACK ",name," ",Time.get_ticks_usec()-start," ",ready_before)''')
(root/'src/sound.gd').write_text(source)
if os.getenv("FULL_CAMPAIGN") == "1":
    sys.exit(0)
p = root/'src/main.gd'
s = p.read_text()
assert s.count('func _process(_dt):')==1 and 'BBFRAME ' in s
p.write_text(s.replace('func _process(_dt):','''var retry_at:=-1.0
var retried:=false
func _process(_dt):
 if playing and not retried and sound.track=="boss":
  if retry_at<0: retry_at=b.time+2.0
  elif b.time>=retry_at:
   print("BBRETRY ",b.time," ",b.recruits)
   retried=true
   play_again()
 elif playing and retried and b.time>1.0 and sound.track=="battle":
  trace_done=true
  print("BBEND Retry")
  retried=false
  retry_at=-1.0'''))

# Separate correctness export to exercise every long track twice without
# including digest work in the gameplay measurements.
if os.environ.get('CHECK_CHANNELS') == '1':
    s = p.read_text()
    marker = 'func _process(_dt):'
    assert s.count(marker) == 1
    p.write_text(s.replace(marker, '''var test_keys:=["battle","boss","overdrive","well","menu","battle","boss","overdrive","well"]
var sample_index:=0
func _process(_dt):
 if playing:
  if JavaScriptBridge.eval("window.starts.length")<=sample_index: return
  if sound.slices and sample_index==1 and not AudioServer.is_stream_registered_as_sample(sound.players.boss.stream): return
  if sound.slices and sample_index in [2,3,7,8]: sound.prepare_ability(0 if sample_index in [2,7] else 1)
  if sample_index==test_keys.size():
   print("BBEND Retry")
   sample_index+=1
  elif sample_index<test_keys.size():
   sound.music("")
   for voice in sound.players.values(): voice.stop()
   sound.music(test_keys[sample_index])
   sample_index+=1
  return''').replace('func _physics_process(dt):', 'func _physics_process(dt):\n if playing: return'))
