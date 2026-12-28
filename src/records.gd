extends RefCounted

# Breakwater uses a fixed 60 Hz clock. Store whole ticks so adjacent finishes
# are distinguishable even when a device renders slowly.
const HZ:=60
const PILOTS:=["VEGA","NYX"]
var best:=[0,0]
var path:=""
var comparison:=""

func _init(file:=""):
 path=file
 if path.is_empty() or not FileAccess.file_exists(path): return
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary: return
 for i in PILOTS.size():
  var value=data.get(PILOTS[i])
  if (value is float or value is int) and value>=72*HZ and value<=100*HZ and value==floor(value):
   best[i]=int(value)

func record(pilot:int,ticks:int):
 var previous:int=best[pilot]
 if ticks<72*HZ or ticks>100*HZ: return
 if ticks==previous:
  comparison="MATCHED BEST"
  return
 if previous>0 and ticks>previous:
  comparison="%.2f s BEHIND BEST"%((ticks-previous)/float(HZ))
  return
 comparison="FIRST CLEAR" if previous==0 else "NEW BEST   /   %.2f s FASTER"%((previous-ticks)/float(HZ))
 best[pilot]=ticks
 if path.is_empty(): return
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if file:
  file.store_string(JSON.stringify({PILOTS[0]:best[0],PILOTS[1]:best[1]}))
  file.close()
 else:
  comparison+="   /   SESSION ONLY"

func caption(pilot:int)->String:
 return "BEST   %.2f s"%(best[pilot]/float(HZ)) if best[pilot] else "NO CLEAR YET"
