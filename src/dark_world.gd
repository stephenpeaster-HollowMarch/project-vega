extends ColorRect

# Overdrive takes over the whole screen. This node sits between the 3D world
# and the interface, so numbers and buttons keep their colours.
const LAST:=.55 # seconds for daylight to come back
const TEMPO:=2.5 # beats per second of the overdrive track
var paint:=ShaderMaterial.new()
var strength:=0.0

func _init():
 show_behind_parent=true
 position=Vector2(-80,-500)
 size=Vector2(700,1960)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 paint.shader=preload("res://src/dark_world.gdshader")
 material=paint
 hide()

static func pulse(since:float)->float: return pow(1-fposmod(since*TEMPO,1.0),2.4)

# since: seconds in overdrive. left: seconds until it ends.
# goods: a box round every pickup. marks: the highest row with a floor mark.
func show_at(since:float,left:float,hero:Vector2,goods:=PackedVector4Array(),marks:=2000.0):
 strength=0.0 if left<=0 else minf(1,left/LAST)
 visible=strength>0
 if not visible: return
 paint.set_shader_parameter("hero",hero)
 var boxes:=goods.duplicate()
 boxes.resize(14)
 paint.set_shader_parameter("goods",boxes)
 paint.set_shader_parameter("goods_count",mini(14,goods.size()))
 paint.set_shader_parameter("marks_from",marks)
 paint.set_shader_parameter("reach",30+2300*since*since+900*since)
 paint.set_shader_parameter("power",strength*.97)
 paint.set_shader_parameter("beat",pulse(since))

# The slam of the name, drawn over the world. The storm draws the rest.
func draw_over(canvas,since:float,left:float,font:Font,text:="OVERDRIVE",tints:=[Color("3a1500"),Color("ff8a1f"),Color("fff4c8"),Color(1,.93,.7)],row:=330.0):
 if left<=0: return
 # The name lands with the shockwave.
 if since<1.15:
  var hit:=maxf(0,1-since/.22)
  if hit>0: canvas.draw_rect(preload("res://src/tall.gd").whole(),Color(tints[3],.85*tints[3].a*hit*hit))
  var out:=1-smoothstep(.85,1.15,since)
  var grow:=lerpf(2.6,1.0,smoothstep(0,.16,since))+.35*(1-out)
  var size_now:=int(78*grow)
  var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,78).x
  canvas.draw_set_transform(Vector2(270,row),-.05,Vector2.ONE*(size_now/78.0)*minf(1,500/wide))
  for step in [[26,Color(tints[0],out)],[14,Color(tints[1],out)]]: canvas.draw_string_outline(font,Vector2(-wide*.5,28),text,HORIZONTAL_ALIGNMENT_LEFT,-1,78,step[0],step[1])
  canvas.draw_string(font,Vector2(-wide*.5,28),text,HORIZONTAL_ALIGNMENT_LEFT,-1,78,Color(tints[2],out))
  canvas.draw_set_transform(Vector2.ZERO)
