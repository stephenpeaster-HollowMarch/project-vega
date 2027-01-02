extends SceneTree
# The long sounds are unpacked while she is being chosen, one at a time, so that none of them costs 23 ms in the middle of a fight (January 2).
# Every name on the list has to be a real sound, each comes once, and the list comes to its end. And what starts in the picture of a special move has to be on it.
func _init(): call_deferred("run")
func run():
 var sound=load("res://src/sound.gd").new()
 root.add_child(sound)
 await process_frame
 var wrong:=0
 for hero in 2:
  for name in sound.HERS[hero]+sound.SOON:
   if not ResourceLoader.exists(sound.DIR+name+".ogg"): print("FAILED: no such sound: ",name); wrong+=1
 var done:=0
 while sound.prime(0) and done<200: done+=1
 var first:=done
 while sound.prime(1) and done<200: done+=1
 var want:Dictionary={}
 for name in sound.HERS[0]+sound.HERS[1]+sound.SOON: want[name]=true
 if first!=sound.HERS[0].size()+sound.SOON.size() or done!=want.size(): print("FAILED: ",first," and ",done," prepared, wanted ",want.size()); wrong+=1
 var ready:=0
 for name in want: ready+=int(sound.streams.has(name)) # unpacked they are only in a browser, here they are at least loaded
 if ready!=want.size(): print("FAILED: only ",ready," of ",want.size()," are loaded"); wrong+=1
 # What sound.gd starts at the special moves, read out of the code itself: a new one has to be on the list as well.
 var code:=FileAccess.get_file_as_string("res://src/sound.gd")
 var found:=0
 for hit in RegEx.create_from_string("play\\(\"((od|well)_[a-z]+)\"").search_all(code):
  found+=1
  if not want.has(hit.get_string(1)): print("FAILED: ",hit.get_string(1)," starts in a special move and is not prepared"); wrong+=1
 if found<5: print("FAILED: the special moves were not found in the code: ",found); wrong+=1
 print("sounds: ",done," prepared, ",found," starts of special moves compared, ","passed" if wrong==0 else "%d faults"%wrong)
 quit(0 if wrong==0 else 1)
