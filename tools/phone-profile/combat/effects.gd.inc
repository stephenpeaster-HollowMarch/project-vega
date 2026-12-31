 battle=b
 b.drops=true
 b.cores.hits=[]
 for i in 10: b.cores.hits.append(Vector2(165+22*i,490-16*i))
 for kind in [b.cores.FIRE,b.cores.BOLT]:
  b.time+=2.0
  b.cores.arm=kind
  b.cores.armed_at=b.time-.55
  b.cores.hit_at=b.time-.05
  await sample("fire" if kind==b.cores.FIRE else "lightning")
 b.drops=false
 b.cores.clear()
 b.stage=1
 b.shop=true
 b.payout=true
 b.showy=true
 b.ranks.append(0)
 b.wave_score=123456
 b.banked=b.wave_score
 b.cleared_at=b.time
 b.time=b.cleared_at+5.5
 await sample("score")
 b.time=b.cleared_at+6.2
 await sample("coins")
 b.time=b.cleared_at+9.7
 await sample("flood")
 b.coins=160
 b.time=b.cleared_at+b.rest()+2.0
 b.new_row()
 await sample("gates")
 print("BBDONE")

var battle
var reactions=preload("res://src/reactions.gd").new()
var arms=preload("res://src/arms.gd").new()
var drawn:=false

func _draw():
 if battle and battle.drops:
  JavaScriptBridge.eval("window.posePhase('arms')")
  arms.draw(self,battle,stage,270,stage.BLASTS)
  JavaScriptBridge.eval("window.posePhase('render')")
  drawn=true

func sample(label:String):
 for rep in 2:
  battle.time+=1.0/60
  drawn=false
  JavaScriptBridge.eval("window.beforePose()")
  stage.sync(battle,270,formation)
  JavaScriptBridge.eval("window.posePhase('render')")
  queue_redraw()
  await RenderingServer.frame_post_draw
  var ok:=false
  match label:
   "fire": ok=drawn and stage.jet.burning()
   "lightning": ok=drawn and battle.cores.hits.size()==10 and battle.time-battle.cores.hit_at<.12
   "score": ok=stage.coins.written!=""
   "coins","flood": ok=stage.coins.nodes[0].visible and stage.coins.mesh.visible_instance_count==820
   "gates": ok=stage.gates[0].visible and stage.gates[1].visible and stage.gates[2].visible
  if not ok:
   print("BBFAIL ",label)
   return
  JavaScriptBridge.eval("window.afterPose(undefined,undefined,undefined,'%s')"%label)
