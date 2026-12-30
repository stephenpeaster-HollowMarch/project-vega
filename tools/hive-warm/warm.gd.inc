var hive_mounted:=false
var hive_step:=0
var hive_assets: Array[Resource]=[]
const HIVE_FILES=["res://stage/hive.png","res://stage/hive.gd"]

func warm_hive():
 if hive_step>=5 or b.stage!=0 or b.time<15.0: return
 var stamp:=Time.get_ticks_usec()
 if not hive_mounted:
  if not JavaScriptBridge.eval("window.wavePacks.stage(1,true)"): return
  hive_mounted=ProjectSettings.load_resource_pack("/tmp/wave1.pck",false)
  if not hive_mounted:
   push_error("Early mount failed")
   return
 else:
  var file:String=HIVE_FILES[(hive_step-1)>>1]
  if hive_step%2==1:
   if ResourceLoader.load_threaded_request(file)!=OK:
    push_error("Hive request failed")
    return
  else:
   var state:=ResourceLoader.load_threaded_get_status(file)
   if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
   if state!=ResourceLoader.THREAD_LOAD_LOADED:
    push_error("Hive unavailable")
    return
   hive_assets.append(ResourceLoader.load_threaded_get(file))
 print("BBWARM ",hive_step," ",b.time," ",Time.get_ticks_usec()-stamp," ",OS.has_feature("threads"))
 hive_step+=1
