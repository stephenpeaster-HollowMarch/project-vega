extends SceneTree
# A save from a newer version, read and written by this one: nothing of the
# player's may be lost (Ember's question of January 2, it was lost).
const Scores=preload("res://src/scores.gd")
const AT="user://old_save_test.json"
var bad:=0
func check(ok:bool,what:String):
 if not ok:
  bad+=1
  printerr("FAIL: "+what)
func write(text:String):
 var f:=FileAccess.open(AT,FileAccess.WRITE)
 f.store_string(text)
 f.close()
func _init():
 var rows:=[]
 for i in 10: rows.append(["STE",90000-i*1000,true])
 write(JSON.stringify({"initials":"STE","rows":rows,"invented":"keep me"}))
 var s=Scores.new(AT)
 s.add("STE",95000)
 var back=JSON.parse_string(FileAccess.get_file_as_string(AT))
 check(back.get("invented","")=="keep me","an unknown field is gone after one new score")
 check(back.rows[0][1]==95000 and back.rows[1][1]==90000 and back.rows.size()==10,"the table is wrong after one new score")
 for r in rows: r.append("vega")
 write(JSON.stringify({"initials":"STE","rows":rows}))
 s=Scores.new(AT)
 s.add("STE",95000)
 back=JSON.parse_string(FileAccess.get_file_as_string(AT))
 check(back.rows[1][1]==90000,"own scores are gone because a row held one value more")
 check(back.rows[1].size()==4 and back.rows[1][3]=="vega","the value this version does not know is gone")
 var odd:=JSON.stringify({"initials":"STE","rows":{"best":90000}})
 write(odd)
 s=Scores.new(AT)
 check(s.rows[0][0]=="BEL","an unreadable table must start with the house scores")
 s.add("STE",95000)
 check(FileAccess.get_file_as_string(AT+".before")==odd,"a table this version cannot read was not laid aside")
 DirAccess.remove_absolute(AT)
 var one=Scores.new(AT)
 var two=Scores.new(AT)
 one.add("ONE",91000)
 two.add("TWO",92000)
 back=JSON.parse_string(FileAccess.get_file_as_string(AT))
 check(back.rows[0][1]==92000 and back.rows[1][1]==91000,"a second tab wiped out the score the first one had saved")
 for f in [AT,AT+".before"]: DirAccess.remove_absolute(f)
 print("Passed saves from a newer version." if bad==0 else "%d faults"%bad)
 quit(1 if bad else 0)
