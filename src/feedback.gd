extends CanvasLayer
const Built:=preload("res://src/built.gd")

const ENDPOINT = "https://vega-relay-hm.petitejelly6.chatgpt.site/playtest"
const CYAN = Color("7ff6ff")
const DARK = Color("0b051f")
const YELLOW = Color("ffe14a")
const PIXEL:=preload("res://assets/arcade/pixel.ttf")
# Pixel letters are wide and square: smaller sizes than an ordinary font.
func skin(control:Control,size:int):
 control.add_theme_font_override("font",PIXEL)
 control.add_theme_font_size_override("font_size",roundi(size*.74))
 if control is Button:
  for state in ["normal","hover","pressed","focus","disabled"]:
   var flat:=StyleBoxFlat.new()
   flat.bg_color=Color(YELLOW,.16) if state in ["hover","pressed","focus"] else Color(YELLOW,0)
   control.add_theme_stylebox_override(state,flat)
  control.add_theme_color_override("font_color",CYAN)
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
var editor := ColorRect.new()
var markup = preload("res://src/markup.gd").new()
var annotate := Button.new()
var arrow := Button.new()
var box := Button.new()
var capturing := false

func tool(parent,button,caption,rect,action):
 place(button,parent,rect,18)
 button.text=caption
 button.pressed.connect(action)

func choose(use_box: bool):
 markup.boxes=use_box
 arrow.text="▶Arrow" if not use_box else "Arrow"
 box.text="▶Box" if use_box else "Box"
 arrow.modulate=Color.WHITE if use_box else CYAN
 box.modulate=CYAN if use_box else Color.WHITE

func edit():
 note.release_focus()
 editor.show()
 choose(markup.boxes)

func done():
 editor.hide()
 markup.preview.texture=ImageTexture.create_from_image(markup.bake())
 annotate.text="Draw on screenshot" if markup.marks.is_empty() else "Edit marks (%d)" % markup.marks.size()

func escape():
 if editor.visible: done()
 else: close()


func place(control: Control, parent: Node, rect: Rect2, size:int):
 parent.add_child(control)
 control.position = rect.position
 control.size = rect.size
 if control is TextEdit: control.add_theme_font_size_override("font_size",size)
 else: skin(control,size)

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
 modal.color = Color("0b051fd0")
 for edge in [Rect2(0,-400,540,400),Rect2(0,960,540,400)]:
  var strip:=ColorRect.new()
  strip.color=modal.color
  strip.position=edge.position
  strip.size=edge.size
  strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  modal.add_child(strip)
 modal.hide()
 var panel := Panel.new()
 place(panel,modal,Rect2(22,76,496,806),18)
 var style := StyleBoxFlat.new()
 style.bg_color = Color(DARK,.55)
 panel.add_theme_stylebox_override("panel",style)
 title(panel,Rect2(26,23,446,34),"NOTE",44,YELLOW)
 place(summary,panel,Rect2(26,70,446,64),20)
 place(note,panel,Rect2(26,336,444,166),21)
 note.placeholder_text="What happened here?"
 note.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 var edit_style:=style.duplicate()
 edit_style.bg_color=Color(CYAN,.12)
 edit_style.border_width_bottom=3
 edit_style.border_color=CYAN
 edit_style.set_content_margin_all(12)
 note.add_theme_stylebox_override("normal",edit_style)
 title(panel,Rect2(26,522,448,75),"Sends the marked frame, note, game state,\ninput replay and frame times.",17,Color("bfd1e4"))
 place(status,panel,Rect2(26,599,448,70),17)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 status.add_theme_color_override("font_color",Color("ffbe62"))
 place(resume,panel,Rect2(26,706,184,66),20)
 resume.text="Cancel"
 resume.pressed.connect(close)
 place(send,panel,Rect2(220,706,250,66),20)
 send.text="Send"
 send.add_theme_color_override("font_color",Color("7dff9a"))
 resume.add_theme_color_override("font_color",Color("ff6f7d"))
 send.pressed.connect(submit)
 place(markup.preview,panel,Rect2(26,143,99,176),16)
 markup.preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 markup.preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 title(panel,Rect2(146,161,320,32),"Screenshot attached",20,CYAN)
 tool(panel,annotate,"Draw on screenshot",Rect2(146,214,310,68),edit)
 place(editor,modal,Rect2(0,0,540,960),16)
 editor.color=DARK
 editor.hide()
 title(editor,Rect2(50,17,470,35),"Drag on the frame to mark a spot",21,CYAN)
 place(markup,editor,Rect2(45,62,450,800),18)
 markup.clip_contents=true
 tool(editor,arrow,"Arrow",Rect2(8,880,112,64),choose.bind(false))
 tool(editor,box,"Box",Rect2(126,880,94,64),choose.bind(true))
 tool(editor,Button.new(),"Undo",Rect2(226,880,92,64),markup.undo)
 tool(editor,Button.new(),"Clear",Rect2(324,880,92,64),markup.clear)
 tool(editor,Button.new(),"Done",Rect2(422,880,110,64),done)


