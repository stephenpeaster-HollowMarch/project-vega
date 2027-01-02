extends Node

# Listens to the battle and plays what just happened. It never changes the
# simulation, so a muted run and a loud run are the same run.
const Battle=preload("res://src/battle.gd")
const Jackpot=preload("res://src/jackpot.gd")
const DIR:="res://assets/audio/"
const VOICES:=16
# Shortest gap between two plays of one sound, in seconds.
const GAPS:={"pop":.12,"trap":.3,"crunch":.09,"squad":.075,"vega":.05,"pickup":.08,"boom":.10,"hurt":.25,"warning":.5,"core_fire":.55,"nyx_boss":.20}
var streams:={}
var voices:Array[AudioStreamPlayer]=[]
var players:={}
var track:=""
var muted:=false
# How loud she wants the music and the effects, 0 to 1.
var music_level:=1.0
var effect_level:=1.0
func bus(name:String)->StringName:
 if AudioServer.get_bus_index(name)<0:
  AudioServer.add_bus()
  AudioServer.set_bus_name(AudioServer.bus_count-1,name)
 return name

func set_levels(tunes:float,effects:float):
 music_level=tunes
 effect_level=effects
 for pair in [["Music",tunes],["Effects",effects]]:
  var at:=AudioServer.get_bus_index(bus(pair[0]))
  # The ear hears a curve, not a line.
  AudioServer.set_bus_volume_db(at,linear_to_db(maxf(.0001,pow(pair[1],1.7))))
  AudioServer.set_bus_mute(at,pair[1]<=.001)
var last_play:={}
var clock:=0.0
var seen:={}
var duck:=0.0
var ending:=-1.0
var rng:=RandomNumberGenerator.new()

# The opening is heard once. After the end the music goes on from here.
const Tunes:=preload("res://src/tunes.gd")
func _ready():
 for i in VOICES:
  var voice:=AudioStreamPlayer.new()
  voice.bus=bus("Effects")
  add_child(voice)
  voices.append(voice)
 if OS.has_feature("web"):
  post=JavaScriptBridge.get_interface("belleTunes")
  unpacked=JavaScriptBridge.create_callback(func(out): on_page(str(out[0]),float(out[1])))
  landed=JavaScriptBridge.create_callback(func(out): arrived(str(out[0]),JavaScriptBridge.js_buffer_to_packed_byte_array(out[1]) if out[1] else PackedByteArray()))

# The arcade around the cabinet, heard whenever she steps back from the glass.
var hall:=false
# One minute of it (tools/audio/arcade_room.py), beside the game like the songs.
const HALL:=-9.0
var room # a player, or on the web the page's own
var room_asked:=false
func hum(dt:float):
 if room==null:
  if not hall or room_asked: return
  room_asked=true
  if post:
   if post.can(): post.ready("room",0.0,unpacked)
   return
  var folder:=OS.get_environment("BELLE_MUSIC")
  var from:=(folder if folder!="" else ProjectSettings.globalize_path("res://music"))+"/room.ogg"
  if not FileAccess.file_exists(from): return
  var tune:=AudioStreamOggVorbis.load_from_file(from)
  tune.loop=true
  room=AudioStreamPlayer.new()
  room.bus=bus("Music")
  room.stream=tune
  room.volume_db=-60
  add_child(room)
 if hall and not room.playing: room.play()
 room.volume_db=move_toward(room.volume_db,HALL if hall else -60.0,dt*(60 if hall else 40))
 if not hall and room.volume_db<=-59 and room.playing: room.stop()

# His long-range moves announce themselves: launch, whistle, charge, shot.
func artillery(b):
 var cycle=b.special
 var due:=[]
 match cycle.kind:
  "missiles": due=[["d_launch",35,-1],["d_fall",cycle.warned-62,-3]]
  "twins":
   due=[["lock",2,-5],["d_charge",cycle.warned-70,-6]]
   if cycle.phase==cycle.Phase.ACTIVE and cycle.ticks_left in [150,84]: play("h_laser",-7,1.15)
  "chop","sweep": due=[["h_laser",6,-9],["d_charge",cycle.warned-62,-9]]
  "charge": due=[["d_charge",4,-9],["stomp",cycle.warned-56,-5],["drum",cycle.warned-36,-4]]
  "laser":
   due=[["d_charge",cycle.warned-104,1]]
   if cycle.phase==cycle.Phase.WARNING: charge(cycle)
 var gone:int=cycle.warned-cycle.ticks_left
 if cycle.phase==cycle.Phase.WARNING:
  for cue in due:
   var key:=[cycle.serial,cue[0]]
   if gone>=cue[1] and gone<cue[1]+12 and seen.get(cue[0],[])!=key:
    seen[cue[0]]=key
    play(cue[0],cue[2])
 if cycle.kind=="volley":
  var landed:=0
  for shot in cycle.shots: landed+=int(shot.blown>=0)
  var count:=[cycle.serial,cycle.shots.size(),landed]
  var old:Array=seen.get("volley",[0,0,0])
  if count!=old:
   seen.volley=count
   if count[1]>(old[1] if old[0]==count[0] else 0): play("d_cannon",-2,1.0,.04)
   if count[2]>(old[2] if old[0]==count[0] else 0):
    play("d_blast",-4,1.12,.05)
    buzz([45])

