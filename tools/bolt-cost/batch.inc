
# Test only. Model open AA paths using Godot 4.7.2 canvas strip conventions.
var grouped:=false
var vertices:=PackedVector2Array()
var shades:=PackedColorArray()
var order:=PackedInt32Array()
var submissions:=0

func flush(canvas):
 if vertices.is_empty(): return
 RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),order,vertices,shades)
 submissions+=1
 vertices.clear()
 shades.clear()
 order.clear()

func strip(start:int):
 for i in range(start,vertices.size()-2):
  order.append(i+(i-start)%2)
  order.append(i+1-(i-start)%2)
  order.append(i+2)

func stroke(line:PackedVector2Array,tint:Color,width:float,_aa:bool):
 var w:=lerpf(width*.5,width-.625,clampf((width-2.5)/2.5,0,1))
 var feather:=1.25*minf(w,1)
 var clear:=Color(tint,0)
 var normals:=PackedVector2Array()
 var first:=(line[1]-line[0]).normalized()
 var prev:=first
 normals.append(first.orthogonal())
 for i in range(1,line.size()-1):
  var dir:=(line[i+1]-line[i]).normalized()
  if dir.is_zero_approx(): dir=prev
  var joint:=(prev*dir.length()-dir*prev.length()).normalized()
  var scale:=sin(joint.angle_to(prev))
  normals.append(dir.orthogonal() if is_zero_approx(scale) or dir.is_equal_approx(prev) else joint*clampf(1/scale,-3,3))
  prev=dir
 normals.append(prev.orthogonal())
 for side:int in [0,1,-1]:
  var start:=vertices.size()
  for k in range(-1,line.size()+1):
   var i:=clampi(k,0,line.size()-1)
   var p:=line[i]
   var half_width:=normals[i]*(w*.5)
   var cap:=Vector2.ZERO
   if k<0: cap=-first*feather
   if k==line.size(): cap=prev*feather
   if side==0:
    vertices.append(p+half_width+cap)
    vertices.append(p-half_width+cap)
   else:
    var edge:=p+half_width*side
    var border:=normals[i]*feather*side
    if k==line.size():
     vertices.append(edge)
     shades.append(tint)
     vertices.append(edge+cap+border)
     vertices.append(edge+cap)
    else:
     vertices.append(edge+cap)
     vertices.append(edge+cap+border)
   var ink:=tint if k==i else clear
   shades.append(ink)
   shades.append(ink if side==0 else clear)
  strip(start)
