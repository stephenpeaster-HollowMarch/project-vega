extends CanvasLayer

# A short film over the running game. The battle clock stands still under it
# and starts again just before the end, so the fight goes on without a gap.
# A film that is not in the game is simply left out.
const Tall:=preload("res://src/tall.gd")
const Crt:=preload("res://src/crt.gd")
const TAIL:=1.1 # the battle runs again for this long under the last pictures
const EARLY:=.6 # a finger still fighting does not touch the film
const ASK:=2.6 # the first tap asks, a second one within this time skips
var films:=["res://assets/cut/dread_vega.ogv","res://assets/cut/dread_nyx.ogv"]
# What is heard, by the second of the film: name, volume, pitch.
var cues:=[[0.0,"d_charge",-8,.8],[1.9,"od_start",-8,1.0],[3.6,"d_beam",-3,.9],[3.7,"boom",-4,.8],[5.7,"dread_death",3,1.0],[7.3,"boom",0,.6],[7.5,"boom",-3,.8]]
var back:=ColorRect.new()
var reel:=VideoStreamPlayer.new()
var front:=Control.new()
var age:=-1.0
var length:=0.0
var asked:=-10.0
var flash:=0.0
var sound

func _init():
 layer=3
 visible=false
 back.color=Color.BLACK
 reel.expand=true
 for part in [back,reel,front]:
  part.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(part)
 front.draw.connect(paint)

func has(who:int)->bool: return ResourceLoader.exists(films[who])
func on()->bool: return age>=0
# The battle waits for the film, except under its last moments.
func holds()->bool: return on() and age<length-TAIL

func start(who:int):
 reel.stream=load(films[who])
 reel.play()
 length=reel.get_stream_length()
 if length<=0: length=10.0
 age=0
 asked=-10
 flash=1
 visible=true
 fit()

func fit():
 var all:=Vector2(540,960+2*Tall.spare)
 for part in [back,front]: part.size=all
 var picture:=reel.get_video_texture()
 var shape:=Vector2(9,16)
 if picture and picture.get_width()>0: shape=picture.get_size()
 # It fills the screen. What sticks out at the sides is cut.
 reel.size=shape*maxf(all.x/shape.x,all.y/shape.y)
 reel.position=(all-reel.size)*.5

func wait(value:bool):
 if not on(): return
 reel.paused=value
 visible=not value

func tap():
 if age<EARLY or not on(): return
 if age-asked<ASK: stop()
 else: asked=age

func stop():
 reel.stop()
 reel.stream=null
 age=-1
 flash=1

func advance(dt:float):
 if not on():
  if not visible: return
  # White, and through it back into the game.
  back.visible=false
  flash=maxf(0,flash-dt*2.4)
  if flash<=0:
   visible=false
   back.visible=true
  front.queue_redraw()
  return
 if reel.paused: return
 var was:=age
 age+=dt
 flash=maxf(0,flash-dt*6)
 fit()
 if sound:
  sound.duck=maxf(sound.duck,16)
  for cue in cues:
   if (was<cue[0] or was==0.0 and cue[0]==0.0) and age>=cue[0]: sound.play(cue[1],cue[2],cue[3])
 if age>=length or age>.5 and not reel.is_playing(): stop()
 front.queue_redraw()

func paint():
 if flash>0: front.draw_rect(Rect2(Vector2.ZERO,front.size),Color(1,1,1,flash))
 if not on(): return
 var since:=age-asked
 if since<ASK:
  var tint:=Color(1,1,1,1-smoothstep(ASK-.5,ASK,since))
  Crt.text(front,Vector2(272,front.size.y-86),"TAP AGAIN TO SKIP",24,Color(0,0,0,tint.a),1)
  Crt.text(front,Vector2(270,front.size.y-88),"TAP AGAIN TO SKIP",24,tint,1)