# The visor draws breath: a deep pull, then pulses that come closer together
# and climb, and the music steps back for the blow.
const PULSES:=[1.95,1.55,1.2,.92,.70,.52,.38] # seconds before the blow
func charge(cycle):
 var left:float=cycle.ticks_left/60.0
 if cycle.serial!=seen.get("breath",-1):
  seen.breath=cycle.serial
  seen.pulse=0
  play("well_in",-5,.62)
 var next:int=seen.get("pulse",0)
 if next<PULSES.size() and left<=PULSES[next]:
  seen.pulse=next+1
  play("lock",-9+next,.55+.11*next)
  buzz([10+next*4])
 if left<1.1: duck=maxf(duck,14)

func sample(name:String)->AudioStream:
 if not streams.has(name): streams[name]=load(DIR+name+".ogg")
 return streams[name]

# In the browser a sound is unpacked COMPLETELY the first time it is played, in the middle of that picture: 23 ms for the start of Overdrive, measured by Codex
# (January 2, Relay 1368; the hint came from Kestrel). So the long ones are unpacked while she is being chosen, one at a time, what comes first in a fight first.
const HERS:=[["od_start","od_end","vega_ready"],["well_charge","well_shot","well_in","well_storm","well_out","nyx_ready"]]
const SOON:=["powerup","boom","warning","squad","double","hundred","stomp","orbital","freeze","gate","freed","lock","drum","wall_up","d_launch","d_blast","repulse","queen","wall_down","jackpot","cheering"]
var primed:={}
func prime(hero:int)->bool: # true as long as there was one to do
 for name in HERS[clampi(hero,0,1)]+SOON:
  if primed.has(name): continue
  primed[name]=true
  var one:=sample(name)
  if one and not AudioServer.is_stream_registered_as_sample(one): AudioServer.register_stream_as_sample(one)
  return true
 return false

# Some recordings are much hotter than others. This brings them level, measured
# against the music: pickups a little above it, wins more, danger clearly.
# Balanced on recordings of whole minutes of play (tools/audio/mix): over time
# the effects are as loud as the music, only the big moments rise above it.
const TRIM:={"vega_pick":-7,"nyx_pick":-7,"od_start":-11,"od_end":-11,"hurt":-12,"vega_ready":-10,"nyx_ready":-10,"h_laser":-6,"h_train":-6,"freed":-6,"warning":-3,"cheer_vega":-5,"cheer_nyx":-5,"trap":-3,"well_in":-5,"well_storm":-5,"well_shot":-5,"well_out":-4,"orbital":-4,"d_beam":-4,"d_blast":-3,"vega":-7.5,"nyx":-3,"clink":-9,"mortar_a":-5,"mortar_b":-5,"mortar_c":-5,"mortar_d":-5,"mortar":-3,"mortar_hit":-3,"runner":-5,"squad":-4,"boom":-5,"queen":-5,"pop":-4,"hundred":-3,"step1":-3,"step2":-3,"step3":-3,"step4":-3,"step5":-3,"step6":-3,"step7":-3,"step8":-3}
var core_seen:=[-100.0,-100.0,-100.0,-100.0]
var core_blink:=0
var core_lost:=-100.0
func core(c,now:float):
 if c.dropped_at>core_seen[0]: play("d_launch",-12,1.5)
 if c.armed_at>core_seen[1]: play("core_take",0)
 if c.arm==c.FIRE and c.hit_at>core_seen[2]: play("core_fire",-7,rng.randf_range(.94,1.06))
 if c.arm==c.BOLT and c.hit_at>core_seen[2]: play("core_bolt",-4,rng.randf_range(.92,1.1))
 if not c.flying.is_empty():
  if c.flying[-1][0]-.2>core_seen[3]: play("d_launch",-9,1.25)
  if c.hit_at>core_seen[2]: play("boom",-9,rng.randf_range(1.0,1.25))
  core_seen[3]=c.flying[-1][0]
 # Nobody has taken it: it blinks faster and faster, and then it is gone.
 if c.lying and c.fading(now)<1:
  var step:int=c.blink(now)
  if step!=core_blink and step%2==0: play("core_blink",-5,1.0+.35*(1-c.fading(now)))
  core_blink=step
 if c.lost_at>core_lost: play("core_fade",-1)
 core_lost=c.lost_at
 core_seen[0]=c.dropped_at
 core_seen[1]=c.armed_at
 core_seen[2]=c.hit_at

