# Breakwater · 3D test branch of the game

Run `bash tools/bridge3d/build.sh` from the repository root with Godot 4.7.2 and web export templates. The script copies the existing gameplay, input and feedback code into an isolated build folder, imports the model, verifies replay parity and exports to build/web/bridge/. Serve build/web and visit /bridge/. The original game at / stays independent. The script prints its staging directory. Keep private assets and reports outside the served directory.

Tap or drag to run to any horizontal position across the bridge. On PC hold A/D or arrows and release to stop, or click a destination. Recruits trail behind the commander and cross track markings as they catch up. Aim for the left or right conveyor to earn rewards. Each item carries its own reward and health. The brackets follow it until it breaks or moves past firing range. A missed item keeps moving. Empty lanes redirect fire to the horde. Left adds recruits. Right adds more recruits, doubles the squad, heals the commander or recharges her ability. At full squad the last pickups travel offscreen while the tracks switch to boss bonuses. Tap the portrait or bottom bar or press Space for the ability. C or Comment freezes the game for a private screenshot report. G during play or the graphics button under Pause switches rendering modes with the same simulation. The extra mode is useful for diagnosis. The performance target applies to the 3D mode.

Vega uses the temporary Sunset GLB. Nyx uses a separate 3,736-triangle model split into 12 rigid meshes with twin tails, a split coat and a twin-rail cannon. Both are provisional silhouette studies with a shared cel shader. The 3D hero studies use rigid transforms. Vega has a jointed torso and braid, with a two-segment leg solve and independent ankle rotation during lane changes. Nyx shares the leg solver. Her spine carries the cannon while her coat panels and twin tails swing independently. The march shader animates individual enemies and allies on the battle clock.

Regenerate Nyx with Node 24 using `node tools/vega-lab/nyx.js` after installing the locked vega-lab dependencies. This writes `tools/bridge3d/nyx.glb`. The mesh faces negative Z. Check the muzzle offset in tools/bridge3d/bridge.gd if changing the rail length or camera. The parity test checks finite vertices, foot lift and planting, midair reversals, muzzle projection and commander visibility.

## Loopback video experiment

This is a single-client engineering measurement with a 90-second timeout. No public hosting, authentication, session isolation, audio, comments or internet transport. Only use on an isolated test host. Never forward these ports.

1. Copy stream.gd to the staging directory's stage/ folder after the game export. Use an isolated Python environment with av 16.1.0, numpy and aiohttp. Run `python3 tools/bridge3d/video.py`.
2. In a virtual display run `xvfb-run -a godot --path STAGING_DIRECTORY --audio-driver Dummy --disable-vsync --resolution 540x960 --max-fps 60 --print-fps -s stage/stream.gd -- --raw`. Append `--crowded` for a synthetic start with 2048 enemies and 256 recruits. The real battle continues to eliminate and spawn units.
3. Open http://127.0.0.1:19763/ in Chromium locally with WebGL disabled. Tap a lane or use arrows. The stats show average decoded frames and compressed payload rate, excluding transport overhead. Stop the Python process when finished.
4. For the JPEG baseline omit --raw, omit the Python encoder and serve client.html on a localhost static server. The baseline and H.264 tests both use the same native viewport.

The server reads back the viewport, streams raw RGB over loopback and encodes H.264 in software. This pipeline needs bounded queues under network pressure, latency measurement, authentication and per-player isolation before any remote trial. Test the final models and animation on actual devices and networks. No physical phone or GPU performance is inferred from these results.

For the isolated sustained-load test, see [benchmark instructions and measurements](BENCHMARK.md). Neither the synthetic crowd nor simulated link affects the playable web build.
