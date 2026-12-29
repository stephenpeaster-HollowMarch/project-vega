extends CanvasLayer

# Sits above the game while a lesson stops time: one full-screen grade, and a
# canvas for the words so they keep their colour.
var veil:=ColorRect.new()
var words:=Control.new()
var paint:=ShaderMaterial.new()
var write:Callable

func _init():
 layer=2
 paint.shader=preload("res://src/freeze_view.gdshader")
 veil.material=paint
 for part in [veil,words]:
  part.set_anchors_preset(Control.PRESET_FULL_RECT)
  part.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(part)
 words.draw.connect(func(): if write.is_valid(): write.call(words))
 hide()

func show_at(power:float,spot:Vector2,seconds:float):
 visible=power>0
 if not visible: return
 var view:=get_viewport()
 var stretch:=view.get_final_transform()
 var glass:=Vector2((view as Window).size) if view is Window else Vector2(view.get_visible_rect().size)
 var corner:=stretch*Vector2(0,preload("res://src/tall.gd").spare)/glass
 var far:=stretch*Vector2(540,960+preload("res://src/tall.gd").spare)/glass
 paint.set_shader_parameter("frame",Vector4(corner.x,corner.y,far.x-corner.x,far.y-corner.y))
 paint.set_shader_parameter("focus",Vector2(spot.x/540,spot.y/960))
 paint.set_shader_parameter("power",power)
 paint.set_shader_parameter("clock",seconds)
 words.queue_redraw()