# The counter ticks faster and higher, a bell for the record, a stamp for the
# rank, rattling gold, the jackpot, and then the coins ring into her purse.
var paid_until:=-1.0
var last_ring:=0.0
var last_tick:=0.0
func jackpot(b):
 if b.showy:
  chest(b)
  return
 var age:float=Jackpot.shown(b)
 if age<Jackpot.RUN or age>Jackpot.HOP+1 or b.ranks.is_empty():
  paid_until=0
  last_ring=0
  last_tick=0
  return
 var force:float=Jackpot.power(b)
 if age<Jackpot.HIT:
  var u:float=(age-Jackpot.RUN)/(Jackpot.HIT-Jackpot.RUN)
  if age-last_tick>=lerpf(.085,.042,u):
   last_tick=age
   play("blip",-5+3*u,.75+1.15*u)
 var record:float=Jackpot.crossing(b)
 if record<INF and paid_until<record and age>=record: play("hundred",0,1.12)
 for beat in [[Jackpot.HIT,"lock",0,.8],[Jackpot.HIT+.02,"boom",-9,1.3],[Jackpot.HIT+.06,"rattle",-7+5*force,1.0],[Jackpot.BURST,"jackpot",-7+6*force,1.0],[Jackpot.BURST+.01,"boom",-8+8*force,.8]]:
  if paid_until<beat[0] and age>=beat[0]: play(beat[1],beat[2],beat[3])
 if age>Jackpot.HIT and age<Jackpot.BURST+1.2: duck=maxf(duck,7+6*force)
 var ring:=age-Jackpot.CALL-Jackpot.FLIGHT
 if ring>0 and age<Jackpot.HOP and age-last_ring>=.055:
  last_ring=age
  # The same bells as for a soldier she frees, one for every coin, up the ladder.
  var way:float=ring/(Jackpot.HOP-Jackpot.CALL-Jackpot.FLIGHT)
  play("step%d"%(1+mini(LADDER-1,int(way*LADDER))),-7,1.0,.012)
 paid_until=age

# The chest has its own music, one tune for each rank, and everything else is
# silent as long as it plays (tools/audio/chest_music.py).
var chest_at:=-1.0
func chest(b):
 var age:float=b.chest_age()
 if age<(b.CHEST_LANDS-.3 if b.straight else Jackpot.RUN) or age>Jackpot.hop(b)+.5:
  chest_at=-1.0
  last_tick=0
  last_ring=0
  return
 var stop:float=Jackpot.stop_at(b)
 var tune:String="chest_"+["s","a","b","c"][b.ranks[-1]]
 var run:float=Jackpot.run_at(b)
 var full:float=Jackpot.full_at(b)
 if age>=run and age<full:
  # The counter ticks. Over the tune of the chest only softly, and higher each metal.
  var u:float=(age-run)/(full-run)
  if age-last_tick>=(.11 if b.straight else lerpf(.085,.042,u)):
   last_tick=age
   play("blip",(-15 if b.straight else -5)+3*u,.75+1.15*u)
 if b.straight:
  for n in Jackpot.TURNS[b.ranks[-1]].size():
   var at:float=Jackpot.turn_at(b,n)
   if chest_at<at and age>=at and age<at+.3: play("metal_up",-3,[1.0,1.122,1.335][n])
  if chest_at<stop+.3 and age>=stop+.3 and age<stop+.6: play("jackpot",-5)
  # The rockets: phueeewwee, and pop.
  var shells:Array=Jackpot.rockets(b)
  for n in shells.size():
   var at:float=shells[n][0]
   if chest_at<at and age>=at and age<at+.2: play("fw_up%d"%(1+n%3),-13,[1.0,1.07,.94,1.12][n%4])
   at+=Jackpot.CLIMB
   if chest_at<at and age>=at and age<at+.2: play("fw_pop%d"%(1+n%3),-8 if shells[n][3]<300 else -4,[1.0,.93,1.08][n*2%3])
 var record:float=Jackpot.crossing(b)
 if record<INF and chest_at<record and age>=record: play("hundred",0,1.12)
 # A tap may have jumped over some of these. Only what is due now is heard.
 for cue in [[full if b.straight else Jackpot.HIT,"lock",0],[b.CHEST_LANDS-.02,"chest_land",-1],[b.CHEST_OPENS,"chest_shake",-3],[b.CHEST_POPS,tune,-3],[stop+.18,"chest_end",-2]]:
  if chest_at<cue[0] and age>=cue[0] and age<cue[0]+.3:
   if cue[1] in ["chest_end",tune]: cut_off(["chest_shake","chest_land",tune])
   play(cue[1],cue[2])
 if chest_at<stop and age>=stop: cut_off([tune])
 if age>b.CHEST_LANDS-.5 and age<stop+1.2: duck=maxf(duck,46)
 var ring:float=age-Jackpot.call_at(b)-Jackpot.FLIGHT
 if ring>0 and age<Jackpot.hop(b) and age-last_ring>=.055:
  last_ring=age
  play("step%d"%(1+mini(LADDER-1,int(ring/(Jackpot.hop(b)-Jackpot.call_at(b)-Jackpot.FLIGHT)*LADDER))),-7,1.0,.012)
 chest_at=age

# The howitzer (Stephen, December 30), and the shell when it lands.
func shell_lands(hurt:bool): play("mortar_hit",-3 if hurt else -8,1.0,.07)

# A new line cuts off the last one.
func cut_off(names:Array):
 for voice in voices:
  if voice.playing and voice.stream and names.any(func(n): return sample(n)==voice.stream): voice.stop()