func reset_samples():
 samples.clear()
 last=0
 index=0

# How the run felt, by situation: frames, seconds, and frames that were late.
var pace:={}
func tally(b,dt:float):
 if dt>.25: return
 var where:="overdrive" if b.hero==0 and b.boost>0 else "black hole" if b.well_open() else "boss" if b.boss>0 else "wave"
 var row:Array=pace.get(where,[0,0.0,0])
 pace[where]=[row[0]+1,row[1]+dt,row[2]+int(dt>.022)]

func paces()->Dictionary:
 var out:={}
 for where in pace: out[where]={"fps":roundi(pace[where][0]/maxf(.001,pace[where][1])),"late":snappedf(100.0*pace[where][2]/pace[where][0],.1),"seconds":roundi(pace[where][1])}
 return out

func frame(b=null):
 var now:=Time.get_ticks_usec()
 if last and b!=null: tally(b,(now-last)/1e6)
 if last:
  if samples.size()<180:
   samples.append(now-last)
  else:
   samples[index]=now-last
   index=(index+1)%180
 last=now

# Everything a recording needs to be replayed and compared.
func describe(game)->Dictionary:
 var b=game.b
 var state={"reach":game.Formation.REACH,"rails":b.rails,"rail_lane":b.rail_lane,"rail_time":b.rail_time,"lane":b.lane,"x":game.x,"seconds":b.time,"squad":b.recruits,
  "hp":b.health,"kills":b.kills,"enemies":b.alive(),
  "front":b.threats[b.head] if b.threats.size()>b.head else null,
  "strike_left":b.strike_left,"boss_hp":b.boss,"boss_y":b.boss_y,"charge":b.charge,"boost":b.boost,
  "cache_hp":b.cache_hp,"cache_number":b.cache_number,"small_hp":b.small_hp,"result":b.result}
 if b.belt:
  state.conveyor=b.belt.snapshot()
  state.smart_targets=b.belt.smart_targets
  state.engage_y=b.engage_y
  state.assault=b.assault
  state.stages=b.stages
  state.level=b.level
  if not game.level_changes.is_empty(): state.merge({"level_changes":game.level_changes.duplicate(),"first_level":game.first_level})
  if not game.continues.is_empty(): state.continues=game.continues.duplicate()
  state.stage=b.stage
  state.hazards=b.hazards
  state.fierce=b.fierce
  state.second_wind=b.second_wind
  state.hive=b.hive
  state.yard=b.yard
  state.shop=b.shop
  state.guns=b.guns
  state.drops=b.drops
  state.fair=b.fair
  state.bites=b.bites
  state.swift=b.swift
  state.payout=b.payout
  state.brews=b.brews
  state.wears=b.wears
  state.rally=b.rally
  state.walks_in=b.walks_in
  state.warded=b.warded
  state.elites=b.elites
  state.showy=b.showy
  state.keen=b.keen
  state.solid=b.solid
  state.straight=b.straight
  state.patient=b.patient
  state.sparing=b.sparing
  state.orderly=b.orderly
  state.punctual=b.punctual
  state.fairer=b.fairer
  state.taps_boss=b.taps_boss
  state.slow=b.slow
  state.late_gates=b.late_gates
  state.one_ward=b.one_ward
  state.grabs=b.grabs
  state.duels=b.duels
  state.squadrons=b.squadrons
  state.hires=b.hires
  state.step_back=b.step_back
  state.mild=b.mild
  state.unbeaten=b.unbeaten
  state.invincible=b.invincible
  state.opening=b.opened_as
  state.manual=b.manual
  state.foes=b.foes.snapshot()
  state.powers=Array(b.powers.owned)
  state.strikes=b.powers.strikes
  if b.fierce: state.score=b.score()
  state.wall=b.powers.wall
 if game.battlefield and b.hazards: state.taps=Marshalls.raw_to_base64(game.taps)
 if game.battlefield: state.steering=Marshalls.raw_to_base64(game.run_goals)
 if game.dev_used: state.dev=true # test menu: a replay cannot repeat it
 if game.battlefield: state.rows=Marshalls.raw_to_base64(game.row_goals)
 return state

