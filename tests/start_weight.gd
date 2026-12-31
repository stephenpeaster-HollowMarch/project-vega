extends SceneTree
# Everything src/main.gd preloads is loaded before the first picture. This keeps
# it small: whoever needs more has to fetch it later, like the bridge does
# (fetch_stage) and the pictures of the duel. Queue 103, docs/optimization.md.
const MOST:=22.5 # million pixels, 20.9 on December 30
func _init():
 var open:=["res://src/main.gd"]
 var done:={}
 var sum:=0.0
 var rows:=[]
 var find:=RegEx.create_from_string("preload\\(\"(res://[^\"]+)\"\\)")
 while not open.is_empty():
  var f:String=open.pop_back()
  if done.has(f): continue
  done[f]=true
  if f.ends_with(".gd"):
   for m in find.search_all(FileAccess.get_file_as_string(f)): open.append(m.get_string(1))
  elif ResourceLoader.exists(f):
   assert(not f.begins_with("res://stage/"),"the bridge comes later: "+f)
   var it=load(f)
   if it is Texture2D:
    var million:float=it.get_width()*it.get_height()/1e6
    sum+=million
    rows.append([snappedf(million,.01),f])
 rows.sort_custom(func(a,b): return a[0]>b[0])
 print("before the first picture: ",snappedf(sum,.01)," million pixels, most ",MOST,", largest ",rows.slice(0,4))
 assert(sum<=MOST,"too much is loaded before the first picture")
 print("start weight ok")
 quit()
