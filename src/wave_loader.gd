extends HTTPRequest

# Complete desktop and Web builds do not create a request. Split Web builds
# pin content hashes in the generated shell, using the same origin as the game.
var bridge
var hashes:=[]
var base:=""
var failed:=false
var active:=0
var mounted:=0
# Prepare one future boss across idle frames. Keep the loaded resources alive
# until the bridge owns the actor. Only need() may advance the playable stage.
var preparing:=false
var ready_pack:=false
var retry:=0
var peak_us:=0
var digest:=HashingContext.new()
var source:FileAccess
var pack_path:=""
var resources:Array[Resource]=[]
var jobs:Array[String]=[]
const CHUNK:=512*1024

func setup(scene):
 bridge=scene
 mounted=2 if bridge.thresher else (1 if bridge.queen else 0)
 if mounted==2: return
 timeout=60
 download_chunk_size=512*1024
 max_redirects=0
 body_size_limit=32*1024*1024
 request_completed.connect(finish)
 if OS.has_feature("web"):
  var page=JavaScriptBridge.get_interface("window")
  if page and page.belleWave2 and page.belleWave3:
   hashes=[str(page.belleWave2),str(page.belleWave3)]
   base=str(page.location.origin)+str(page.location.pathname).rsplit("/",true,1)[0]+"/"

func need(stage:int)->bool:
 if mounted>=2: return false
 if preparing: return mounted<stage
 if ready_pack:
  if stage<=mounted: return false
  var started:=Time.get_ticks_usec()
  bridge.install_waves()
  resources.clear()
  ready_pack=false
  failed=not bridge.queen or (mounted==1 and not bridge.thresher)
  if not failed: mounted+=1
  print("Wave %d install %.2f ms, peak preparation %.2f ms" % [stage+1,(Time.get_ticks_usec()-started)/1000.0,peak_us/1000.0])
  return mounted<stage
 if not active and not failed and stage+1>mounted:
  if hashes.size()!=2:
   failed=true
  else:
   active=mounted+1
   var url:=base+"wave%d-%s.pck"%[active+1,hashes[mounted]]
   if retry: url+="?retry=%d-%d"%[retry,Time.get_ticks_usec()]
   if request(url)!=OK:
    active=0
    failed=true
 return mounted<stage

func finish(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray):
 var part:=active
 active=0
 failed=true
 if result!=RESULT_SUCCESS or status!=200 or part!=mounted+1 or body.is_empty():
  print("Wave download failed ",part+1," result ",result," HTTP ",status)
  return
 var started:=Time.get_ticks_usec()
 pack_path="user://belles-wave%d.pck"%(part+1)
 var file:=FileAccess.open(pack_path,FileAccess.WRITE)
 if not file: return
 if not file.store_buffer(body): return
 file.close()
 source=FileAccess.open(pack_path,FileAccess.READ)
 if not source or source.get_length()!=body.size(): return
 digest=HashingContext.new()
 if digest.start(HashingContext.HASH_SHA256)!=OK: return
 peak_us=Time.get_ticks_usec()-started
 preparing=true
 failed=false

func _process(_delta):
 if not preparing: return
 var started:=Time.get_ticks_usec()
 if not prepare_step():
  print("Wave preparation failed ",mounted+2)
  source=null
  resources.clear()
  jobs.clear()
  preparing=false
  failed=true
 peak_us=maxi(peak_us,Time.get_ticks_usec()-started)

func prepare_step()->bool:
 if source:
  var count:=mini(CHUNK,source.get_length()-source.get_position())
  if count>0:
   var chunk:=source.get_buffer(count)
   return chunk.size()==count and digest.update(chunk)==OK
  source.close()
  source=null
  if digest.finish().hex_encode()!=hashes[mounted]: return false
  if not ProjectSettings.load_resource_pack(pack_path,false): return false
  var model:="res://stage/"+("queen.glb" if mounted==0 else "thresher.glb")
  if mounted==0 and ResourceLoader.exists("res://stage/queen_baked.res"):
   model="res://stage/queen_baked.res"
  for dep in ResourceLoader.get_dependencies(model):
   var path:=dep.get_slice("::",dep.count("::"))
   if path.get_extension() in ["jpg","png"]: jobs.append(path)
  jobs.append(model)
  return true
 var resource:=ResourceLoader.load(jobs.pop_front())
 if not resource: return false
 resources.append(resource)
 if jobs.is_empty():
  preparing=false
  ready_pack=true
  retry=0
 return true
