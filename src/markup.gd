extends Control

# Coordinates are local to the image. Reuse the same segments for preview and export.
const GOLD := Color("ffe052")
const OUTLINE := Color("151126")
var source: Image
var preview := TextureRect.new()
var boxes := false
var marks: Array[Dictionary] = []
var drag := false
var start := Vector2.ZERO
var finish := Vector2.ZERO
var pointer := -2

func load_frame(image: Image):
 source=image
 marks.clear()
 drag=false
 pointer=-2
 preview.texture=ImageTexture.create_from_image(source)
 queue_redraw()

func clear():
 marks.clear()
 drag=false
 pointer=-2
 queue_redraw()

func undo():
 if not marks.is_empty(): marks.pop_back()
 drag=false
 pointer=-2
 queue_redraw()

func _gui_input(e):
 var down := e is InputEventScreenTouch or e is InputEventMouseButton
 if not down and not (e is InputEventScreenDrag or e is InputEventMouseMotion): return
 if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return
 var finger:int=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
 var p:Vector2=e.position.clamp(Vector2.ZERO,size-Vector2.ONE)
 if down and e.pressed and pointer==-2:
  start=p
  pointer=finger
  drag=true
 if finger!=pointer: return
 finish=p
 if down and not e.pressed:
  if start.distance_to(finish)>6:
   marks.append({"a":start,"b":finish,"box":boxes})
  drag=false
  pointer=-2
 queue_redraw()
 accept_event()

func segments(a:Vector2,b:Vector2,box:bool)->PackedVector2Array:
 if box:
  var c:=Vector2(a.x,b.y)
  var d:=Vector2(b.x,a.y)
  return PackedVector2Array([a,c,c,b,b,d,d,a])
 var back:Vector2=(a-b).limit_length(21)
 return PackedVector2Array([a,b,b,b+back.rotated(0.55),b,b+back.rotated(-0.55)])

func stroke(lines:PackedVector2Array):
 draw_multiline(lines,OUTLINE,8,true)
 draw_multiline(lines,GOLD,4,true)

func _draw():
 if source==null:return
 draw_texture_rect(preview.texture,Rect2(Vector2.ZERO,size),false)
 for m in marks: stroke(segments(m.a,m.b,m.box))
 if drag and start.distance_to(finish)>1: stroke(segments(start,finish,boxes))

func bake()->Image:
 var img:=source.duplicate() as Image
 var scale_factor:=Vector2(img.get_size())/size
 for m in marks:
  var lines:=segments(m.a,m.b,m.box)
  for width in [8,4]:
   var radius:=maxi(1,roundi(width*scale_factor.x/2))
   for i in range(0,lines.size(),2):
    var a:=lines[i]*scale_factor
    var b:=lines[i+1]*scale_factor
    var steps:=maxi(1,ceili(a.distance_to(b)))
    for j in steps+1:
     var point:=Vector2i(a.lerp(b,float(j)/steps).round())
     var rect:=Rect2i(point-Vector2i(radius,radius),Vector2i.ONE*(2*radius+1))
     img.fill_rect(rect.intersection(Rect2i(Vector2i.ZERO,img.get_size())),OUTLINE if width==8 else GOLD)
 return img
