extends SceneTree
const Game=preload("res://src/main.gd")
const Menu=preload("res://src/pause_menu.gd")
var g

func key(code:int):
 var e:=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g._input(e)
func press(at:Vector2,down:=true):
 var e:=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=down
 e.position=at
 g._input(e)
func drag(at:Vector2):
 var e:=InputEventMouseMotion.new()
 e.position=at
 g._input(e)
func at(row:int)->Vector2: return g.break_menu.place(row).get_center()-Vector2(180,0)

func _init(): call_deferred("run")
func run():
 g=Game.new()
 g.save_records=false
 root.add_child(g)
 g.set_physics_process(false)
 g.menu.hide()
 g.select(0)
 g.steer(Vector2(270,700),true)
 g.lesson.done=true
 for i in 30: g._physics_process(1.0/60)
 g.set_break(true)
 assert(g.paused and g.break_menu.page=="")
 press(at(1))
 assert(g.break_menu.page=="settings")
 press(at(0))
 assert(g.break_menu.page=="game")
 # The difficulty changes at once and is written into the recording.
 var before:int=g.level
 press(at(0))
 assert(g.level==(before+1)%3 and g.b.level==g.level and g.level_changes.size()==1)
 press(at(1))
 assert(not g.films)
 press(at(1))
 assert(g.films)
 key(KEY_ESCAPE)
 assert(g.break_menu.page=="settings" and g.paused)
 key(KEY_DOWN)
 key(KEY_ENTER)
 assert(g.break_menu.page=="sound")
 # A finger drags the music down, the keys move the effects.
 press(Vector2(Menu.BAR.position.x+Menu.BAR.size.x*.5,at(0).y))
 assert(absf(g.sound.music_level-.5)<.03)
 drag(Vector2(0,at(0).y+200))
 assert(g.sound.music_level==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
 press(Vector2(0,at(0).y),false)
 key(KEY_DOWN)
 for i in 3: key(KEY_LEFT)
 assert(absf(g.sound.effect_level-.7)<.03 and g.sound.music_level==0)
 key(KEY_ESCAPE)
 key(KEY_ESCAPE)
 assert(g.paused and g.break_menu.page=="")
 key(KEY_ESCAPE)
 assert(not g.paused)
 g.sound.set_levels(1,1)
 print("Passed settings: difficulty, films, volumes and the way back.")
 quit()
