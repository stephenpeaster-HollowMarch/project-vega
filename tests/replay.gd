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
 var b = Battle.new(Battle.Hero.NYX if record.hero=="NYX" else Battle.Hero.VEGA,record.state.has("conveyor"),record.state.get("smart_targets",false))
 b.last_stand_enabled=record.state.has("strike_left")
 b.engage_y=float(record.state.get("engage_y",0))
 if b.belt: b.set_assault(record.state.get("assault",false))
 if b.assault:
  b.stages=int(record.state.get("stages",1))
  b.set_level(int(record.state.get("first_level",record.state.get("level",1))))
  b.hazards=record.state.get("hazards",false)
  b.set_fierce(record.state.get("fierce",false))
  b.second_wind=record.state.get("second_wind",false)
  b.hive=record.state.get("hive",false)
  b.yard=record.state.get("yard",false)
  b.shop=record.state.get("shop",false)
  b.guns=record.state.get("guns",false)
  b.drops=record.state.get("drops",false)
  b.fair=record.state.get("fair",false)
  b.bites=record.state.get("bites",false)
  b.swift=record.state.get("swift",false)
  b.payout=record.state.get("payout",false)
  b.brews=record.state.get("brews",false)
  b.wears=record.state.get("wears",false)
  b.rally=record.state.get("rally",false)
  b.walks_in=record.state.get("walks_in",false)
  b.warded=record.state.get("warded",false)
  b.elites=record.state.get("elites",false)
  b.showy=record.state.get("showy",false)
  b.keen=record.state.get("keen",false)
  b.solid=record.state.get("solid",false)
  b.straight=record.state.get("straight",false)
  b.patient=record.state.get("patient",false)
  b.sparing=record.state.get("sparing",false)
  b.orderly=record.state.get("orderly",false)
  b.punctual=record.state.get("punctual",false)
  b.fairer=record.state.get("fairer",false)
  b.taps_boss=record.state.get("taps_boss",false)
  b.slow=record.state.get("slow",false)
  b.late_gates=record.state.get("late_gates",false)
  b.one_ward=record.state.get("one_ward",false)
  b.grabs=record.state.get("grabs",false)
  b.duels=record.state.get("duels",false)
  b.squadrons=record.state.get("squadrons",false)
  b.hires=record.state.get("hires",false)
  b.step_back=record.state.get("step_back",false)
  b.mild=record.state.get("mild",false)
  b.unbeaten=record.state.get("unbeaten",false)
  b.invincible=record.state.get("invincible",false)
  if int(record.state.get("opening",0))>0: b.open_run(int(record.state.opening)==1)
 b.rails_enabled=record.state.has("rails")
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
 var rows:=Marshalls.base64_to_raw(record.state.rows) if record.state.has("rows") else PackedByteArray()
 var aims:=Marshalls.base64_to_raw(record.state.aims) if record.state.has("aims") else PackedByteArray()
 var changes:Array=record.state.get("level_changes",[])
 var continues:Array=record.state.get("continues",[])
 var ticks:=0
 for code in record.inputs.to_ascii_buffer():
  for change in changes: if int(change[0])==ticks: b.change_level(int(change[1]))
  for at in continues: if int(at)==ticks: b.get_up()
  ticks+=1
  # One character per tick: lane, then skill, aim switch and orbital flags.
  var keys:int=code-48
  b.lane=keys%3
  if (keys/3)&1: b.activate()
  if (keys/3)&2: b.set_manual(not b.manual)
  if (keys/3)&4: b.orbital()
  if b.hazards: b.stand_x=x
  if not rows.is_empty(): b.stand_y=formation.row
  if not taps.is_empty():
   b.goal_x=clampf(steering.decode_u16(offset),Formation.MIN_X,Formation.MAX_X)
   if taps[offset/2]>0: b.mark(taps[offset/2]-1)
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
   if not rows.is_empty():
    formation.goal_row=600.0+rows[offset/2-1]
    formation.step(1.0/60,b.nearest_row())
    formation.row=b.pulled(formation.row)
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
