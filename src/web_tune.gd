extends RefCounted

# A song on the web, played by the browser itself (tools/bridge3d/web_music.js). The
# engine would unpack a whole song at once when it plays for the first time, and the
# picture stood still for a quarter of a second (measured December 31). The browser
# does it beside the game. Answers to the same names as an AudioStreamPlayer.
var page
var id:=""
var length:=0.0
var playing:=false
var volume_db:=-60.0:
 set(to):
  volume_db=to
  if absf(to-told)<.05: return
  told=to
  page.level(id,0.0 if to<=-59 else db_to_linear(to))
var told:=-100.0
var pitch_scale:=1.0:
 set(to):
  if to==pitch_scale: return
  pitch_scale=to
  page.rate(id,to)
var stream_paused:=false:
 set(to):
  if to==stream_paused: return
  stream_paused=to
  page.hold(id,to)

func _init(from,name:String,long:float):
 page=from
 id=name
 length=long

func play(from:=0.0):
 playing=true
 page.play(id,from)

func stop():
 playing=false
 page.stop(id)

func get_playback_position()->float: return float(page.at(id))
func queue_free():
 playing=false
 page.drop(id)
