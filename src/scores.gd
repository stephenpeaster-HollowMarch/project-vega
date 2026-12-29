extends RefCounted

# The high score table of the cabinet, kept on this device. Ten rows, three
# letters each. A fresh machine starts with the house scores, like a real one.
const MOST:=10
const HOUSE:=[["BEL",30000],["ACE",25000],["JET",20000],["KAI",16000],["REX",12000],["ZED",9000],["MAX",6000],["TIN",4000],["DOT",2000],["BIT",1000]]
var rows:Array=[] # name, score, is it ours
var path:=""
var initials:="AAA"

func _init(file:=""):
 path=file
 for row in HOUSE: rows.append([row[0],row[1],false])
 if path.is_empty() or not FileAccess.file_exists(path): return
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary: return
 if data.get("initials") is String: initials=clean(data.initials)
 if not data.get("rows") is Array: return
 var read:=[]
 for row in data.rows:
  if row is Array and row.size()==3 and row[0] is String and (row[1] is float or row[1] is int) and row[1]>=0 and row[2] is bool: read.append([clean(row[0]),int(row[1]),row[2]])
 if read.size()==MOST: rows=read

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
 var at:=rank_of(score)
 if at<0: return -1
 initials=clean(who)
 rows.insert(at,[initials,score,true])
 rows.resize(MOST)
 save()
 return at

func save():
 if path.is_empty(): return
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if not file: return
 file.store_string(JSON.stringify({"initials":initials,"rows":rows}))
 file.close()
