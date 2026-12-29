extends HTTPRequest

# Complete desktop and Web builds do not create a request. Split Web builds
# pin content hashes in the generated shell, using the same origin as the game.
var bridge
var hashes:=[]
var base:=""
var failed:=false
var active:=0
var mounted:=0
var pending:=PackedByteArray()

func setup(scene):
 bridge=scene
 mounted=2 if bridge.thresher else (1 if bridge.queen else 0)
 if mounted==2: return
 timeout=30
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
 # Buffer one future pack. Disk I/O, verification and GPU resources must
 # wait for the wave boundary, even if the download finishes mid-fight.
 if not pending.is_empty():
  if stage<=mounted: return false
  var started:=Time.get_ticks_usec()
  install(pending)
  pending=PackedByteArray()
  print("Wave %d install %.2f ms" % [stage+1,(Time.get_ticks_usec()-started)/1000.0])
  return mounted<stage
 if not active and not failed and stage+1>mounted:
  if hashes.size()!=2:
   failed=true
  else:
   active=mounted+1
   if request(base+"wave%d-%s.pck"%[active+1,hashes[mounted]])!=OK:
    active=0
    failed=true
 return mounted<stage

func finish(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray):
 var part:=active
 active=0
 failed=true
 if result!=RESULT_SUCCESS or status!=200 or part!=mounted+1 or body.is_empty(): return
 pending=body
 failed=false

func install(body:PackedByteArray):
 failed=true
 var part:=mounted+1
 var path:="user://belles-wave%d.pck"%(part+1)
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if not file: return
 file.store_buffer(body)
 file.close()
 if FileAccess.get_sha256(path)!=hashes[mounted]: return
 if not ProjectSettings.load_resource_pack(path,false): return
 bridge.install_waves()
 if not bridge.queen or (part==2 and not bridge.thresher): return
 mounted=part
 failed=false