# In the order of Powers.LIST. The recording: tools/audio/announcer_names.py
const NAMES:=["barricade","spread","orbital","armor","breaker","reinforce","overcharge","traps"]
var called:={}
func call_out():
 if called.is_empty() or clock<called.at: return
 play(called.name,2)
 duck=maxf(duck,8)
 called={}

func play(name:String,volume:=0.0,pitch:=1.0,wobble:=.0):
 if muted or still or not is_inside_tree(): return
 if clock-float(last_play.get(name,-10.0))<float(GAPS.get(name,.03)): return
 last_play[name]=clock
 var pick:AudioStreamPlayer=voices[0]
 for voice in voices:
  if not voice.playing:
   pick=voice
   break
  if voice.get_playback_position()>pick.get_playback_position(): pick=voice
 pick.stream=sample(name)
 pick.volume_db=volume+TRIM.get(name,0)
 pick.pitch_scale=maxf(.2,pitch+rng.randf_range(-wobble,wobble))
 pick.play()

func stand(name:String,tune):
 var player:=AudioStreamPlayer.new()
 player.bus=bus("Music")
 if tune:
  var known:=Tunes.row(name)
  tune.loop=true
  tune.loop_offset=known[2] if not known.is_empty() else 0.0
 player.stream=tune
 player.volume_db=-60
 add_child(player)
 players[name]=player

# What the game asks for: menu, battle, swarm, boss, overdrive, well or silence.
# His own pick stands in for it, one for the cabinet and one for the fights.
var part:=""
var picked:={"menu":"","game":""}
func wish(for_part:String)->String:
 if for_part=="menu": return picked.menu if picked.menu!="" else "menu"
 if for_part in ["battle","swarm","boss","rock"] or for_part in Tunes.BOSS_SONGS: return picked.game if picked.game!="" else for_part
 return for_part

func music(name:String):
 part=name
 var want:=wish(name)
 if want!="" and not players.has(want):
  # Until it is here the old track goes on.
  if lost.has(want): want=Tunes.INSTEAD.get(name,name)
  if not players.has(want):
   need(want)
   return
 if want==track: return
 var before:=track
 track=want
 if want=="" or players[want].playing and not Tunes.ROCK.has(want): return
 if Tunes.ROCK.has(want) and Tunes.ROCK.has(before) and players[before].playing:
  # The same song goes on where it is, only hotter or cooler.
  players[want].play(fposmod(players[before].get_playback_position()*Tunes.ROCK[before]/Tunes.ROCK[want],long_of(want)))
  players[want].volume_db=players[before].volume_db
 elif not players[want].playing:
  players[want].play()
  # After the silence the boss breaks in at full strength.
  if want in Tunes.BOSS_SONGS and before=="": players[want].volume_db=-9.0-duck-hush

func pick(place:String,id:String):
 picked[place]=id
 lost.clear()
 music(part)

func long_of(id:String)->float: return players[id].length if players[id] is WebTune else players[id].stream.get_length()

# The songs come from beside the game. On the web the page unpacks and plays them.
const WebTune:=preload("res://src/web_tune.gd")
var post
var landed
var unpacked
func on_page(id:String,long:float):
 if id=="room":
  if long>0: room=WebTune.new(post,id,long)
  return
 if long<=0:
  post.bring(id,landed) # this browser cannot: the engine plays it
  return
 asked.erase(id)
 players[id]=WebTune.new(post,id,long)
 music(part)

var asked:={}
var lost:={}
var at_hand:=[] # what the fight will want next
func need(id:String):
 if players.has(id) or asked.has(id) or lost.has(id): return
 asked[id]=true
 if post:
  var known:=Tunes.row(id)
  if post.can(): post.ready(id,known[2] if not known.is_empty() else 0.0,unpacked)
  else: post.bring(id,landed)
 else:
  var folder:=OS.get_environment("BELLE_MUSIC")
  var from:=(folder if folder!="" else ProjectSettings.globalize_path("res://music"))+"/"+id+".ogg"
  arrived.call_deferred(id,FileAccess.get_file_as_bytes(from) if FileAccess.file_exists(from) else PackedByteArray())

func arrived(id:String,bytes:PackedByteArray):
 asked.erase(id)
 var tune:AudioStreamOggVorbis=AudioStreamOggVorbis.load_from_buffer(bytes) if bytes.size()>4 and bytes[0]==0x4f else null
 if tune==null: lost[id]=true
 else: stand(id,tune)
 music(part)

# A track nobody wants any more makes room again: at once, or as soon as the fight
# does not need it any longer.
var resting:=[]
func wanted(id:String)->bool: return id==track or id in at_hand or id in picked.values()
func forget(id:String):
 if wanted(id):
  if not id in resting: resting.append(id)
  return
 resting.erase(id)
 if not players.has(id): return
 players[id].queue_free()
 players.erase(id)

var told_loud:=1.0
var still:=false # only in the speed test: nothing plays at all
func set_muted(value:bool):
 muted=value
 AudioServer.set_bus_mute(0,muted)

