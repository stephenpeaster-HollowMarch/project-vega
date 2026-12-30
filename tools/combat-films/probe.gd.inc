extends Node2D

const Battle=preload("res://src/battle.gd")
var b=Battle.new(Battle.Hero.VEGA,true)
var formation=preload("res://src/formation.gd").new()
var gun=preload("res://src/gunfire.gd").new()
var stage
var last:int
var tick:=0
var rounds:=0

func frame():
 b.time+=1.0/30
 b.flash=maxf(0,b.flash-1.0/30)
 if tick%5==0: b.shoot()
 tick+=1
 formation.follow(270,b.recruits)
 stage.sync(b,270,formation)
 gun.capture(b,270,stage)
 gun.embers.tick(b.time)
 rounds+=gun.probe_rounds
 gun.probe_rounds=0
 await RenderingServer.frame_post_draw
 var now:=Time.get_ticks_usec()
 var gap:=now-last
 last=now
 return gap

func _ready():
 stage=load("res://stage/bridge.gd").new()
 add_child(stage)
 gun.embers=preload("res://src/embers.gd").new()
 add_child(gun.embers)
 stage.get_ready(0)
 b.drops=true
 b.fierce=true
 b.second_wind=true
 b.warded=true
 b.recruits=60
 b.boss_max=100000
 b.boss=b.boss_max
 b.time=b.boss_at+4
 b.boss_y=420
 for i in 20: formation.follow(270,b.recruits)
 var sword=stage.sword
 var keys:Array=sword.SHIELDED.duplicate()
 if JavaScriptBridge.eval("window.sheetOrder[0]===1"): keys.reverse()
 for i in 30: await frame()
 if sword.players.size()!=10 or rounds==0:
  print("BBFAIL warm ",sword.players.size()," ",rounds)
  return
 var gaps:=[]
 for i in 6: gaps.append(await frame())
 b.bout=Battle.Bout.SWORD
 b.down_at=b.time-20
 for key in keys:
  sword.probe_key=key
  var start:=Time.get_ticks_usec()
  var changes:=[]
  var player:VideoStreamPlayer=sword.players[key]
  rounds=0
  for i in 40:
   changes.append(await frame())
   if sword.shown==key and player.stream_position>.03 and sword.quad.visible and player.get_video_texture().get_width()>0 and sword.paint.get_shader_parameter("film")==player.get_video_texture(): break
  var ready:=last-start
  var pos:=player.stream_position
  if sword.shown!=key or pos<=.03 or changes.size()==40:
   print("BBFAIL film ",key)
   return
  var after:=[]
  for i in 6: after.append(await frame())
  print("BBROW ",JSON.stringify([key,gaps,changes,after,ready,pos,rounds,stage.allies.visible_instance_count]))
  gaps=after
 print("BBDONE")
