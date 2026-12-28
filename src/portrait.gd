extends RefCounted

const SHEET = preload("res://assets/vega-faces.png")
const NYX=preload("res://assets/nyx-faces.png")
enum Face { SIGNATURE, CURIOUS, WARNING, FOCUSED, OVERDRIVE, VICTORY }
# Square face crops exclude the captions, leaving the headset visible.
const ORIGINS = [Vector2(118,55),Vector2(609,55),Vector2(1101,55),
 Vector2(118,532),Vector2(609,532),Vector2(1101,532)]
var cache_until := 0.0
var warning_until := 0.0

func update(b, old_health:int, old_cache:int):
 if b.health < old_health: warning_until = b.time + 1.2
 if b.cache_number > old_cache: cache_until = b.time + 1.1

func expression(b) -> Face:
 if b.result != "": return Face.VICTORY if b.result=="Bridge secured" else Face.WARNING
 if b.boost > 0: return Face.OVERDRIVE
 if b.health <= 2 or b.time < warning_until: return Face.WARNING
 if b.time < cache_until: return Face.CURIOUS
 if b.time < 1.5 or b.charge >= 1: return Face.SIGNATURE
 return Face.FOCUSED

static func nyx_region(face:Face)->Rect2:
 var tile:=NYX.get_width()/3
 return Rect2((face%3)*tile,(face/3)*tile,tile,tile).grow(-3)

func paint(canvas:Node2D, rect:Rect2, face:Face, nyx:bool):
 var tint := Color("d6acff") if nyx else Color("ffbe62")
 if face==Face.WARNING: tint=Color("ff5366")
 elif face==Face.OVERDRIVE: tint=Color("6efaff") if nyx else Color("ff7827")
 elif face==Face.FOCUSED: tint=Color("66dfff")
 canvas.draw_rect(rect,tint)
 if nyx:
  canvas.draw_texture_rect_region(NYX,rect.grow(-3),nyx_region(face))
 else:
  canvas.draw_texture_rect_region(SHEET,rect.grow(-3),Rect2(ORIGINS[face],Vector2(320,320)))
