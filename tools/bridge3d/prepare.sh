set -eu
cd "$(dirname "$0")/../.."
out=$(mktemp -d "$PWD/build/bridge.XXXXXX")
mkdir -p "$out/stage" "$out/build/web"
touch "$out/build/.gdignore"
cp -r assets src tests project.godot export_presets.cfg "$out/"
cp tools/bridge3d/{vega.glb,nyx.glb,bridge.gd,footwork.gd,cel.gdshader,march.gdshader,supply.gdshader,ground.gdshader,conveyor.gdshader,slat.gdshader,allies_hit.png,allies_cheer.png,gate.png,fortress.gdshader,coins.gd,signs.gd,signs.gdshader,brass.gd,brass.gdshader,brass_shade.gdshader,brass_way.gdshaderinc,coins.gdshader,coin_shade.gdshader,gold.gdshaderinc,digit.gdshader,gold.glb,gold_sky.png,coin_relief.png,vega_hip.png,nyx_hip.png,film.gdshader,film.gd,goods.gdshader,goods.png,turns.png,beam.gdshader,join.gdshader,join.png,joiners.gd,danger.gdshader,danger.gd,haven.gdshader,light.gdshaderinc,siege.gdshader,cast.gdshader,siege.gd,siege.png,siege_b.png,siege_c.png,power.png,hive_toon.png,hive_crimson.png,hive_violet.png,puffs_toon.png,flame.png,tongues.png,flame.gdshader,ash.png,ash.gd,ash.gdshader,hive.gd,hive.gdshader,hive.png,yard.gd,troops.gd,lamps.gd,troop.gdshader,troops.png,march2.png,march3.png,yard.png,blade.gdshader,shade.gdshader,holo.gdshader,sword.gd,sword.gdshader,sword_edge.gdshader,sword.json,sword_rise.ogv,sword_wait.ogv,sword_chop.ogv,sword_sweep.ogv,sword_charge.ogv,vega_play.png,vega_stance.png,vega_stance.json,vega_run.png,vega_run.json,vega_fall.png,vega_fall.json,vega_scene.png,vega_film.json,nyx_play.png,nyx_scene.png,nyx_film.json,vega_bare.png,nyx_bare.png,vega_start.png,vega_start.json,nyx_start.png,nyx_start.json,vega_drop.png,nyx_drop.png,drop.gd,drop.gdshader,runway.gd,runway.gdshader,wreck.gd,wreck.gdshader,barrier.gd,barrier.gdshader,train.gdshader,train_loco.glb,train_wagon.glb,wall.gd,wall_pylon.glb,wall_box.glb,wall_glass.jpg,wall_iron.gdshader,wall_light.gdshader,iron.gdshaderinc,drum.gdshader,drum_skin.jpg,drum_cap.jpg,under.gdshader,jet.gd,jet.gdshader,surge.gd,surge.gdshader,surge.png,pool.gdshader,laser.gdshader,barriers.png,island.png,surf.gdshader,dreadnought.glb,dreadnought_parts.glb,dreadnought.gd,puppet.gd,stalker.gd,gate.gdshader,power_icons.png,walker.glb,runner.glb,sway.gd,heroine.gdshader,skirt.gdshader,thresher.glb,thresher.gd,queen.glb,queen.gd,queen.gdshader,raiders.png,allies.png,crowd.gdshader,crowd_depth.gdshader,crowd_body.gdshaderinc,heroine.gd} "$out/stage/"
if command -v python3 >/dev/null; then python3 tools/bridge3d/pack_parts.py "$out/stage"; fi
# The sharp Vega is still switched off (film.sharp): nobody downloads her until
# Stephen has picked her. SHARP=1 packs her.
# The same for the drawn tracers and hits (embers.painted) and the other explosions (siege.look): TOON=1 packs them.
[ "${TOON:-0}" = 1 ] || rm -f "$out"/assets/ui/gunfire_* "$out"/stage/siege_[bc].* "$out"/stage/power.* "$out"/stage/hive_toon.* "$out"/stage/hive_violet.*
[ "${SHARP:-0}" = 1 ] || rm -f "$out"/stage/vega_stance.* "$out"/stage/vega_run.* "$out"/stage/vega_fall.*
cp tools/bridge3d/{parity,input,trim_check,queen_check,record}.gd "$out/tests/"
printf '\n[bullet_belles]\nbridge_3d=true\n' >> "$out/project.godot"
echo "$out"
