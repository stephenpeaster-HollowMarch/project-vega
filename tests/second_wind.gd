extends SceneTree
const Battle=preload("res://src/battle.gd")
const Cycle=preload("res://src/attack_cycle.gd")
# The Dreadnought goes down, everything is quiet, and he comes back with a sword.
var swift:=OS.get_environment("SWIFT")=="1"
func _init():
 for level in 3:
  var b:=Battle.new(0,true)
  b.swift=swift
  b.second_wind=true
  b.set_level(level)
  b.opening=Battle.Opening.NONE
  b.time=b.boss_at-.05
  b.belt.advance(b.time,120)
  b.recruits=120
  b.health=3
  for i in 90:
   b.recruits=120
   if b.boss<=0: b.tick(1.0/60)
  assert(b.boss>0 and b.bout==Battle.Bout.GUNS)
  for i in 240:
   b.health=5
   b.recruits=120
   b.tick(1.0/60)
  assert(b.result=="",b.result)
  var first:float=b.boss_max
  b.boss=1
  var guard:=0
  while b.bout==Battle.Bout.GUNS and guard<1200:
   b.health=5; b.recruits=120; b.tick(1.0/60); guard+=1
  assert(b.is_down(),"he never went down")
  assert(b.result=="" and b.stage==0)
  var from:float=b.time
  b.health=3
  var troops:int=b.recruits
  guard=0
  while b.is_down() and guard<900:
   guard+=1
   b.tick(1.0/60)
   if not b.is_down(): break
   assert(b.boss==1 and not b.has_target() and not b.special_on)
   assert(b.alive()==0 and b.foes.active.is_empty() and b.casualties==0)
   for lane in [0,2]:
    for item in b.belt.tracks[lane]: assert(item.hp==0,"a pickup during the silence")
  print(level,' down for ',b.time-from,' troops ',troops,' -> ',b.recruits,' swords ',b.swords(),' max ',b.boss_max/first,' boss ',b.boss/b.boss_max)
  assert(absf(b.time-from-Battle.DOWN_TIME)<.05 and b.recruits==troops)
  assert(b.swords() and is_equal_approx(b.boss_max,first*Battle.SWORD_HP) and b.boss>b.boss_max*.95)
  # Relief: a repair is on its way, and nothing hurts while he roars.
  var repairs:=0
  var kinds:={}
  var hits:={}
  var goods:=0
  var roar:float=b.time
  var wounds:=0
  while b.swords() and b.time<roar+42 and b.result=="":
   b.boss=b.boss_max
   b.recruits=120
   b.health=3
   # She only steps aside when the road is marked.
   if b.special_on and b.special.phase==Cycle.Phase.WARNING and b.special.warning()>.35:
    var way:Vector2=b.special.refuge(Vector2(b.stand(),b.stand_y))
    b.stand_x=move_toward(b.stand(),way.x,520.0/60)
    b.stand_y=move_toward(b.stand_y,way.y,200.0/60)
   b.tick(1.0/60)
   if b.time<roar+8:
    var seen:=0
    for item in b.belt.tracks[2]:
     if item.effect==b.Conveyor.HEAL and item.hp>0: repairs=1
     if item.hp>0: seen+=1
     if item.hp>0 and item.y<200: assert(not item.trap)
    goods=maxi(goods,seen)
   if b.time<roar+Battle.ROAR_TIME-.1: assert(not b.special_on)
   if b.special_on: kinds[b.special.kind]=true
   if b.wounds: hits[b.special.kind]=hits.get(b.special.kind,0)+1; wounds+=1
  assert(repairs==1 and goods>=4,"no relief %d %d"%[repairs,goods])
  assert(kinds.has("chop") and kinds.has("sweep") and kinds.has("charge"),str(kinds))
  assert(wounds==0,"the way out does not work: "+str(hits))
  # Standing still is punished.
  var struck:=0
  b.stand_x=270.0
  b.stand_y=731.0
  var till:float=b.time+20
  while b.time<till and b.result=="":
   b.boss=b.boss_max; b.recruits=120; b.health=5; b.tick(1.0/60); struck+=b.wounds
  assert(struck>=3,"standing still is safe")
  # And then he really is beaten.
  b.boss=1
  guard=0
  while b.stage==0 and b.result=="" and guard<1500:
   b.health=5; b.recruits=120; b.boss=minf(b.boss,1); b.tick(1.0/60); guard+=1
  assert(b.stage==1 and b.bout==Battle.Bout.GUNS)
  print("second wind level ",level," ok, struck ",struck)
 # Without the flag nothing changes.
 var old:=Battle.new(0,true)
 assert(not old.second_wind)
 print("Second wind checks passed."); quit()
