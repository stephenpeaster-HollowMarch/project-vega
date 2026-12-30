extends ColorRect

# Nyx's black hole over the finished world: it bends the picture around
# itself, stains it violet and leaves in a shock ring. This node sits under the
# interface, so numbers and buttons stay straight.
const Battle=preload("res://src/battle.gd")
const RADIUS:=112.0
const FED:=1.42 # how much wider it grows on what it swallows
const AFTER:=.85
var paint:=ShaderMaterial.new()
var bolts=preload("res://src/bolts.gd").new()
var centre:=Vector2.ZERO
var wide:=0.0
var left_out:=false # only in the speed test
var no_bolts:=false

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
 return smoothstep(b.WELL_LAND,b.WELL_LAND+.35,b.time-b.well_at)

func show_for(b,scene,muzzle:Vector2,playing:bool,goods:={},marks:=2000.0,her:=Vector2(270,620)):
 var since:float=b.time-b.well_at
 var after:float=b.time-b.blast_at
 visible=playing and b.hero==Battle.Hero.NYX and (b.brewing() or b.well_open() or after>=0 and after<AFTER)
 if not visible:
  bolts.hide()
  return
 var home:Vector2=scene.enemy_screen(270,b.WELL_ROW)-Vector2(0,58)
 var at:=home
 var round:=0.0
 if b.well_open():
  var fly:=clampf(since/b.WELL_LAND,0,1)
  # It leaves her cannon fast and slows down into its place.
  at=muzzle.lerp(home,1-pow(1-fly,1.7))-Vector2(0,24*sin(fly*PI))
  round=lerpf(12,RADIUS,smoothstep(b.WELL_LAND*.96,b.WELL_LAND+.42,since))
  round*=lerpf(1,FED,smoothstep(b.WELL_LAND+.4,b.WELL_BLAST-.3,since))
  # In the last moment it swallows itself.
  round*=1-.93*smoothstep(b.WELL_BLAST-.16,b.WELL_BLAST,since)
 elif b.brewing():
  # Power streams into her cannon: a small hole grows in front of the muzzle,
  # trembling harder and harder.
  var full:float=(b.time-b.brew_at)/b.WELL_BREW
  at=muzzle+Vector2(sin(b.time*67),cos(b.time*83))*2.2*full*full
  round=(3+15*full*full)*(1+.10*sin(b.time*(18+26*full)))
 # The violet runs out over the world from the hole, like Overdrive's ring.
 var ran:=maxf(0,since-b.WELL_LAND) if b.well_open() else 9.0
 paint.set_shader_parameter("spread",20+2300*ran*ran+900*ran)
 paint.set_shader_parameter("beat",pow(1-fposmod(ran*2.2,1.0),2.4))
 for key in goods: paint.set_shader_parameter(key,goods[key])
 paint.set_shader_parameter("marks_from",marks)
 paint.set_shader_parameter("her",her)
 centre=at
 wide=round
 bolts.show_at(b,muzzle,at,round)
 paint.set_shader_parameter("center",at)
 paint.set_shader_parameter("radius",round)
 paint.set_shader_parameter("open",opening(b))
 paint.set_shader_parameter("blast",after if after>=0 and after<AFTER else -1.0)
 paint.set_shader_parameter("clock",b.time)
 if no_bolts: bolts.hide()
 if left_out: hide()
