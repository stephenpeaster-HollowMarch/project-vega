extends SceneTree
const Formation=preload("res://src/formation.gd")
const Battle = preload("res://src/battle.gd")

func _init():
 var args := OS.get_cmdline_user_args()
 if args.size()!=1:
  printerr("Pass a local playtest report after --")
  quit(2)
  return
 var record = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 if not record is Dictionary or record.get("build")!="breakwater-03":
  printerr("Expected a breakwater-03 recording")
  quit(2)
  return
 if not record.get("inputs") is String or not record.get("state") is Dictionary or record.get("tick")!=record.inputs.length():
  printerr("Invalid input tick count or state")
  quit(2)
  return
 for trace in ["aims","steering","taps"]:
  if record.state.has(trace) and not record.state[trace] is String:
   printerr("Invalid trace type")
   quit(2)
   return
 var b = Battle.new(Battle.Hero.NYX if record.hero=="NYX" else Battle.Hero.VEGA,record.state.has("conveyor"),record.state.get("smart_targets",false))
 b.legacy_aim=record.state.has("aims")
 if b.belt: b.belt.legacy_aim=b.legacy_aim
 b.last_stand_enabled=record.state.has("strike_left")
 b.engage_y=float(record.state.get("engage_y",0))
 if b.belt: b.set_assault(record.state.get("assault",false))
 if b.assault:
  b.stages=int(record.state.get("stages",1))
  b.set_level(int(record.state.get("level",1)))
  b.hazards=record.state.get("hazards",false)
  b.set_fierce(record.state.get("fierce",false))
  b.cheer_enabled=record.state.get("cheer_enabled",false)
 b.rails_enabled=record.state.has("rails")
 if b.hazards and record.state.has("practice_seed"): b.start_practice(int(record.state.practice_seed))
 var reach:=float(record.state.get("reach",Formation.OLD_REACH))
 var x := 270.0
 var formation:=Formation.new()
 var steering:=Marshalls.base64_to_raw(record.state.steering) if record.state.has("steering") else PackedByteArray()
 if record.state.has("steering") and steering.size()!=record.inputs.length()*2:
  printerr("Invalid steering trace")
  quit(2)
  return
 var offset:=0
 var taps:=Marshalls.base64_to_raw(record.state.taps) if record.state.has("taps") else PackedByteArray()
 if record.state.has("taps") and (not b.hazards or not record.state.has("steering") or record.state.has("aims") or taps.size()!=record.inputs.length()):
  printerr("Invalid tap trace")
  quit(2)
  return
 var aims:=Marshalls.base64_to_raw(record.state.aims) if record.state.has("aims") else PackedByteArray()
 if record.state.has("aims") and (not b.belt or not record.state.has("steering") or aims.size()!=record.inputs.length()):
  printerr("Invalid aim trace")
  quit(2)
  return
 for code in record.inputs.to_ascii_buffer():
  # One character per tick: lane, then skill, aim switch and orbital flags.
  var keys:int=code-48
  if keys<0 or keys>=24:
   printerr("Invalid input flags")
   quit(2)
   return
  b.lane=keys%3
  if (keys/3)&1: b.activate()
  if (keys/3)&2: b.set_manual(not b.manual)
  if (keys/3)&4: b.orbital()
  if b.hazards: b.stand_x=x
  if not taps.is_empty():
   b.goal_x=clampf(steering.decode_u16(offset),Formation.MIN_X,Formation.MAX_X)
   if taps[offset/2]>0:
    var index:=int(taps[offset/2])-1
    if index>=b.foes.active.size() or not b.hangs_back(b.foes.active[index]) or b.foes.active[index].y<Battle.MARK_FROM:
     printerr("Invalid tap target at tick ",offset/2)
     quit(2)
     return
    b.mark(index)
  if not aims.is_empty():
   var row:int=aims[offset/2]
   b.goal_x=clampf(steering.decode_u16(offset),Formation.MIN_X,Formation.MAX_X)
   b.aim_row=row*4.0 if row>0 else -1.0
   b.belt.prefer_y=clampf(row*4.0,300,560) if row>0 else 450.0
  b.tick(1.0/60)
  if not steering.is_empty():
   formation.goal=steering.decode_u16(offset)
   offset+=2
   x=formation.run(x,1.0/60)
  else: x=formation.bound(x,b.lane,1.0/60) if record.state.get("bound",false) else Formation.advance(x,b.lane,1.0/60,reach)
 var state={"rails":b.rails,"rail_lane":b.rail_lane,"rail_time":b.rail_time,"x":x,"seconds":b.time,"squad":b.recruits,"hp":b.health,"kills":b.kills,
  "enemies":b.alive(),"front":b.threats[b.head] if b.head<b.threats.size() else null,
  "boss_hp":b.boss,"boss_y":b.boss_y,"charge":b.charge,"boost":b.boost,
  "cache_hp":b.cache_hp,"cache_number":b.cache_number,"small_hp":b.small_hp,"result":b.result}
 if record.state.has("stage"): state.stage=b.stage
 if record.state.has("level"): state.level=b.level
 if b.belt: state.conveyor=b.belt.snapshot()
 if b.hazards:
  state.foes=b.foes.snapshot()
  state.manual=b.manual
  if record.state.has("powers"): state.powers=Array(b.powers.owned).map(func(value): return float(value))
  state.strikes=b.powers.strikes
  if record.state.has("score"): state.score=float(b.score())
  if record.state.has("ranks"): state.ranks=Array(b.ranks).map(func(value): return float(value))
  if record.state.has("banked"): state.banked=b.banked
  if record.state.has("wave_score"): state.wave_score=b.wave_score
  state.wall=b.powers.wall
 if b.last_stand_enabled: state.strike_left=b.strike_left
 if not b.rails_enabled:
  for key in ["rails","rail_lane","rail_time"]: state.erase(key)
 for k in state:
  var a=state[k]
  var expected=record.state[k]
  if a==expected: continue
  if a is float and expected is float and absf(a-expected)<0.001: continue
  printerr("Replay mismatch for ",k," at tick ",record.tick)
  quit(1)
  return
 print("Matched ",record.tick," ticks, ",state.enemies," enemies and ",state.squad," recruits.")
 quit()
