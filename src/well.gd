extends ColorRect

# Nyx's black hole over the finished world: it bends the picture around
# itself, stains it violet and leaves in a shock ring. This node sits under the
# interface, so numbers and buttons stay straight.
const Battle=preload("res://src/battle.gd")
const RADIUS:=78.0
const FED:=1.45 # how much wider it grows on what it swallows
const AFTER:=.85
var paint:=ShaderMaterial.new()

func _init():
 show_behind_parent=true
 position=Vector2(-80,-500)
 size=Vector2(700,1960)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 paint.shader=preload("res://src/well.gdshader")
 material=paint
 hide()

# How far the hole has opened, from 0 to 1.
static func opening(b)->float:
 if not b.well_open(): return 0.0
 return smoothstep(b.WELL_LAND*.5,b.WELL_LAND+.35,b.time-b.well_at)

func show_for(b,scene,muzzle:Vector2,playing:bool):
 var since:float=b.time-b.well_at
 var after:float=b.time-b.blast_at
 visible=playing and b.hero==Battle.Hero.NYX and (b.well_open() or after>=0 and after<AFTER)
 if not visible: return
 var home:Vector2=scene.enemy_screen(270,b.WELL_ROW)-Vector2(0,58)
 var at:=home
 var round:=0.0
 if b.well_open():
  var fly:=clampf(since/b.WELL_LAND,0,1)
  at=muzzle.lerp(home,fly*fly*(3-2*fly))-Vector2(0,70*sin(fly*PI))
  round=lerpf(9,RADIUS,smoothstep(b.WELL_LAND*.8,b.WELL_LAND+.4,since))
  round*=lerpf(1,FED,smoothstep(b.WELL_LAND+.4,b.WELL_BLAST-.3,since))
  # In the last moment it swallows itself.
  round*=1-.93*smoothstep(b.WELL_BLAST-.16,b.WELL_BLAST,since)
 paint.set_shader_parameter("center",at)
 paint.set_shader_parameter("radius",round)
 paint.set_shader_parameter("open",opening(b))
 paint.set_shader_parameter("blast",after if after>=0 and after<AFTER else -1.0)
 paint.set_shader_parameter("clock",b.time)
