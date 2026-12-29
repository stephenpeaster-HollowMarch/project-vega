set -eu
cd "$(dirname "$0")/../.."
out=$(mktemp -d "$PWD/build/bridge.XXXXXX")
mkdir -p "$out/stage" "$out/build/web"
touch "$out/build/.gdignore"
cp -r assets src tests project.godot export_presets.cfg "$out/"
cp tools/bridge3d/{vega.glb,nyx.glb,bridge.gd,footwork.gd,cel.gdshader,march.gdshader,supply.gdshader,ground.gdshader,conveyor.gdshader,slat.gdshader,allies_hit.png,film.gdshader,film.gd,goods.gdshader,goods.png,beam.gdshader,join.gdshader,join.png,joiners.gd,danger.gdshader,danger.gd,haven.gdshader,siege.gdshader,cast.gdshader,siege.gd,siege.png,holo.gdshader,vega_play.png,vega_scene.png,vega_film.json,nyx_play.png,nyx_scene.png,nyx_film.json,wreck.gd,wreck.gdshader,barrier.gd,barrier.gdshader,pool.gdshader,laser.gdshader,barriers.png,island.png,surf.gdshader,cannon.glb,dreadnought.glb,dreadnought_parts.glb,dreadnought.gd,puppet.gd,stalker.gd,gate.gdshader,power_icons.png,walker.glb,runner.glb,sway.gd,heroine.gdshader,skirt.gdshader,thresher.glb,thresher.gd,queen.glb,queen.gd,queen.gdshader,raiders.png,allies.png,crowd.gdshader,heroine.gd} "$out/stage/"
cp tools/bridge3d/{parity,input,trim_check,queen_check,record}.gd "$out/tests/"
printf '\n[bullet_belles]\nbridge_3d=true\n' >> "$out/project.godot"
# Opt in only for the film-backed player. Art and full mesh checks need
# the default import. Godot 4.7 option 0 discards embedded image data.
if [ "${BELLES_RIG_ONLY:-0}" = 1 ]; then
  cp tools/startup-profile/check_import.gd "$out/tests/"
  for model in vega nyx; do
    printf '[params]\n\ngltf/embedded_image_handling=0\n' > "$out/stage/$model.glb.import"
  done
fi
echo "$out"
