extends RefCounted

# Every track the game has: its file, its name on the screen, where it goes on
# after the first time round, and where it is at home. All of them lie beside the
# game (music/) and are only fetched when they are needed or picked.
const LIST:=[
 ["menu","QUIET EVENING",19.8298,"menu"],
 ["softnight","SOFT NIGHT",61.3007,"menu"],
 ["slowmemory","SLOW MEMORY",30.1859,"menu"],
 ["memory","MEMORY",40.8671,"menu"],
 ["memory2","MEMORY TWO",26.8887,"menu"],
 ["neonnight","NEON NIGHT",53.731,"menu"],
 ["neonnight2","NEON NIGHT TWO",52.3378,"menu"],
 ["select","CHOOSE ME",18.9939,"menu"],
 ["select2","CHOOSE ME TWO",98.6384,"menu"],
 ["lullaby","LULLABY",2.9722,"menu"],
 ["lullaby2","LULLABY TWO",59.4431,"menu"],
 ["sunset","SUNSET",58.0963,"menu"],
 ["battle","CHIPTUNE",58.9787,"game"],
 ["swarm","SWARM",79.4122,"game"],
 ["boss","BIG BOSS",68.8239,"game"],
 ["heroic","HEROIC",64.923,"game"],
 ["groove","NIGHT GROOVE",62.9261,"game"],
 ["swarm2","SWARM TWO",75.0469,"game"],
 ["heroic2","HEROIC TWO",42.3996,"game"],
 ["groove2","GROOVE TWO",94.5981,"game"],
 ["neon","NEON RUSH",57.0282,"game"],
 ["neon2","NEON CHASE",81.3163,"game"],
 ["rock","ARCADE ROCK",50.248,"game"],
 ["rock2","STREET ROCK",72.4927,"game"],
 ["assault","BRIDGE ASSAULT",49.0405,"game"],
 ["rockhot","ROCK ON FIRE",50.248,"game"],
 ["rockboss","FINAL ROCK",46.526,"game"],
 ["ironboss","IRON BOSS",55.1203,"game"],
 ["queenboss","QUEEN BOSS",74.9172,"game"],
 ["oldboss","IRON GIANT",34.9693,"game"],
]

static func row(id:String)->Array:
 for tune in LIST:
  if tune[0]==id: return tune
 return []

static func title(id:String)->String: return row(id)[1] if not row(id).is_empty() else "AUTO"
static func game()->Array: return LIST.filter(func(tune): return tune[3]=="game")

# Level 3: one song in three heats (tools/audio/rock_versions.py). They change over at
# the same place in the song, the boss version runs that much faster.
const ROCK:={"rock":1.0,"rockhot":1.0,"rockboss":1.08}
const INSTEAD:={"swarm":"battle","rock":"battle","rockhot":"overdrive","rockboss":"boss","ironboss":"boss","queenboss":"boss"} # when one cannot be fetched
# Every boss comes out in silence and in slow motion, only he makes a sound
# (Stephen, December 31). Battle seconds around his arrival.
const FADES:=1.3 # the song of the road ends this long before he is there
const SLOW_FROM:=-.35
const SLOW_TO:=1.15 # he stands: fight and music break in together
const SLOWNESS:=4 # one battle tick in so many pictures: six seconds to look at
# They come out of the gate as the soldiers do. When each foot comes down, in seconds
# to look at. The Queen flies: when she leaves the tunnel, when she shoots up, when
# she hangs there. tools/audio/boss_entrances.py has the same numbers.
const STEPS:=[[.95,2.05,3.15,4.25],[1.1,3.3,4.2],[.75,1.65,2.55,3.45,4.35]]
const RISES:=["dread_rise","queen_rise","thresher_rise"]
const BOSS_SONGS:=["ironboss","queenboss","rockboss"] # each his own (Stephen, December 31)
# What a fight will ask for next, fetched and unpacked before it is needed. The song
# of the next road comes while the boss is fought.
static func at_hand(b,own:bool)->Array:
 var power:="overdrive" if b.hero==0 else "well"
 if own: return [power]
 var soon:Array=[[power,"ironboss"],[power,"queenboss"],["rock","rockhot","rockboss"]][b.stage].duplicate()
 if b.boss>0 and b.stage<2 and b.stages>1: soon.append(["swarm","rock"][b.stage])
 return soon
static func looms(b)->bool:
 var age:float=b.time-b.boss_at
 return b.fierce and not b.go_soon and b.result=="" and age>=SLOW_FROM and age<SLOW_TO
static func looked(b,ahead:=0.0)->float: return (b.time+ahead-b.boss_at-SLOW_FROM)*SLOWNESS

# What a fight asks for right now.
static func fight(b,own:bool)->String:
 var going:bool=b.result==""
 if b.result!="" and b.result!="Bridge secured": return ""
 var last:bool=b.stage==2 and not own
 if going and (b.hero==0 and b.boost>.4 or b.hero==1 and b.well_open()):
  return "rockhot" if last else "overdrive" if b.hero==0 else "well"
 if b.boss>0 or b.boss_countdown()>0:
  if own or not b.fierce: return "boss"
  var age:float=b.time-b.boss_at
  return ["battle","swarm","rock"][b.stage] if age<-FADES else "" if age<SLOW_TO and not b.go_soon else BOSS_SONGS[b.stage]
 return "rock" if last else "swarm" if b.stage==1 else "battle"