# On the web the page has its own form for notes. Typing there never waits
# for the engine, which rests until the form closes.
var page_done:JavaScriptObject
func hand_to_page(frame:Image)->bool:
 if not OS.has_feature("web"): return false
 var form=JavaScriptBridge.get_interface("belleNotes")
 if form==null or not form.ready: return false
 page_done=JavaScriptBridge.create_callback(_page_closed)
 modal.modulate.a=0
 modal.show()
 OS.low_processor_usage_mode=true
 form.open(Marshalls.raw_to_base64(frame.save_jpg_to_buffer(.86)),JSON.stringify(report),page_done)
 return true

func _page_closed(_arguments):
 OS.low_processor_usage_mode=false
 modal.hide()
 modal.modulate.a=1
 last=0

func open(game):
 capturing=true
 # Wait for this exact simulation tick to render without any panel on top.
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 var frame:=get_viewport().get_texture().get_image()
 capturing=false
 if frame==null or frame.is_empty():
  push_error("Game frame capture failed")
  return
 if frame.get_width()!=540: frame.resize(540,960,Image.INTERPOLATE_LANCZOS)
 frame.convert(Image.FORMAT_RGB8)
 markup.load_frame(frame)
 choose(false)
 annotate.text="Draw on screenshot"
 annotate.disabled=false
 var b=game.b
 var ordered:=samples.slice(index)+samples.slice(0,index)
 var sorted:=ordered.duplicate()
 sorted.sort()
 var total:=0
 for us in ordered: total+=us
 var fps:=roundi(1000000.0*ordered.size()/maxi(total,1))
 var peak:=roundi(sorted[-1]/1000.0) if total else 0
 var state:=describe(game)
 var hero:String=game.PILOTS[game.selected]
 report={"nonce":Crypto.new().generate_random_bytes(16).hex_encode(),"build":Built.NAME,
  "hero":hero,"state":state,"tick":game.history.size(),"inputs":game.history.get_string_from_ascii(),
  "platform":OS.get_name(),"viewport":str(get_viewport().size),
  "quality":game.quality.step,"busy_us":game.busy_us,"frames":{"recent_us":ordered,"fps":fps,"max_ms":peak},"pace":paces()}
 summary.text="%s   /   %.1fs   /   %d enemies   /   %d allies\n%d FPS recent   ·   %d ms slowest frame   ·   build %s" % [hero,b.time,state.enemies,b.recruits,fps,peak,Built.NAME]
 if game.battlefield: report["renderer"]="bridge-3d" if game.in_3d() else "bridge-2d"
 if hand_to_page(frame): return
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
 markup.clear()
 markup.source=null
 markup.preview.texture=null
 last=0
 note.release_focus()
 report.clear()

func submit():
 if sent or send.disabled: return
 if note.text.strip_edges().is_empty() or note.text.length()>1000:
  status.text="Enter a comment of 1 to 1,000 characters."
  return
 var image:Image=markup.bake()
 var png:=image.save_png_to_buffer()
 while png.size()>300000 and image.get_width()>196:
  image.resize(image.get_width()*3/4,image.get_height()*3/4,Image.INTERPOLATE_LANCZOS)
  png=image.save_png_to_buffer()
 if png.is_empty() or png.size()>300000:
  status.text="Screenshot failed. Cancel and try again."
  return
 report.screenshot=Marshalls.raw_to_base64(png)
 report.mark_count=markup.marks.size()
 annotate.disabled=true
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
  status.text="Comment #%d delivered." % int(response.id)
  send.hide()
  resume.text="Resume"
 else:
  status.text="Delivery unconfirmed. Retry or cancel to resume."
  send.disabled=false
  annotate.disabled=false
  note.editable=true
