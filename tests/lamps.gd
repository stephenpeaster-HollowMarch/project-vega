extends SceneTree

# Every effect lights the world in its own colour, never more than eight
# lights at once, and none of it touches the rules of the fight.
const Game:=preload("res://src/main.gd")
func _init(): call_deferred("run")
func run():
 var g=Game.new()
 g.save_records=false
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 g.menu.hide()
 g.select(0)
 g.dev_choice("wave",1)
 var b=g.b
 var s=g.battlefield
 for i in 120: b.tick(1.0/60)
 var before:=[b.kills,b.recruits,b.threats.size()]
 var look:=func()->Array:
  s.sync(b,g.x,g.formation)
  assert(s.siege.tints.size()*2==s.siege.fires.size() and s.siege.tints.size()<=s.siege.FIRES)
  return Array(s.siege.tints)
 b.cores.clear()
 assert(look.call().is_empty())
 # Each core shines in its own colour while it lies there.
 for kind in 3:
  b.cores.drop(b,kind,250,300)
  b.cores.dropped_at=b.time-2
  var tint:Color=s.lamps.CORES[kind]
  assert(look.call().has(Vector3(tint.r,tint.g,tint.b)))
 b.cores.clear()
 # Twenty blasts at once still make eight lights, and the road has room.
 for i in 20: b.foes.burst(i%4,120+15*i,300+10*i,b.time-.05,false)
 assert(look.call().size()==s.siege.FIRES)
 b.foes.blasts.clear()
 b.orbital_at=b.time-b.ORBITAL_TIME-.05
 assert(look.call()[0].z>.8)
 b.orbital_at=-10
 b.result="Vega fell"
 assert(look.call().is_empty())
 assert(before==[b.kills,b.recruits,b.threats.size()])
 print("Lamps passed")
 quit()
