extends SceneTree
const Old=preload("res://src/before_payout.gd")
const New=preload("res://src/after_payout.gd")
const Battle=preload("res://src/battle.gd")

class Canvas:
 var calls:=[]
 var reactions:
  get: return self
 var record:=true
 func glow(_canvas,a,b,c):
  if record: calls.append(["glow",a,b,c])
 func draw_arc(a,b,c,d,e,f,g,h):
  if record: calls.append(["arc",a,b,c,d,e,f,g,h])
 func draw_line(a,b,c,d,e):
  if record: calls.append(["line",a,b,c,d,e])
 func draw_set_transform(a,b=0,c=Vector2.ONE):
  if record: calls.append(["transform",a,b,c])
 func draw_circle(a,b,c,d,e,f):
  if record: calls.append(["circle",a,b,c,d,e,f])
 func draw_texture_rect_region(a,b,c,d=Color.WHITE):
  if record: calls.append(["sheet",a,b,c,d])
 func draw_style_box(a,b):
  if record: calls.append(["box",a.bg_color,a.border_color,b])

func _init():
 var start:=Time.get_ticks_usec()
 var old=Old.new()
 var before:=Time.get_ticks_usec()
 var fresh=New.new()
 print("construction us ",before-start," ",Time.get_ticks_usec()-before)
 var b:=Battle.new(0,true)
 b.shop=true
 b.time=30
 b.advance_stage()
 var a:=Canvas.new()
 var z:=Canvas.new()
 var count:=0
 for rank in 4:
  b.ranks[-1]=rank
  for frame in range(-1,160):
   b.time=b.cleared_at+Old.BURST+frame/60.0
   var chest:=Vector2(200+frame,530+rank)
   a.calls.clear()
   z.calls.clear()
   old.draw(a,b,chest,false)
   fresh.draw(z,b,chest,false)
   if a.calls!=z.calls or (frame==0 and a.calls.size()!=Old.PIECES[rank]+2):
    print("FAIL ",rank," ",frame)
    quit(1)
    return
   count+=1
 print("identical command sequences ",count)
 a.record=false
 b.ranks[-1]=0
 for block in 8:
  var times:=[0,0]
  for step in 2:
   var index:=(block+step)%2
   var path=[old,fresh][index]
   start=Time.get_ticks_usec()
   for frame in 640:
    b.time=b.cleared_at+Old.BURST+(frame%128)/60.0
    path.draw(a,b,Vector2(270,500),false)
   times[index]=Time.get_ticks_usec()-start
  print("640 draws us ",times)
 quit()