var strike:=[] # Nyx's hit that is still on its way: when, which, how loud
func _process(dt:float):
 clock+=dt
 call_out()
 if not strike.is_empty() and clock>=strike[0]:
  play(strike[1],strike[2],1.0,.07)
  strike=[]
 hum(dt)
 if ending>=0:
  # After the final boss the battle no longer ticks, so this keeps the time.
  var was:=ending
  ending+=dt
  for beat in [[.35,-8,1.1],[.62,-7,.95],[.85,-6,1.05],[1.03,-5,.9],[1.25,1,.62],[1.42,-3,.8]]:
   if was<beat[0] and ending>=beat[0]: play("boom",beat[1],beat[2])
  if was<1.55 and ending>=1.55: play("win",-1)
  if was<2.5 and ending>=2.5: hooray()
  if ending>3.4: ending=-1.0
 duck=move_toward(duck,0,dt*9)
 for name in players:
  if players[name].stream_paused!=still: players[name].stream_paused=still
 var gone:=[] # two can fall silent in the same frame
 for name in players:
  var player=players[name]
  if not player.playing: continue
  var level:=(-15.0 if part=="menu" else -14.0 if name=="overdrive" else -9.0)-duck-hush if name==track else -60.0
  player.pitch_scale=move_toward(player.pitch_scale,.34 if icy else 1.0,dt*(1.1 if icy else 2.4))
  if icy: level-=9
  player.volume_db=move_toward(player.volume_db,level,dt*(70 if level>player.volume_db else 45))
  if name!=track and player.volume_db<=-59:
   player.stop()
   gone.append(name)
 for name in gone: forget(name)
 for id in resting.duplicate():
  if not players.has(id): resting.erase(id)
  elif not wanted(id) and not players[id].playing: forget(id)
 if post:
  # The page plays the songs, so it hears of every change of the buses.
  var tunes_bus:=AudioServer.get_bus_index(bus("Music"))
  var loud:=0.0 if AudioServer.is_bus_mute(0) or AudioServer.is_bus_mute(tunes_bus) else db_to_linear(AudioServer.get_bus_volume_db(tunes_bus))
  if absf(loud-told_loud)>.002:
   told_loud=loud
   post.master(loud)

func reset(b):
 called={}
 seen={"shot":b.shot_number,"strike":b.last_strike,"left":0.0,"stage":b.stage,"boss":b.boss>0,"boost":0.0,"picked":b.picked_at,"orbital":b.orbital_at,"shells":0,"blast":-10.0,"runner":-10.0,"result":""}

# A muted phone still tells her what matters. Browsers without a motor ignore it.
var shaker
var buzzed:=-10.0
func buzz(pattern:Array,rank:=0.0):
 if not OS.has_feature("web") or clock-buzzed<.09+rank: return
 buzzed=clock
 if shaker==null: shaker=JavaScriptBridge.get_interface("belleBuzz")
 if shaker: shaker.play(",".join(pattern.map(func(n): return str(n))))

# Called once per simulated tick.
# Pickups in a row climb a ladder of notes, like a win building up on a slot
# machine. Every note is at home in the music: all tracks
# and all bells share F sharp minor.
const LADDER:=8
const ROW_FOR:=4.5 # seconds until the ladder starts again
var rung:=0
var rung_at:=-10.0
func climb(volume:=-5.0):
 rung=0 if clock-rung_at>ROW_FOR else mini(rung+1,LADDER-1)
 rung_at=clock
 play("step%d"%(rung+1),volume)

