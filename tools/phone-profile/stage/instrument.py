"""Instrument a disposable, prepared dd63f7b stage, never the source tree."""
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve()
assert 'build' in root.parts and (root / 'stage/parts.json').is_file()
bridge = root / 'stage/bridge.gd'
main = root / 'src/main.gd'
source = bridge.read_text()
assert 'profile_marks' not in source
start = source.index('func _ready():')
end = source.index('\nvar boss_shade:', start)
groups = {
    'camera': 'ally_order.sort_custom', 'coast': 'coast()', 'deck': 'deck()',
    'fort': 'fort()', 'supplies': 'supply_tracks()', 'fragments': 'init_fragments()',
    'crowd': 'for slot in 2:', 'boss': 'boss=place', 'queen': 'queen=preload',
    'hive': 'hive=preload', 'sword': 'sword=preload', 'titan': 'titan=preload',
    'vega': 'hero=Node3D', 'vega_film': 'film=preload', 'nyx': 'alternate=Node3D',
    'nyx_film': 'nyx_film=preload', 'haze': 'var haze:=', 'drop': 'drop=preload',
    'runway': 'runway=preload', 'threats': 'init_threats()', 'wrecks': 'first_army=',
    'troops': 'troops=preload', 'thresher': 'thresher=preload', 'yard': 'yard=preload',
    'shadows': 'var ring:='
}
body = source[start:end]
for label, prefix in groups.items():
    anchor = '\n ' + prefix
    assert body.count(anchor) == 1, prefix
    body = body.replace(anchor, f'\n profile_marks["{label}"]=Time.get_ticks_usec()' + anchor)
source = source[:start] + 'var profile_marks:={}\n' + body + source[end:]
text = main.read_text()
anchor = ' stage_parts.clear()\n build_stage()\n stage_held.clear()'
assert text.count(anchor) == 1
text = text.replace(anchor, ''' var count:=stage_parts.size()
 stage_parts.clear()
 JavaScriptBridge.eval("window.stageStart()")
 build_stage()
 stage_held.clear()
 stage_times["done"]=Time.get_ticks_usec()
 JavaScriptBridge.eval("window.stageEnd("+JSON.stringify([count,all,stage_times,battlefield.profile_marks])+")")

var stage_times:={}''')
for label, prefix in [('new','battlefield=load('),('attach','add_child(battlefield)'),
                      ('move','move_child(battlefield,0)'),('quality','quality.apply(get_viewport())'),
                      ('record','recorder.mark("stage")')]:
    anchor = '\n ' + prefix
    assert text.count(anchor) == 1, prefix
    text = text.replace(anchor, f'\n stage_times["{label}"]=Time.get_ticks_usec()' + anchor)
bridge.write_text(source)
main.write_text(text)
