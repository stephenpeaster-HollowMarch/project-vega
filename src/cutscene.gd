extends CanvasLayer

# A short film over the running game. The battle clock stands still under it
# and starts again just before the end, so the fight goes on without a gap.
# On the web the browser plays the film itself: our own video player is too
# slow for small phones. A film that is missing or late is simply left out.
const Tall:=preload("res://src/tall.gd")
const Crt:=preload("res://src/crt.gd")
const Knockout:=preload("res://src/knockout.gd")
const TAIL:=1.1 # the battle runs again for this long under the last pictures
const EARLY:=.6 # a finger still fighting does not touch the film
const ASK:=2.6 # the first tap asks, a second one within this time skips
const NAMES:=["dread_vega","dread_nyx"]
var films:=["res://assets/cut/dread_vega.ogv","res://assets/cut/dread_nyx.ogv"]
# What the game adds to each film's own sound: second, name, volume, pitch.
var cues:=[
 [[3.72,"dread_death",2,1.0],[8.4,"boom",-4,.8],[17.9,"boom",-3,.65],[18.3,"win",-2,1.0]],
 [[5.8,"dread_death",2,1.0],[7.85,"boom",-4,.7],[7.95,"win",-2,1.0]]]
const TOLD:=[20.4,9.3] # by now the film has shown who was defeated
var playing:=0
var back:=ColorRect.new()
var reel:=VideoStreamPlayer.new()
var front:=Control.new()
var age:=-1.0
var length:=0.0
var asked:=-10.0
var flash:=0.0
var held:=false
var sound
var page # the browser's player
var on_page:=false

func _init():
 layer=3
 visible=false
 back.color=Color.BLACK
 reel.expand=true
 for part in [back,reel,front]:
  part.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(part)
 front.draw.connect(paint)
 if OS.has_feature("web"): page=JavaScriptBridge.get_interface("belleFilm")

func has(who:int)->bool:
 if page: return bool(page.ready(NAMES[who]))
 return ResourceLoader.exists(films[who])
# Fetch it while the fight is still on.
func fetch(who:int):
 if page: page.load(NAMES[who])
func on()->bool: return age>=0
# The battle waits for the film, except under its last moments.
func holds()->bool: return on() and age<length-TAIL

func start(who:int):
 playing=who
 on_page=page!=null
 if on_page:
  # The film has music and effects in one track: it follows the middle of both sliders.
  var middle:float=(sound.music_level+sound.effect_level)*.5 if sound else 1.0
  page.play(NAMES[who],bool(sound and sound.muted) or middle<=.001,pow(middle,1.7))
  length=float(page.long())
 else:
  reel.stream=load(films[who])
  reel.play()
  length=reel.get_stream_length()
 if length<=0: length=10.0
 age=0
 asked=-10
 flash=1
 held=false
 visible=true
 back.visible=true
 get_viewport().disable_3d=true
 fit()

func fit():
 var all:=Vector2(540,960+2*Tall.spare)
 for part in [back,front]: part.size=all
 if on_page: return
 var picture:=reel.get_video_texture()
 var shape:=Vector2(9,16)
 if picture and picture.get_width()>0: shape=picture.get_size()
 # It fills the screen. What sticks out at the sides is cut.
 reel.size=shape*maxf(all.x/shape.x,all.y/shape.y)
 reel.position=(all-reel.size)*.5

func wait(value:bool):
 if not on() or held==value: return
 held=value
 if on_page: page.hold(value)
 else: reel.paused=value
 if on_page: RenderingServer.render_loop_enabled=true # the pause menu must show
 visible=not value

func tap():
 if age<EARLY or not on(): return
 if age-asked<ASK: stop()
 else:
  asked=age
  if on_page: page.ask()

func stop():
 if on_page: RenderingServer.render_loop_enabled=true
 Knockout.told=age>TOLD[playing]
 if on_page: page.stop()
 else:
  reel.stop()
  reel.stream=null
 age=-1
 flash=1
 get_viewport().disable_3d=false

func advance(dt:float):
 if not on():
  if not visible: return
  # White, and through it back into the game.
  back.visible=false
  flash=maxf(0,flash-dt*2.4)
  if flash<=0: visible=false
  front.queue_redraw()
  return
 if held: return
 # Drawing the hidden game would only steal time from the film.
 if on_page and age>.4: RenderingServer.render_loop_enabled=false
 var was:=age
 age=maxf(age,float(page.time())) if on_page else age+dt
 flash=maxf(0,flash-dt*6)
 fit()
 if sound:
  # The song of the boss goes on under the film (Stephen, December 31, 171). Nobody speaks
  # in the films themselves; for his last roar it steps back.
  sound.duck=maxf(sound.duck,14 if absf(age-cues[playing][0][0]-.9)<1.1 else 6)
  for cue in cues[playing]: if was<cue[0] and age>=cue[0]: sound.play(cue[1],cue[2],cue[3])
 var over:bool=bool(page.done()) if on_page else age>.5 and not reel.is_playing()
 if age>=length or over: stop()
 front.queue_redraw()

func paint():
 if flash>0: front.draw_rect(Rect2(Vector2.ZERO,front.size),Color(1,1,1,flash))
 if not on() or on_page: return
 var since:=age-asked
 if since<ASK:
  var tint:=Color(1,1,1,1-smoothstep(ASK-.5,ASK,since))
  Crt.text(front,Vector2(272,front.size.y-86),"TAP AGAIN TO SKIP",24,Color(0,0,0,tint.a),1)
  Crt.text(front,Vector2(270,front.size.y-88),"TAP AGAIN TO SKIP",24,tint,1)
