set -eu
cd "$(dirname "$0")/../.."
out=$(mktemp -d "$PWD/build/bridge.XXXXXX")
mkdir -p "$out/stage" "$out/build/web"
touch "$out/build/.gdignore"
cp -r assets src tests project.godot export_presets.cfg "$out/"
cp tools/bridge3d/{vega.glb,nyx.glb,bridge.gd,footwork.gd,cel.gdshader,march.gdshader,supply.gdshader,ground.gdshader,conveyor.gdshader,slat.gdshader,allies_hit.png,film.gdshader,film.gd,goods.gdshader,goods.png,turns.png,beam.gdshader,join.gdshader,join.png,joiners.gd,danger.gdshader,danger.gd,haven.gdshader,light.gdshaderinc,siege.gdshader,cast.gdshader,siege.gd,siege.png,holo.gdshader,vega_play.png,vega_scene.png,vega_film.json,nyx_play.png,nyx_scene.png,nyx_film.json,vega_bare.png,nyx_bare.png,vega_drop.png,nyx_drop.png,drop.gd,drop.gdshader,runway.gd,runway.gdshader,wreck.gd,wreck.gdshader,barrier.gd,barrier.gdshader,pool.gdshader,laser.gdshader,barriers.png,island.png,surf.gdshader,cannon.glb,dreadnought.glb,dreadnought_parts.glb,dreadnought.gd,puppet.gd,stalker.gd,gate.gdshader,power_icons.png,walker.glb,runner.glb,sway.gd,heroine.gdshader,skirt.gdshader,thresher.glb,thresher.gd,queen.glb,queen.gd,queen.gdshader,raiders.png,allies.png,crowd.gdshader,heroine.gd} "$out/stage/"
cp tools/bridge3d/{parity,input,trim_check,queen_check,record}.gd "$out/tests/"
printf '\n[bullet_belles]\nbridge_3d=true\n' >> "$out/project.godot"
# Import the same mip chains once and avoid Web GPU readbacks.
for sheet in allies raiders; do
  printf '[params]\n\nmipmaps/generate=true\n' > "$out/stage/$sheet.png.import"
done
trim=$(godot --headless -s tools/bridge3d/measure_trim.gd -- "$out/stage/raiders.png" | grep "^raider_trim=")
echo "$trim" | grep -Eq "^raider_trim=[0-9]+$"
echo "$trim" >> "$out/project.godot"
echo "$out"
