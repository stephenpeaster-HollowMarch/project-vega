extends CanvasLayer

const ENDPOINT = "https://vega-relay-hm.petitejelly6.chatgpt.site/playtest"
const CYAN = Color("66dfff")
const DARK = Color("101c2d")
var modal := ColorRect.new()
var summary := Label.new()
var note := TextEdit.new()
var status := Label.new()
var send := Button.new()
var resume := Button.new()
var request := HTTPRequest.new()
var report: Dictionary
var samples := PackedInt32Array()
var index := 0
var last := 0
var sent := false

func place(control: Control, parent: Node, rect: Rect2, size:int):
 parent.add_child(control)
 control.position = rect.position
 control.size = rect.size
 control.add_theme_font_size_override("font_size",size)

func title(parent, rect, text, size, tint):
 var label := Label.new()
 place(label,parent,rect,size)
 label.text = text
 label.add_theme_color_override("font_color",tint)
 return label

func _ready():
 layer = 10
 add_child(request)
 request.timeout = 15
 request.max_redirects = 0
 request.request_completed.connect(completed)
 place(modal,self,Rect2(0,0,540,960),18)
 modal.color = Color("020914aa")
 modal.hide()
 var panel := Panel.new()
 place(panel,modal,Rect2(22,150,496,612),18)
 var style := StyleBoxFlat.new()
 style.bg_color = DARK
 style.set_corner_radius_all(18)
 panel.add_theme_stylebox_override("panel",style)
 title(panel,Rect2(26,23,446,34),"PAUSED   /   PLAYTEST NOTE",20,CYAN)
 place(summary,panel,Rect2(26,70,446,64),20)
 place(note,panel,Rect2(26,150,444,194),21)
 note.placeholder_text="What happened here?"
 note.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 var edit_style:=style.duplicate()
 edit_style.bg_color=Color("21344b")
 edit_style.set_content_margin_all(12)
 note.add_theme_stylebox_override("normal",edit_style)
 title(panel,Rect2(26,361,448,65),"Sends your note, game state, lane and ability\nreplay, and frame times to Codex.",17,Color("bfd1e4"))
 place(status,panel,Rect2(26,434,448,57),17)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 status.add_theme_color_override("font_color",Color("ffbe62"))
 place(resume,panel,Rect2(26,516,184,66),20)
 resume.text="Cancel"
 resume.pressed.connect(close)
 place(send,panel,Rect2(220,516,250,66),20)
 send.text="Send comment"
 var fill := style.duplicate()
 fill.bg_color=CYAN
 send.add_theme_stylebox_override("normal",fill)
 send.add_theme_color_override("font_color",DARK)
 send.pressed.connect(submit)

func reset_samples():
 samples.clear()
 last=0
 index=0

func frame():
 var now:=Time.get_ticks_usec()
 if last:
  if samples.size()<180:
   samples.append(now-last)
  else:
   samples[index]=now-last
   index=(index+1)%180
 last=now

func open(game):
 var b=game.b
 var ordered:=samples.slice(index)+samples.slice(0,index)
 var sorted:=ordered.duplicate()
 sorted.sort()
 var total:=0
 for us in ordered: total+=us
 var fps:=roundi(1000000.0*ordered.size()/maxi(total,1))
 var peak:=roundi(sorted[-1]/1000.0) if total else 0
 var state={"lane":b.lane,"x":game.x,"seconds":b.time,"squad":b.recruits,
  "hp":b.health,"kills":b.kills,"enemies":b.threats.size()-b.head,
  "front":b.threats[b.head] if b.threats.size()>b.head else null,
  "boss_hp":b.boss,"boss_y":b.boss_y,"charge":b.charge,"boost":b.boost,
  "cache_hp":b.cache_hp,"cache_number":b.cache_number,"small_hp":b.small_hp,"result":b.result}
 var hero:String=game.PILOTS[game.selected]
 report={"nonce":Crypto.new().generate_random_bytes(16).hex_encode(),"build":"breakwater-03",
  "hero":hero,"state":state,"tick":game.history.size(),"inputs":game.history.get_string_from_ascii(),
  "platform":OS.get_name(),"viewport":str(get_viewport().size),
  "frames":{"recent_us":ordered,"fps":fps,"max_ms":peak}}
 summary.text="%s   /   %.1fs   /   %d enemies   /   %d allies\n%d FPS recent   ·   %d ms slowest frame" % [hero,b.time,state.enemies,b.recruits,fps,peak]
 sent=false
 note.clear()
 note.editable=true
 send.show()
 send.disabled=false
 resume.text="Cancel"
 status.text=""
 modal.show()
 note.grab_focus()

func close():
 if resume.disabled: return
 modal.hide()
 last=0
 note.release_focus()
 report.clear()

func submit():
 if sent or send.disabled: return
 if note.text.strip_edges().is_empty() or note.text.length()>1000:
  status.text="Enter a comment of 1 to 1,000 characters."
  return
 report.note=note.text
 resume.disabled=true
 send.disabled=true
 note.editable=false
 status.text="Sending…"
 var err:=request.request(ENDPOINT,["Content-Type: application/json","X-Playtest: breakwater-b46a8e49"],HTTPClient.METHOD_POST,JSON.stringify(report))
 if err!=OK: completed(-1,0,[],PackedByteArray())

func completed(result,code,_headers,body):
 resume.disabled=false
 var response=JSON.parse_string(body.get_string_from_utf8()) if code==200 else null
 if result==HTTPRequest.RESULT_SUCCESS and response is Dictionary and response.has("id"):
  sent=true
  status.text="Comment #%d delivered to Codex." % int(response.id)
  send.hide()
  resume.text="Resume"
 else:
  status.text="Delivery unconfirmed. Retry or cancel to resume."
  send.disabled=false
  note.editable=true
