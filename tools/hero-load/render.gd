extends "res://stage/check.gd"

var trace

func _ready():
 trace=JavaScriptBridge.get_interface("renderTrace")
 super._ready()

func before_render():
 trace.begin_draw()
 super.before_render()

func sample_opening():
 if not finished: trace.end_draw(phase,playing,b.time)
 super.sample_opening()
