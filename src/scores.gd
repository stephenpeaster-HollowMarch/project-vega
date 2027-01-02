extends RefCounted

# The high score table of the cabinet, kept on this device. Ten rows, three
# letters each. A fresh machine starts with the house scores, like a real one.
const MOST:=10
const HOUSE:=[["BEL",30000],["ACE",25000],["JET",20000],["KAI",16000],["REX",12000],["ZED",9000],["MAX",6000],["TIN",4000],["DOT",2000],["BIT",1000]]
var rows:Array=[] # name, score, is it ours
var path:=""
var initials:="AAA"
# What a newer version wrote and this one does not know is kept and handed on, a
# table this one cannot read at all is laid aside before a new one is written
# (Ember, January 2: going back one version took all own scores away).
var others:={}
var strange:=false

func _init(file:=""):
 path=file
 for row in HOUSE: rows.append([row[0],row[1],false])
 read()

func read():
 if path.is_empty() or not FileAccess.file_exists(path): return
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary:
  strange=true
  return
 others=data
 if data.get("initials") is String: initials=clean(data.initials)
 if not data.get("rows") is Array:
  strange=true
  return
 var good:=[]
 for row in data.rows:
  if row is Array and row.size()>=3 and row[0] is String and (row[1] is float or row[1] is int) and row[1]>=0 and row[2] is bool: good.append([clean(row[0]),int(row[1]),row[2]]+row.slice(3))
 if good.size()==MOST: rows=good
 else: strange=true

static func clean(text:String)->String:
 var out:=""
 for c in text.to_upper():
  if out.length()<3 and (c>="A" and c<="Z" or c>="0" and c<="9"): out+=c
 while out.length()<3: out+="A"
 return out

# Which row this score would take, or -1. Ties go below the older score.
func rank_of(score:int)->int:
 if score<=0: return -1
 for i in rows.size():
  if score>rows[i][1]: return i
 return -1

func add(who:String,score:int)->int:
 read() # the game may be open in a second tab that has saved since (January 2)
 var at:=rank_of(score)
 if at<0: return -1
 initials=clean(who)
 rows.insert(at,[initials,score,true])
 rows.resize(MOST)
 save()
 return at

func save():
 if path.is_empty(): return
 if strange: DirAccess.copy_absolute(path,path+".before")
 strange=false
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if not file: return
 others["initials"]=initials
 others["rows"]=rows
 file.store_string(JSON.stringify(others))
 file.close()
