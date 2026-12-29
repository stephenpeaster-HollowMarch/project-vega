set -eu
cd "$(dirname "$0")/../.."
out=$(mktemp -d "$PWD/build/bridge.XXXXXX")
mkdir -p "$out/stage" "$out/build/web"
touch "$out/build/.gdignore"
cp -r assets src tests project.godot export_presets.cfg "$out/"
cp tools/bridge3d/{vega.glb,nyx.glb,bridge.gd,footwork.gd,cel.gdshader,march.gdshader,supply.gdshader,ground.gdshader,conveyor.gdshader,slat.gdshader,allies_hit.png,film.gdshader,film.gd,goods.gdshader,goods.png,danger.gdshader,danger.gd,vega_play.png,vega_scene.png,vega_film.json,island.png,surf.gdshader,cannon.glb,dreadnought.glb,dreadnought.gd,puppet.gd,stalker.gd,gate.gdshader,power_icons.png,walker.glb,runner.glb,sway.gd,heroine.gdshader,skirt.gdshader,thresher.glb,thresher.gd,queen.glb,queen.gd,queen.gdshader,raiders.png,allies.png,crowd.gdshader,heroine.gd} "$out/stage/"
python3 tools/bridge3d/stage_hull.py "$out"
cp tools/bridge3d/{parity,input,trim_check,queen_check,record,run_driver,crowd_check,hd_cost,practice}.gd "$out/tests/"
printf '\n[bullet_belles]\nbridge_3d=true\n' >> "$out/project.godot"
echo "$out"
