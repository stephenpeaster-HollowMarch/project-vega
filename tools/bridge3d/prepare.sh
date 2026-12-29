set -eu
cd "$(dirname "$0")/../.."
out=$(mktemp -d "$PWD/build/bridge.XXXXXX")
mkdir -p "$out/stage" "$out/build/web"
touch "$out/build/.gdignore"
cp -r assets src tests project.godot export_presets.cfg "$out/"
cp tools/bridge3d/{vega.glb,nyx.glb,bridge.gd,footwork.gd,cel.gdshader,march.gdshader,supply.gdshader,ground.gdshader,conveyor.gdshader,slat.gdshader,allies_hit.png,film.gdshader,film.gd,goods.gdshader,goods.png,turns.png,beam.gdshader,join.gdshader,join.png,joiners.gd,danger.gdshader,danger.gd,haven.gdshader,light.gdshaderinc,siege.gdshader,cast.gdshader,siege.gd,siege.png,hive.gd,hive.gdshader,hive.png,shade.gdshader,holo.gdshader,sword.gd,sword.gdshader,sword.json,sword_rise.ogv,sword_wait.ogv,sword_chop.ogv,sword_sweep.ogv,sword_charge.ogv,vega_play.png,vega_scene.png,vega_film.json,nyx_play.png,nyx_scene.png,nyx_film.json,vega_bare.png,nyx_bare.png,vega_drop.png,nyx_drop.png,drop.gd,drop.gdshader,runway.gd,runway.gdshader,wreck.gd,wreck.gdshader,barrier.gd,barrier.gdshader,pool.gdshader,laser.gdshader,barriers.png,island.png,surf.gdshader,dreadnought.glb,dreadnought_parts.glb,dreadnought.gd,puppet.gd,stalker.gd,gate.gdshader,power_icons.png,walker.glb,runner.glb,sway.gd,heroine.gdshader,skirt.gdshader,thresher.glb,thresher.gd,queen.glb,queen.gd,queen.gdshader,raiders.png,allies.png,crowd.gdshader,heroine.gd} "$out/stage/"
if command -v python3 >/dev/null; then python3 tools/bridge3d/pack_parts.py "$out/stage"; fi
cp tools/bridge3d/{parity,input,trim_check,queen_check,record}.gd "$out/tests/"
printf '\n[bullet_belles]\nbridge_3d=true\n' >> "$out/project.godot"
# Only for the film bridge, where both models are permanently hidden.
if [ "${BELLES_FILM_RIGS:-0}" = 1 ]; then
  grep -Fxq ' feet.model.hide()' "$out/stage/bridge.gd"
  grep -Fxq ' nyx_feet.model.hide()' "$out/stage/bridge.gd"
  cp tools/bridge3d/rig_import.gd "$out/stage/"
  for model in vega nyx; do
    printf '[params]\n\ngltf/embedded_image_handling=0\nimport_script/path="res://stage/rig_import.gd"\n' > "$out/stage/$model.glb.import"
  done
fi
echo "$out"
