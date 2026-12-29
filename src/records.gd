extends RefCounted

# Breakwater uses a fixed 60 Hz clock. Store whole ticks so adjacent finishes
# are distinguishable even when a device renders slowly.
const HZ:=60
const MOST:=600
const PILOTS:=["VEGA","NYX"]
const UNKNOWN:=Vector2i(-1,-1)
var best:=[0,0]
var entries:Array[Vector2i]=[UNKNOWN,UNKNOWN]
var previous_entry:=UNKNOWN
var path:=""
var comparison:=""

# Times are kept per difficulty. Medium uses the bare pilot name.
var suffix:=""
var saved:={}
func _init(file:="",level:=1):
 path=file
 suffix=["_EASY","","_HARD"][level]
 if path.is_empty() or not FileAccess.file_exists(path): return
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary: return
 saved=data
 for i in PILOTS.size():
  var value=data.get(PILOTS[i]+suffix)
  if (value is float or value is int) and value>=72*HZ and value<=MOST*HZ and value==floor(value):
   best[i]=int(value)
   var entry=data.get(PILOTS[i]+suffix+"_entry")
   if entry is Array and entry.size()==2 and valid_count(entry[0],300) and valid_count(entry[1],6):
    entries[i]=Vector2i(int(entry[0]),int(entry[1]))

static func valid_count(value,limit:int)->bool:
 return (value is float or value is int) and value>=0 and value<=limit and value==floor(value)

func record(pilot:int,ticks:int,entry:=UNKNOWN):
 previous_entry=entries[pilot]
 var previous:int=best[pilot]
 if ticks<72*HZ or ticks>MOST*HZ: return
 if ticks==previous:
  comparison="MATCHED BEST"
  return
 if previous>0 and ticks>previous:
  comparison="%.2f s BEHIND BEST"%((ticks-previous)/float(HZ))
  return
 comparison="FIRST CLEAR" if previous==0 else "NEW BEST   /   %.2f s FASTER"%((previous-ticks)/float(HZ))
 best[pilot]=ticks
 entries[pilot]=entry
 if path.is_empty(): return
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if file:
  var data:=saved
  for i in PILOTS.size():
   if best[i]: data[PILOTS[i]+suffix]=best[i]
   if entries[i]!=UNKNOWN: data[PILOTS[i]+suffix+"_entry"]=[entries[i].x,entries[i].y]
  file.store_string(JSON.stringify(data))
  file.close()
 else:
  comparison+="   /   SESSION ONLY"

func caption(pilot:int)->String:
 return "BEST   %.2f s"%(best[pilot]/float(HZ)) if best[pilot] else "NO CLEAR YET"