func listen(b):
 if seen.is_empty(): reset(b)
 seen.hero=b.hero
 if b.wounds>0: buzz([90,40,60])
 elif b.time==b.breach_at: buzz([22],.16)
 elif b.casualties>3: buzz([35])
 if b.special_on and b.special.serial!=seen.get("special",-1) or b.obstacle.born!=seen.get("obstacle",INF): buzz([16,50,16])
 if b.entering():
  if b.prologue>=b.WALK_IN+.12 and not seen.get("line",false):
   # Her line, on the beat of the pose.
   seen.line=true
   play(["vega_pick","nyx_pick"][b.hero],1)
  # Her boots on the empty bridge.
  var strides:=int(b.prologue/.36)
  if b.prologue<b.WALK_IN and strides!=int(seen.get("strides",-1)):
   seen.strides=strides
   play("step%d"%(1+strides%4),-9,.62)
 if b.armed_at==b.time and b.opened_as==b.Opening.BARE:
  # The weapon snaps into her hands.
  play("lock",0,1.15)
  play("powerup",-4)
  play("cheer_nyx" if b.hero==Battle.Hero.NYX else "cheer_vega",-3)
  buzz([18,30,40])
 if b.opened_as!=b.Opening.NONE and b.opening==b.Opening.NONE and not seen.get("come",false):
  # The peace is over.
  seen.come=true
  play("warning",-6,.82)
  play("drum",-6,.9)
 if b.shot_number!=seen.shot:
  seen.shot=b.shot_number
  if b.hero==Battle.Hero.NYX: play("nyx",-12,1.0,.05)
  else: play("vega",-11,1.0 if b.boost<=0 else .80,.07)
  if b.firing_squad>0: play("squad",-25+8*sqrt(minf(300,b.firing_squad)/300.0),1.0,.09)
  if b.hero==Battle.Hero.NYX:
   # Her beam strikes a moment after the shot, or the shot would swallow it.
   if b.impact_count>0: strike=[clock+.075,"nyx_hit%d"%rng.randi_range(1,3),-15.5+minf(4,b.impact_count*.35)]
   elif b.boss>0 and not b.is_down(): strike=[clock+.085,"clink" if b.warded and b.armored() else "nyx_boss",-15]
  elif b.impact_count>0: play("pop",-10+minf(5,b.impact_count*.4),1.0,.16)
  # Every round on something on the belt rings, higher as it gives way. A trap rings dull.
  var struck=b.belt.last_hit if b.belt else null
  if struck and struck.hit_at==b.time and struck.hp>0:
   play("clink",-12,.55 if struck.trap else .85+.6*(1-float(struck.hp)/struck.maximum),.02)
 if b.belt and b.fierce and b.gained>1 and b.belt.last_hit and b.belt.last_hit.effect>0 or b.gained>0 and b.belt and b.fierce and b.belt.last_hit and b.belt.last_hit.effect==-1:
  if b.belt.last_hit.effect==-1:
   play("double",-3)
   duck=maxf(duck,7)
   rung_at=clock
  else: climb()
  play("freed",-22+minf(6,b.gained*.2),1.0,.05)
 elif b.gained>0 and not (b.powers.count(5)>0 and b.gained==1 and b.fired_lane==1): climb(-6 if b.opened else -10)
 elif b.scored>0:
  # Only a big one gets the full chime, or a full squad never stops ringing.
  if b.scored>=500 or not b.fierce: play("gem",-7)
  climb(-10)
 elif b.bonus!="":
  play("heart" if "HP" in b.bonus else "gem",-4)
  rung_at=clock
 if b.obstacle.born!=seen.get("obstacle",INF):
  seen.obstacle=b.obstacle.born
  play("h_train" if b.obstacle.train else "h_laser",-3)
  play("warning",-6,.8)
 if b.obstacle_passed>=0 and b.time-b.obstacle_passed<.001: play("blip",-9,.9)
 if b.special and b.special_on:
  if b.special.serial!=seen.get("special",-1):
   seen.special=b.special.serial
   play("warning",-8,[.9,1.0,1.12][b.stage])
  artillery(b)
  if b.special_at!=seen.get("blow",-10.0) and b.special_at==b.time:
   seen.blow=b.special_at
   for part in {"missiles":[["d_blast",0,1.0]],"laser":[["d_beam",2,.92],["orbital",-5,.72],["boom",-3,.62]],"volley":[],"twins":[["d_beam",-3,1.35],["h_laser",-5,1.2]],"chop":[["d_blast",-1,.86],["h_laser",-6,1.25],["stomp",-3,.8]],"sweep":[["d_beam",-4,1.25],["h_laser",-4,.85]],"charge":[["stomp",1,.78],["d_blast",-3,.8],["boom",-5,.7]],"pound":[["stomp",-1,.85]],"plunge":[["stomp",3,.6],["boom",0,.6],["d_blast",-3,.8],["queen",-4,.7]],"rain":[["mortar_d",-5,.6],["pop",-2,.5],["pop",-6,.7]],"stings":[["d_beam",-2,1.6],["h_laser",-3,1.5]],"blades":[["drum",1,1.35],["h_laser",-4,.7],["d_beam",-7,1.9]],"blast":[["orbital",1,.7],["d_blast",-1,.7],["boom",-2,.7]],"ram":[["stomp",3,.62],["boom",1,.7],["d_blast",-3,.75]],"scythe":[["bars",-3,.7],["cannons",-12,1.7]],"acid":[["mortar_d",-7,.7]],"drones":[["boom",-5,1.4]],"saws":[["drum",-3,1.35]],"magnet":[["repulse",-4,.75]],"furnace":[["orbital",-5,.8]]}[b.special.kind]: play(part[0],part[1],part[2])
 if b.last_strike!=seen.strike:
  seen.strike=b.last_strike
  play(["cannons","queen","drum"][b.stage],-3 if b.wounds else -10)
  if b.wounds: play("boom",-5,.9)
 # A clear cue as each boss strike winds up.
 if b.strike_left>0 and (seen.left<=0 or b.strike_left>seen.left+.2): play("warning",-11,[.9,1.0,1.12][b.stage])
 if b.stage==2 and seen.left>Battle.ROLL_TIME and b.strike_left<=Battle.ROLL_TIME and b.strike_left>0: play("drum",-4)
 seen.left=b.strike_left
 second_round(b)
 shield_sounds(b)
 # The last boss comes out in silence and slow motion, only he is heard.
 if Tunes.looms(b) and seen.get("loomed",-10.0)!=b.boss_at:
  seen.loomed=b.boss_at
  play(Tunes.RISES[b.stage],3)
 if b.boss>0 and not seen.boss:
  if not Tunes.looms(b): play(["stomp","queen","stomp"][b.stage],0)
  duck=8
 seen.boss=b.boss>0
 if b.stage!=seen.stage:
  seen.stage=b.stage
  knocked_at=b.time
  play("od_start",-2,.8)
  duck=22
 if knocked_at>=0:
  # Chained blasts, the burst, then the fanfare as she turns around.
  var gone:float=b.time-knocked_at
  for beat in [[.35,-8,1.1],[.62,-7,.95],[.85,-6,1.05],[1.03,-5,.9],[1.25,1,.62],[1.42,-3,.8]]:
   if not preload("res://src/knockout.gd").filmed and gone>=beat[0] and knocked_at+beat[0]>heard: play("boom",beat[1],beat[2])
  if gone>=1.4 and knocked_at+1.4>heard and not (preload("res://src/knockout.gd").filmed and preload("res://src/knockout.gd").told): play("win",-1)
  var from:=.4 if preload("res://src/knockout.gd").filmed else 2.5
  if gone>=from and knocked_at+from>heard: hooray()
  heard=b.time
  if gone<2.4: duck=maxf(duck,16)
  if gone>3.4: knocked_at=-1.0
 if b.shop and b.stage>0: jackpot(b)
 if b.drops: core(b.cores,b.time)
 var full:bool=b.charge>=1
 if full and not seen.get("full",false) and b.fierce:
  play(["vega_ready","nyx_ready"][b.hero],1)
  play("gem",-6,.75)
  duck=maxf(duck,10)
 seen.full=full
 if b.boost>seen.boost+.01:
  if b.hero==Battle.Hero.NYX:
   if not b.fierce: play("repulse",-4)
  else:
   play("od_start",-3)
   duck=16
 if b.hero==Battle.Hero.VEGA and b.boost<=.5 and seen.boost>.5: play("od_end",-8)
 seen.boost=b.boost
 # The barricade: locks into the road, blinks at the end, collapses.
 var stands:bool=b.powers.wall>0
 if stands!=seen.get("wall",false):
  seen.wall=stands
  if b.result=="":
   play("wall_up" if stands else "wall_down",-2)
   if stands: seen.locks=b.time+.33
 # Its two halves lock in the middle.
 if b.time>=seen.get("locks",INF):
  seen.locks=INF
  if stands and b.result=="": play("lock",-1)
 if stands and b.powers.wall<.24*b.Powers.WALL_HP*b.powers.count(b.Powers.BARRICADE):
  var beat:=int(b.time*2.6)
  if beat!=seen.get("wall_beat",-1): play("core_blink",-9,.72)
  seen.wall_beat=beat
 if b.brew_at!=seen.get("brew",-10.0):
  seen.brew=b.brew_at
  if b.brew_at>0:
   play("well_charge",0)
   buzz([20,60,30,50,40,40,60])
   duck=7
 if b.well_at!=seen.get("well",-10.0):
  seen.well=b.well_at
  if b.well_at>0:
   play("well_shot",1)
   buzz([60,20,14,20,14])
   duck=10
 if b.well_open() and b.time-b.well_at>=b.WELL_LAND and seen.get("torn",-10.0)!=b.well_at:
  # It tears open.
  seen.torn=b.well_at
  play("well_in",1)
  play("boom",-2,.5)
  play("well_storm",-3)
  buzz([90,30,40,30,30])
  duck=12
 # It stays open longer than the first pull sounds, so it breathes in again.
 if b.well_open() and b.time-b.well_at>2.1 and seen.get("gulp",-10.0)!=b.well_at:
  seen.gulp=b.well_at
  play("well_in",1,.86)
  duck=8
 if b.blast_at!=seen.get("burst",-10.0):
  seen.burst=b.blast_at
  # The pull and the storm end with the blow, nothing of the hole hums on.
  cut_off(["well_in","well_storm"])
  play("well_out",2)
  play("boom",-2,.55)
  buzz([140])
  duck=14
 if b.picked_at!=seen.picked:
  seen.picked=b.picked_at
  play("gate",-7)
  play("double",-4)
  duck=13
  # The announcer says what she has won (Stephen, January 1, 204), a breath after the gate's own chime.
  if b.picked>=0 and b.picked<NAMES.size(): called={"name":"p_"+NAMES[b.picked],"at":clock+.22}
 if b.orbital_at!=seen.orbital:
  seen.orbital=b.orbital_at
  play("orbital",-2)
  duck=9
 if b.foes.shells.size()>seen.shells: play("mortar_d",-3,1.0,.05)
 seen.shells=b.foes.shells.size()
 # A runner sets out: three bells, lower for the left lane, higher for the right.
 for foe in b.foes.active:
  if foe.kind!=b.Foes.Kind.RUNNER or not b.fierce or foe.born<=seen.runner: continue
  seen.runner=foe.born
  play("runner",-5,1.0+(foe.x-270)/54.0*.122)
 for event in b.foes.blasts:
  if event.at<=seen.blast: continue
  seen.blast=event.at
  if event.kind==0: shell_lands(event.hurt and b.wounds>0)
  else: play("boom",-6 if event.hurt and b.wounds>0 else -16,1.0,.08)
  # Something on the belt that should have been left alone.
  if event.kind in [4,5] and event.hurt:
   play("trap",-3)
   rung_at=-10.0
 if b.wounds: play("hurt",-2)
 # She walked through a gate she cannot pay.
 if b.shop and b.missed_at==b.time:
  play("a_broke",2)
  duck=maxf(duck,8)
 if b.result!="" and seen.result=="":
  seen.result=b.result
  if b.result=="Bridge secured":
   play("od_start",-2,.8)
   ending=0.0
  else:
   play("boom",-3,.8)
   play("vega_fall",-1,1.0 if b.hero==Battle.Hero.VEGA else 1.12)
   play("heartbeat",-3)
 at_hand=Tunes.at_hand(b,picked.game!="")
 music(Tunes.fight(b,picked.game!=""))
 # One after the other, and not while the bridge is still being built.
 if asked.is_empty() and b.time>2:
  for id in at_hand:
   if not players.has(id) and not lost.has(id):
    need(id)
    break

