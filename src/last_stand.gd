extends CanvasLayer

# The end of a losing run. She sinks to her knees while the colour drains out
# of the world, a heartbeat slows, and she falls.
const TIME:=5.6
const NAME_AT:=3.9
var veil:=ColorRect.new()
var words:=Control.new()
var paint:=ShaderMaterial.new()
var age:=-1.0
var title:=""
var font:Font

func _init():
 layer=3
 paint.shader=preload("res://src/last_stand.gdshader")
 veil.material=paint
 veil.set_anchors_preset(Control.PRESET_FULL_RECT)
 veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
 words.set_anchors_preset(Control.PRESET_FULL_RECT)
 words.mouse_filter=Control.MOUSE_FILTER_IGNORE
 words.draw.connect(write)
 add_child(veil)
 add_child(words)
 hide()

# at: seconds since the fall, negative when there is none.
func show_at(at:float,who:String,spot:Vector2):
 age=at
 visible=at>=0
 if at<0: return
 title=who+" IS DOWN"
 var view:=get_viewport()
 var whole:=Vector2(view.get_visible_rect().size)
 # The road keeps its shape in any window, so find where it sits.
 var stretch:=view.get_final_transform()
 var glass:=Vector2((view as Window).size) if view is Window else whole
 var corner:=stretch*Vector2(0,preload("res://src/tall.gd").spare)/glass
 var far:=stretch*Vector2(540,960+preload("res://src/tall.gd").spare)/glass
 paint.set_shader_parameter("frame",Vector4(corner.x,corner.y,far.x-corner.x,far.y-corner.y))
 paint.set_shader_parameter("focus",Vector2(clampf(spot.x/540,.2,.8),(spot.y-62)/960))
 paint.set_shader_parameter("drain",smoothstep(0,1.1,at))
 paint.set_shader_parameter("zoom",1+.95*smoothstep(0,3.4,at))
 var beat:=fposmod(at*1.15,1.0)
 paint.set_shader_parameter("pulse",(.30+.70*maxf(0,1-beat*3))*(1-.55*smoothstep(2.6,4.2,at)))
 words.queue_redraw()

func write():
 if age<0 or font==null: return
 # Cinema bars close in.
 var bar:=70*smoothstep(0,.5,age)
 var more:float=preload("res://src/tall.gd").spare
 words.draw_rect(Rect2(0,-more,540,bar+more*minf(1,age*2)),Color.BLACK)
 words.draw_rect(Rect2(0,960-bar+more*(1-minf(1,age*2)),540,bar+more),Color.BLACK)
 var fade:=smoothstep(NAME_AT,NAME_AT+.7,age)
 if fade<=0: return
 var size:=int(lerpf(56,50,fade))
 var wide:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var base:=Vector2(270-wide*.5,372)
 words.draw_string_outline(font,base,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,14,Color("3c0008",fade))
 words.draw_string(font,base,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("f3ebe8",fade))
 for edge in [306,398]: words.draw_rect(Rect2(270-210*fade,edge,420*fade,2),Color("ff3b46",fade*.8))
