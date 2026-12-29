extends SceneTree

# The later armies: every wave has its crowd, its tank and its sprinter, and
# how they look never touches the fight. Needs the staged project.
const Game:=preload("res://src/main.gd")
func _init(): call_deferred("run")
func fight(stage:int,drawn:bool)->String:
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 g.lesson.done=true
 g.menu.hide()
 g.select(0)
 g.dev_choice("wave",stage)
 for i in 3: g.battlefield.sync(g.b,g.x,g.formation)
 var kinds:={}
 for i in 360:
  g.b.health=5
  # Called in by hand on a fixed lane, once the wave has begun.
  if i==60:
   g.b.dev_foes=true
   g.b.foes.enlist(0,g.b.time,4000)
   g.b.foes.enlist(1,g.b.time,4000,115.0,1)
  g._physics_process(1.0/60)
  if drawn and i%2==0: g.battlefield.sync(g.b,g.x,g.formation)
  for foe in g.b.foes.active: kinds[foe.kind]=true
  if drawn and stage>0 and i%2==0:
   var troops=g.battlefield.troops
   assert(troops.dressed==stage)
   assert(troops.batch.visible_instance_count==mini(g.b.foes.active.size(),troops.MOST))
   assert(troops.shades.visible_instance_count==troops.batch.visible_instance_count)
   for foe in g.b.foes.active:
    assert(g.battlefield.foe_height(foe,true)>g.battlefield.foe_height(foe,false))
 assert(kinds.size()==2)
 if drawn:
  var sheet:Texture2D=g.battlefield.march.get_shader_parameter("sheet")
  assert(sheet and sheet.get_width()==1536 and sheet.get_height()==256)
  if stage==0: assert(g.battlefield.troops.batch.visible_instance_count==0)
 var end:String="%d %.4f %s"%[g.b.alive(),g.b.time,g.b.foes.snapshot()]
 g.queue_free()
 return end
func run():
 for stage in 3: assert(fight(stage,true)==fight(stage,false))
 print("Armies passed: three crowds, tanks and sprinters, the fight is the same with and without them.")
 quit()
