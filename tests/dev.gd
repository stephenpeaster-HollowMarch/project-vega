extends SceneTree
const Game=preload("res://src/main.gd")
func _init(): call_deferred("run")

func play(g,ticks:int):
 for i in ticks:
  if g.b.result!="": return
  g.b.health=5
  g._physics_process(1.0/60)
  g.knock.hold=0

# As a phone sends it: the finger, and right after it the same tap as a mouse.
func press(g,at:Vector2):
 for down in [true,false]:
  var e:=InputEventScreenTouch.new()
  e.position=at
  e.pressed=down
  g._input(e)
  var twin:=InputEventMouseButton.new()
  twin.button_index=MOUSE_BUTTON_LEFT
  twin.device=InputEvent.DEVICE_ID_EMULATION
  twin.position=at
  twin.pressed=down
  g._input(twin)

const Crt:=preload("res://src/crt.gd")
func on_page(g,name:String): assert(g.dev.visible and g.dev.page==name,"on "+g.dev.page+" instead of "+name)

# Walks through every list with taps: nothing overlaps or leaves the screen,
# every way back leads to the list before, no returns to the same list, and yes
# does what the row says.
func every_list(g)->int:
 var tapped:=0
 var home:Array=g.dev.PAGES["home"][1]
 var lists:=[["home",[]]]
 for i in home.size(): if home[i][2].begins_with("page:"): lists.append([home[i][2].substr(5),[i]])
 for i in g.dev.PAGES["boss"][1].size(): lists.append([g.dev.PAGES["boss"][1][i][2].substr(5),[3+1,i]])
 assert(lists.size()==g.dev.PAGES.size(),"a list nobody can reach")
 for list in lists:
  for i in g.dev.PAGES[list[0]][1].size():
   var row:Array=g.dev.PAGES[list[0]][1][i]
   if row[2].begins_with("page:"): continue
   if g.dev.visible: g.dev_choice("close",0)
   if g.b.result!="" or not g.playing: g.begin_run()
   press(g,Vector2(478,30))
   on_page(g,"home")
   for step in list[1]: press(g,g.dev.cell(step).get_center())
   on_page(g,list[0])
   var last:float=0
   for k in g.dev.count():
    var box:Rect2=g.dev.cell(k)
    assert(box.position.y>=last-.01 and box.position.y>150 and box.end.y<=945 and box.size.y>=60,"%s %d %s"%[list[0],k,box])
    last=box.end.y
   for one in g.dev.rows(): assert(Crt.LEFT+g.dev.letters()*(1.25+.80*one[0].length())<=Crt.RIGHT+6,"cut off: "+one[0])
   if list[0]!="home":
    press(g,g.dev.back().get_center())
    on_page(g,g.dev.PARENT.get(list[0],"home"))
    press(g,g.dev.cell(list[1][-1]).get_center())
    on_page(g,list[0])
   if row[2] in ["close","comment"]: continue
   press(g,g.dev.cell(i).get_center())
   on_page(g,"sure")
   assert(g.dev.wanted==row)
   press(g,g.dev.cell(1).get_center())
   on_page(g,list[0])
   press(g,g.dev.cell(i).get_center())
   var foes:int=g.b.foes.active.size()
   var was:bool=g.dev.no_defeat
   press(g,g.dev.cell(0).get_center())
   tapped+=1
   if row[2]=="speed":
    assert(g.speed_test.on and not g.dev.visible)
    g.speed_test.finish(g)
    g.menu.hide()
    g.arcade.hide()
    g.select(g.selected)
    g.steer(Vector2(270,700),true)
    g.lesson.done=true
    continue
   on_page(g,"done")
   did(g,row,foes,was)
   press(g,g.dev.cell(1).get_center())
   on_page(g,list[0])
   press(g,g.dev.cell(i).get_center())
   press(g,g.dev.cell(0).get_center())
   press(g,g.dev.cell(0).get_center())
   assert(not g.dev.visible,"play now does not play")
   if row[2]=="unbeaten": assert(g.dev.no_defeat==was)
   if row[2]=="boss" or row[2] in ["move","hive","yard","sword","bare","film"]:
    play(g,240) # the last boss walks out slowly
    assert(g.b.boss>0 or g.b.result!="" or row[2]=="film","no boss after "+row[0])
 return tapped

