extends RefCounted

# Teaches the one thing the game cannot show by itself: tapping an enemy that
# hangs back. The first mortar shell lands, time runs down and stops, the
# words type themselves in, and the tap that answers them starts it again.
const SLOW:=36 # real frames from full speed to a stop
const LETTER:=.030
const LINES_TOUCH:=["MORTAR WALKER","It stays back and shells your troops.","TAP IT to turn all your fire on it.","Tap it again to go back to auto fire."]
const LINES_MOUSE:=["MORTAR WALKER","It stays back and shells your troops.","CLICK IT to turn all your fire on it.","Click it again to go back to auto fire."]
const PATH:="user://lesson_mortar.txt"
enum { OFF, SLOWING, FROZEN }
var phase:=OFF
var frames:=0
var clock:=0.0
var done:=false
var typed:=0
var lines:=LINES_TOUCH
var foe_id:=-1
var letters:=0

func ready_to_run(save:bool):
 done=done or save and FileAccess.file_exists(PATH)

func begin(id:int,touch:bool):
 if done or phase!=OFF: return
 phase=SLOWING
 frames=0
 clock=0
 typed=0
 foe_id=id
 lines=LINES_TOUCH if touch else LINES_MOUSE
 letters=0
 for line in lines: letters+=line.length()

# True when this frame's battle tick should be skipped.
func skips()->bool:
 if phase==OFF: return false
 if phase==FROZEN: return true
 frames+=1
 if frames>=SLOW:
  phase=FROZEN
  return true
 # Every second frame, then every third, fourth and so on.
 var gap:=2+frames/9
 return frames%gap!=0

# Returns true when another letter appeared, for the typing sound.
func advance(dt:float)->bool:
 if phase!=FROZEN: return false
 clock+=dt
 var now:=mini(letters,int(maxf(0,clock-.25)/LETTER))
 var ticked:=now>typed
 typed=now
 return ticked

func finish(save:bool):
 phase=OFF
 done=true
 if not save: return
 var file:=FileAccess.open(PATH,FileAccess.WRITE)
 if file: file.store_string("1")

func cancel():
 phase=OFF
 foe_id=-1

# The part of each line that has been typed so far.
func shown()->PackedStringArray:
 var out:=PackedStringArray()
 var left:=typed
 for line in lines:
  out.append(line.left(maxi(0,left)))
  left-=line.length()
 return out

func strength()->float:
 return 0.0 if phase==OFF else frames/float(SLOW) if phase==SLOWING else 1.0
