# Temporary Web fixture only. Exercise a conservative deadline before any
# deferred assets can be requested along the normal opening route.
var part:=0
var deadline:=0.0
var blocked:=false

func probe_packs():
 if not measured.has("moved") or part<0 or (part==0 and not JavaScriptBridge.eval("!!window.nextPack")): return
 if part==0:
  deadline=b.time+float(JavaScriptBridge.eval("window.packDeadline"))
  part=1
  JavaScriptBridge.eval("window.nextPack(1)")
 if not JavaScriptBridge.eval("window.packReady"): return
 var begin:=Time.get_ticks_usec()
 var ok:=ProjectSettings.load_resource_pack("/tmp/part%d.pck"%part,false)
 var elapsed:=Time.get_ticks_usec()-begin
 print("BBMOUNT ",part," ",elapsed)
 var key:String=JavaScriptBridge.eval("window.packNames[%d]"%(part-1))
 if not ok or not FileAccess.file_exists("res://"+key):
  push_error("Pack mount failed")
  return
 JavaScriptBridge.eval("window.packReady=false")
 if part<13:
  part+=1
  JavaScriptBridge.eval("window.nextPack(%d)"%part)
 else:
  part=-1
  stamp_once("mounted")