func did(g,row:Array,foes:int,was:bool):
 var b=g.b
 match row[2]:
  "wave": assert(b.stage==row[3] and b.boss<=0)
  "boss": assert(b.stage==row[3] and b.boss_at>b.time and b.boss_at<b.time+3)
  "fill": assert(b.recruits==b.cap() and b.health==5 and b.charge==1)
  "invincible": assert(b.invincible==g.dev.invincible)
  "unbeaten": assert(g.dev.no_defeat!=was and b.unbeaten==g.dev.no_defeat)
  "fall": assert(b.health==0 and b.result=="Vega fell")
  "recruit": assert(b.hires and b.barracks.open(b) or b.time-b.cleared_at>b.rest_before()-1)
  "chest": assert(b.showy and b.ranks[-1]==row[3] and b.chest_age()>=0 and b.chest_age()<b.CHEST_LANDS)
  "move","hive","yard": assert(b.preview and b.only_move==row[3] and b.stage=={"move":0,"hive":1,"yard":2}[row[2]])
  "sword": assert(b.go_soon and b.stage==0)
  "bare": assert(b.bare_soon and b.stage==0)
  "film": assert(g.dev_finish and b.stage==0)
  "spawn":
   if row[3]==0: assert(g.dev_raiders>0 or b.boss>0)
   elif row[3] in [1,2]: assert(b.foes.active.size()==foes+1)
   elif row[3] in [3,4]: assert(b.obstacle.active(b.time) and b.obstacle.train==(row[3]==4))
   elif row[3]==12: assert(not b.powers.offers.is_empty())
   elif row[3]==18: assert(b.squadrons and b.stage==1 and b.squadron.due<b.time+1.1)
   elif row[3]>=13: assert(b.cores.lying)
   else:
    var found:=false
    for lane in [0,2]:
     for item in b.belt.tracks[lane]:
      if item.trap==(row[3] in [5,6]) and (row[3]!=6 or item.deadly) and (row[3]!=11 or item.gem) and (row[3]!=8 or item.effect==b.Conveyor.DOUBLE) and (row[3]!=9 or item.effect==b.Conveyor.HEAL) and (row[3]!=10 or item.effect==b.Conveyor.POWER) and item.y>120 and item.y<560: found=true
    assert(found,"nothing on the belts after "+row[0])

# Every button of the test menu does what it says, in every wave.
func run():
 var g=Game.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 g.menu.hide()
 for hero in 2:
  g.select(hero)
  g.steer(Vector2(270,700),true)
  g.lesson.done=true
  play(g,60)
  # The button opens it, and the battle stands still behind it.
  var time:float=g.b.time
  press(g,Vector2(478,30))
  assert(g.dev.visible)
  play(g,30)
  assert(g.b.time==time)
  g.dev_choice("close",0)
  print("Tapped ",every_list(g)," rows.")
  if g.dev.visible: g.dev_choice("close",0)
  g.select(hero)
  g.steer(Vector2(270,700),true)
  g.lesson.done=true
  for wave in 3:
   g.dev_choice("wave",wave)
   assert(g.b.stage==wave and g.b.boss<=0)
   play(g,90)
   assert(g.b.boss<=0 and g.b.threats.size()>0)
   for what in 13:
    var foes:int=g.b.foes.active.size()
    g.dev_choice("spawn",what)
    if what in [1,2]: assert(g.b.foes.active.size()==foes+1)
    if what in [3,4]: assert(g.b.obstacle.active(g.b.time) and g.b.obstacle.train==(what==4))
    play(g,70)
   g.dev_choice("boss",wave)
   play(g,240)
   assert(g.b.stage==wave and g.b.boss>0)
   g.b.charge=1
   g.b.activate()
   play(g,360)
   g.dev_choice("spawn",0)
   play(g,30)
 # Invincible: every kind of blow costs soldiers at most, never a heart.
 if g.b.invincible: g.dev_choice("invincible",0)
 g.b.health=2
 g.dev_choice("invincible",0)
 assert(g.b.invincible and g.b.health==5)
 g.b.recruits=30
 g.b.hurt(3,270)
 assert(g.b.recruits<30 and g.b.health==5)
 for i in 20:
  g.b.recruits=0
  g.b.wounds=0
  g.b.hurt(3,270)
  g.b.wounds=0
  g.b.wound()
  assert(g.b.health==5 and g.b.result=="")
 g.dev_choice("invincible",0)
 assert(not g.b.invincible)
 # No defeat: she loses soldiers and health, and the run goes on.
 g.dev_choice("unbeaten",0)
 g.b.recruits=0
 g.b.health=1
 for i in 5: g.b.hurt(3,270)
 assert(g.b.health==1 and g.b.result=="" and g.b.unbeaten and g.b.shielded)
 # Nothing touches her until she has a squad again, and nothing stops the clock.
 for i in 300:
  g.b.tick(1.0/60)
  assert(g.b.wounds==0 and g.b.health>=1)
 g.b.recruits=20
 g.b.tick(1.0/60)
 assert(not g.b.shielded)
 g.b.recruits=0
 g.dev_choice("unbeaten",0)
 g.b.hurt(3,270)
 assert(g.b.result=="Vega fell")
 print("Passed every spawn, wave, boss and fill button for both commanders.")
 quit()
