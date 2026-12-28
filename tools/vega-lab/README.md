# Vega 3D studies

Run `npm ci` in this directory and then `bash build.sh`. Serve build/web via HTTP and visit /vega/. This standalone Three.js inspection tool has no dependency on the main game's simulation. The Godot export does not include its source.

Drag to orbit and pinch or scroll to zoom. Compare Sunset, Arcade and Facet at the same camera angle. Save GLB exports the selected rigid-part model in its studio orientation. Test imports from the repository root with `godot --headless -s tools/vega-lab/validate.gd -- /absolute/path/to/Vega-*.glb`.

Test horde uses one GPU-instanced crowd draw with a looping vertex shader. Count is total simulated instances on the bridge, including those outside the camera. FPS measures the viewer, not Godot combat performance. No combat logic, pathfinding, skinning or per-enemy physics runs here.

## Art status

All three procedural meshes are disposable proportion and scale studies. Their joint groups are rigid and have no skin weights, blend shapes or production animation. The approved identity remains v04/vega.png. The new look-dev/finish-study.png was generated with ImageGen using that sheet as the sole reference. Its left, middle and right illustrations compare cel, hybrid and cinematic materials independently of the three geometry studies.

Next review a sculpted head and shoulders in neutral light from front, profile, three-quarter and rear. Check the grin and neutral expression under a moving light in Godot. Validate the face, braid silhouette and garment construction before producing a full body and lower-detail gameplay mesh.
