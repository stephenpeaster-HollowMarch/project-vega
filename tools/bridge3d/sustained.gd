extends "res://src/main.gd"

# Synthetic replenishment for this fixture only. Run the real battle tick, then
# reset spacing and wrap the front to maintain constant render load.
func _physics_process(dt):
 if not playing: return
 if b.time==0:
  b.recruits=256
  for i in 2048: b.threats.append(695.0-i*0.28)
 super._physics_process(dt)
 b.recruits=256
 b.threats.resize(b.head+2048)
 # Wrap formations as they pass the defense line. Keep the entire bridge full.
 var front:=695.0+fposmod(b.time*84,14)
 for i in 2048: b.threats[b.head+i]=front-i*0.28
