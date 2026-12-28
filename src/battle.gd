extends RefCounted

# Order of columns: recruits, horde, supply cache.
# Temporary loadouts for comparing sustained fire and burst damage.
enum Hero { VEGA, NYX }
var hero: Hero
var lane := 1
var recruits := 0
var health := 5
var time := 0.0
var charge := 0.0
var boost := 0.0
var head := 0
var threats: Array[float] = []
var boss := 0.0
var boss_y := 112.0
var result := ""
var kills := 0
var wave := 0.0
var volley := 0.0
var small_hp := 3
var cache_hp := 72
var cache_number := 0
var flash := 0.0
var target := 0.0
var fired_lane := 1


func _init(selected: Hero = Hero.VEGA):
 hero = selected

func activate():
 if result == "" and charge >= 1:
  if hero == Hero.VEGA:
   boost = 5
  else:
   # Repulse moves enemies back without changing their order.
   for i in range(head,threats.size()):
    threats[i] = maxf(115, threats[i] - 330)
   if boss > 0:
    boss_y = maxf(112, boss_y - 160)
   boost = 0.35
  charge = 0

func reward() -> String:
 return "+33" if cache_number % 2 == 0 else "×2"

func shoot():
 var damage := 1 + mini(recruits, 4) + maxi(0,recruits-4) / 4
 if hero == Hero.NYX:
  damage *= 2
 flash = 0.075
 fired_lane = 1 if recruits == 256 else lane
 target = 327
 if lane == 0 and recruits < 256:
  small_hp -= damage
  if small_hp <= 0:
   recruits += 1
   small_hp = 3 + recruits * 2
 elif lane == 2 and recruits < 256:
  cache_hp -= damage
  if cache_hp <= 0:
   recruits = mini(256,recruits + 33 if reward() == "+33" else recruits * 2)
   cache_number += 1
   cache_hp = 85 + 12 * recruits
 else:
  target = threats[head] if head < threats.size() else boss_y if boss > 0 else 115.0
  var hit := mini(damage, threats.size()-head)
  head += hit
  kills += hit
  damage -= hit
  if boss > 0:
   boss = maxf(0, boss - damage)
   if boss == 0:
    result = "Bridge secured"

func tick(dt: float):
 if result != "":
  return
 time += dt
 flash -= dt
 boost = maxf(0, boost - dt)
 charge = minf(1, charge + dt / 25)
 if time < 72:
  wave += dt * (3.0 + time * 1.2 + maxf(0, sin(time * 0.6)) * time)
  while wave >= 1:
   threats.append(115)
   wave -= 1
 elif boss == 0:
  boss = 5300
 for i in range(head,threats.size()):
  threats[i] += dt * 84
 if boss > 0:
  boss_y += dt * 33
 volley -= dt
 if volley <= 0:
  shoot()
  volley += 1.0 / (3 if hero == Hero.NYX else (18 if boost > 0 else 6))
 while head < threats.size() and threats[head] >= 710:
  head += 1
  if recruits > 0:
   recruits -= 1
  else:
   health -= 1
   if health <= 0:
    result = "Vega fell"
    return
 if head == threats.size():
  threats.clear()
  head = 0
 elif head >= 256 and head*2 >= threats.size():
  threats = threats.slice(head)
  head = 0
 if boss_y >= 710 and boss > 0:
  result = "Boss broke through"
