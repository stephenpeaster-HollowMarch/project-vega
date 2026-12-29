# Generated character models

Stephen approved spending on RFab for these. Each source picture was drawn from the approved Sunbreak or Vega v04 art with Nano Banana 3, then built in RFab 3D Studio (Tripo). Vega's own views are in `art/characters/vega/v05-3d`.

| Source | Game file in tools/bridge3d | Notes |
| --- | --- | --- |
| Vega front, right and back views | vega.glb | Rigged, `fire` and `run` clips. Skin and jacket colours were corrected toward v04. Her face is not ready for close-ups. |
| raider-source.png, raider.glb | raiders.png, allies.png | `tools/soldier-bake` renders eight frames per row at the game's 14° pitch. Allies are the same soldier recoloured blue. |
| boss-source.png | dreadnought.glb, dreadnought_parts.glb | The skinned body with a `walk` clip plays the fight. The parts file supplies his material and the six pieces he breaks into. |
| cannon-source.png | cannon.glb | Vega's plasma cannon. |

Files from the service need `gltf-transform dequantize` before Godot can open them.