# He goes down, the music sinks, and for a moment it is over. Then his eyes
# light up. One cue each: battle seconds after the fall, sound, volume, pitch.
const RISING:=[[0.0,"boom",-2,.8],[.12,"d_blast",-3,.9],[2.75,"stomp",0,.72],[2.85,"boom",-9,.6],[5.75,"lock",-6,.6],[6.0,"d_charge",-9,.7],[8.6,"h_laser",-6,.8],[9.3,"stomp",-4,.8],[10.6,"d_beam",-6,.8],[10.85,"dread_over",3,1.0],[13.9,"h_laser",-9,1.2]]
# The shield opens first and fast, then he gets up behind it and the sword grows.
const RISING_SHIELD:=[[0.0,"boom",-2,.8],[.12,"d_blast",-3,.9],[2.75,"stomp",0,.72],[2.85,"boom",-9,.6],[5.75,"lock",-6,.6],[6.0,"d_charge",-9,.7],[6.4,"well_charge",-4,1.5],[7.2,"d_blast",-6,1.4],[7.75,"wall_up",0,1.15],[9.3,"stomp",-4,.8],[10.0,"stomp",-2,.75],[10.6,"h_laser",-5,.8],[10.85,"dread_over",3,1.0]]
var hush:=0.0
# The shield: it rings under their fire, the spots tick while they close, every
# hit rings a step higher, and it goes down like a window.
func shield_sounds(b):
 if not b.warded or not b.swords() or b.dueling(): return
 var was:Dictionary=seen.get("ward",{"state":0,"cracks":0,"spot":-1,"late":false,"ticks":0,"up":false,"shot":0,"warn":false})
 var now:={"state":b.ward,"cracks":b.cracks+10*b.bout_round,"spot":b.open_spot(),"late":b.spot_missed>=0,"ticks":floori(b.spot_left()*5),"up":b.shield_held(),"shot":b.shot_number,"warn":b.special_on}
 seen.ward=now
 if now.state==b.Ward.SIGHTS and was.state!=now.state: play("freeze",-2,1.1)
 if was.state==b.Ward.SIGHTS and now.state==b.Ward.UP: play("lock",-4,1.2)
 if now.spot>=0 and was.spot!=now.spot: play("lock",-3,1.35)
 elif now.spot>=0 and now.ticks<was.ticks: play("tick",-5,1.0+.12*(5-now.ticks))
 if now.cracks>was.cracks:
  if b.shattering():
   play("d_blast",0,1.1)
   play("wall_down",1,1.35)
   play("jackpot",-7,1.1)
   duck=10
  else:
   play("cannons",-3,1.25)
   play("gem",-2,.8+.09*(b.cracks+2*b.bout_round))
 if now.late and not was.late:
  play("hurt",-3,.8)
  play("boom",-6,.9)
 if now.up and not was.up and was.state!=0 and was.state!=b.Ward.SIGHTS: play("wall_up",-3,1.15)
 if b.warding() and not b.aiming() and now.shot!=was.shot and now.shot%5==0: play("clink",-17,1.25+.05*(now.shot%4),.06)
func second_round(b):
 var gone:float=b.down_for()
 hush=(20.0 if not b.keen else 7.0) if gone>=0 and gone<b.DOWN_TIME-.1 else 0.0
 var before:float=seen.get("gone",-1.0)
 seen.gone=gone
 if gone<0 or before>gone: return
 for cue in RISING_SHIELD if b.warded else RISING:
  if before<cue[0] and gone>=cue[0]: play(cue[1],cue[2],cue[3])

# The world winds down with the music, and winds up again.
var icy:=false
var knocked_at:=-1.0
var heard:=0.0
func freeze():
 icy=true
 play("freeze",0)
func thaw():
 icy=false
 play("lock",-2,1.25)

# The troops cheer when a boss is down. It is the crowd from the end of his
# film, carried on, so the film runs into the game without a seam.
func hooray():
 play("cheering",-3)
 duck=10

func milestone(count:int,hero:=0):
 # She cheers as she leaves the ground.
 play("cheer_nyx" if hero==1 else "cheer_vega",1,1.0,.03)
 play("hundred",-3)
 duck=10
