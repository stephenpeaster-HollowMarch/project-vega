"""Split the first gameplay ticks in the disposable staging copy only."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
if not (root/'stage/opening_web.gd').is_file():
    raise ValueError('expected a prepared opening benchmark')
path = root/'src/main.gd'
s = path.read_text()
start = s.index('func _physics_process(dt):')
end = s.index('\nfunc ', start+1)
body = s[start:end]
# Attribute time up to the next marker. Collect only the first eight ticks.
markers = ['  if lesson.skips():', '  b.tick(dt)', '  sound.listen(b)',
           '  if in_3d() and b.fierce and not lesson.done', '  portrait.update(',
           '  reactions.tick(b)', '  x = formation.run(', '  formation.follow(',
           '  reactions.capture(', '  if battlefield: reactions.gunfire.capture(',
           '  queue_redraw()']
offsets = []
for marker in markers:
    offsets.append(body.index('\n'+marker, offsets[-1] if offsets else 0)+1)
for i, offset in reversed(list(enumerate(offsets))):
    if i == 0:
        probe = '  var tracing:=opening_ticks<8\n  var stamp:=Time.get_ticks_usec() if tracing else 0\n'
    else:
        probe = ('  if tracing:\n   var now:=Time.get_ticks_usec()\n'
                 f'   opening_sections[{i-1}]+=now-stamp\n   stamp=now\n')
        if i == len(offsets)-1:
            probe += '   opening_ticks+=1\n'
    body = body[:offset]+probe+body[offset:]
prefix = 'var opening_ticks:=0\nvar opening_sections:=['+','.join(['0']*(len(markers)-1))+']\n'
path.write_text(s[:start]+prefix+body+s[end:])

# Keep audio playback unchanged. Time the first battle track start inside listen().
sound = root/'src/sound.gd'
s = sound.read_text()
line = ' if name!="" and not players[name].playing: players[name].play()'
assert s.count(line) == 1
s = s.replace('func music(name:String):','var battle_start_us:=-1\nfunc music(name:String):')
s = s.replace(line, ''' if name!="" and not players[name].playing:
  var stamp:=Time.get_ticks_usec()
  players[name].play()
  if name=="battle" and battle_start_us<0: battle_start_us=Time.get_ticks_usec()-stamp''')
sound.write_text(s)
