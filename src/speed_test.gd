extends RefCounted

# The same scene again and again, played by itself, each time with one suspect
# switched off. What gets faster without it is the cause. The plain takes
# before, between and after show whether the phone itself slows down.
# December 30, on his phone: the suspects "screen", "sparks" and "pixels" made no
# difference, "sound" did. The short version now shows the first use and the second.
const TAKES:=["",""]
const LEAD:=2.0
const TAIL:=1.6
const NAMES:={"":"everything on","screen":"without the screen colours","sparks":"without lightning and bullets","sound":"without sound","pixels":"with fewer pixels"}
var on:=false
var hero:=0
var take:=0
var started:=0.0
var fired:=false
var over_at:=-1.0
var was_step:=0
var was_hero:=0

func off(what:String)->bool: return on and TAKES[take]==what
func title()->String: return "SPEED TEST  %d / %d"%[hero*TAKES.size()+take+1,TAKES.size()*2]

func begin(game):
 on=true
 hero=0
 take=0
 was_step=game.quality.step
 was_hero=game.selected
 if game.recorder.page!=null: game.recorder.page.begin()
 set_up(game)

func set_up(game):
 game.recorder.clear()
 game.recorder.test="%s/%d/%s"%[["vega","nyx"][hero],take,TAKES[take] if TAKES[take]!="" else "all"]
 if game.selected!=hero or not game.playing:
  game.select(hero)
  game.steer(Vector2(270,700),true)
 game.dev_jump(0,false)
 var b=game.b
 b.unbeaten=true
 b.recruits=60
 b.charge=1
 # A full road, the same in every take.
 b.threats.clear()
 b.head=0
 for i in 420: b.threats.append(420.0-i*.55)
 b.boss_at=b.time+60
 b.boss_locked=true # nobody taps here
 b.stage_from=b.time
 game.formation.goal=270
 game.quality.step=4 if TAKES[take]=="pixels" else was_step
 game.quality.apply(game.get_viewport())
 game.sound.still=TAKES[take]=="sound"
 started=b.time
 fired=false
 over_at=-1.0

# Once for every tick of the battle.
func tick(game):
 if not on: return
 var b=game.b
 b.health=5
 if not fired:
  if b.time-started<LEAD: return
  fired=true
  b.charge=1
  game.pending_skill=true
  return
 var busy:bool=b.boost>0 or b.brewing() or b.well_open() or b.time-started<LEAD+.3
 if busy:
  over_at=-1.0
  return
 if over_at<0: over_at=b.time
 if b.time-over_at<TAIL: return
 game.recorder.hand_over(game)
 take+=1
 if take==TAKES.size():
  take=0
  hero+=1
  if hero==2:
   finish(game)
   return
 set_up(game)

func finish(game):
 on=false
 hero=0
 take=0
 game.recorder.test=""
 game.recorder.clear()
 game.sound.still=false
 game.quality.step=was_step
 game.quality.apply(game.get_viewport())
 if game.recorder.page!=null: game.recorder.page.done()
 game.go_to_menu()
