#!/bin/bash
# Stores textures as Basis Universal, which each device unpacks to its own GPU format,
# at about a quarter of the memory. Run on a staged project after its first
# import. Sheets that scripts read back as images stay as they are.
set -e
cd "$1"
grep -q import_etc2_astc project.godot || sed -i 's/^\[rendering\]$/[rendering]\ntextures\/vram_compression\/import_s3tc_bptc=true\ntextures\/vram_compression\/import_etc2_astc=true/' project.godot
for file in stage/*_*-*-*-*-*.png.import stage/*_*-*-*-*-*.jpg.import stage/island.png.import stage/world_sky.jpg.import stage/world_strips.png.import stage/world_land.png.import stage/world_mist.png.import stage/world_turbine.png.import stage/world_sea_left?.png.import stage/world_sea_right?.png.import stage/allies_hit.png.import stage/allies_cheer.png.import stage/gate.png.import assets/arcade/coins.png.import stage/vega_hip.png.import stage/nyx_hip.png.import stage/vega_play.png.import stage/vega_stance.png.import stage/vega_run_?.png.import stage/vega_fall_?.png.import stage/vega_up_?.png.import stage/nyx_up_?.png.import stage/nyx_fall_?.png.import stage/nyx_run_?.png.import stage/nyx_hop_?.png.import stage/vega_turn_?.png.import stage/nyx_stance.png.import stage/vega_scene.png.import stage/nyx_play.png.import stage/nyx_scene.png.import stage/goods.png.import stage/turns.png.import stage/join.png.import stage/barriers.png.import stage/siege.png.import stage/siege_low.png.import stage/puffs_toon.png.import stage/flame.png.import stage/power.png.import stage/hive_toon.png.import stage/hive_crimson.png.import stage/hive_violet.png.import stage/tongues.png.import stage/ash.png.import stage/drum_skin.jpg.import stage/body_skin.jpg.import stage/body_sleeve.jpg.import stage/body_clamp.jpg.import stage/body_collar.jpg.import stage/drum_cap.jpg.import stage/gold_sky.png.import stage/train_loco_0.jpg.import stage/train_wagon_0.jpg.import stage/wall_pylon_0.jpg.import stage/wall_box_0.jpg.import stage/wall_glass.jpg.import stage/hive.png.import stage/yard.png.import stage/troops.png.import stage/march2.png.import stage/march3.png.import stage/vega_start.png.import stage/nyx_start.png.import stage/vega_bare.png.import stage/nyx_bare.png.import stage/vega_drop.png.import stage/nyx_drop.png.import; do
 [ -f "$file" ] || continue
 sed -i "s/^compress\/mode=.*/compress\/mode=${TEXTURE_MODE:-4}/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^compress\/rdo_quality_loss=.*/compress\/rdo_quality_loss=${RDO:-1.0}/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/" "$file"
done
# The commanders are painted frames now. Their old models only lend a skeleton
# and never show, so their textures shrink to almost nothing.
for file in stage/vega_*-*-*-*-*.import stage/nyx_*-*-*-*-*.import; do
 [ -f "$file" ] || continue
 sed -i "s/^process\/size_limit=.*/process\/size_limit=32/" "$file"
done
# Paintings that are only shown flat travel as WebP, a fraction of the size.
for file in assets/arcade/{cabinet,coin-turn,select}.png.import assets/arcade/stages.jpg.import assets/{vega-menu,nyx-menu,nyx-faces,vega-faces}.png.import assets/ui/{vega,nyx}_{ready,unleash,unleash_glass,unleash_light}.png.import; do
 [ -f "$file" ] || continue
 sed -i "s/^compress\/mode=.*/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.88/" "$file"
done
