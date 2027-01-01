# Stage texture residency

Profiled the 08f58be Web build with Godot 4.7.2 and Chromium software WebGL.
The staged loader recorded Godot texture memory after each resource in
`stage/parts.json`. The figures below are allocation deltas in MiB. They
exclude pack storage and browser process overhead. First use comes from
the game code. Timing varies with play and recorded runs.

| Resource | MiB | First use or reason to keep it |
| --- | ---: | --- |
| turns.png | 80 | Opening conveyor pickups use the rotating frames in goods.gdshader. |
| body skin and four joint textures | 29 | Sword body preparation during the first boss gun phase, before the second wind. The skin alone is 16. |
| allies.png and raiders.png | 29 | Setup reads the 27 and 2 MiB originals once to make mipmapped crowd sheets. Only the copies are drawn. |
| allies_cheer.png | 27 | Squad celebration after a boss or during Continue, including the landing step. Separate recovery work covers this sheet. |
| siege.png and siege_low.png | 36.33 | Shared by boss effects and thrown squad dust. A hit can need these before the first boss. |
| goods.png | 18.42 | Opening conveyors. |
| ash.png | 12 | First enemy burned by the fire pickup. |
| hive.png | 10.67 | Green fallback. Default crimson mode never selects it. |
| hive_crimson.png | 10.67 | Queen attacks in wave 2. |
| troops.png | 10.67 | Special troops from wave 2 onward. |
| yard.png | 10.67 | Wave 3 yard effects. |
| allies_hit.png | 10.67 | First squad member thrown by a hit. |
| flame.png, puffs_toon.png and tongues.png | 20 | Fire pickup stream, smoke and flames. Puffs also serve impact effects. |
| march2.png and march3.png | 4 | 2 each at the corresponding wave change. |

Keep the two crowd sources in the staged loading order. A temporary reference
in `stage_held` lasts through bridge construction. Let it expire when the
loader clears that array. Load the green alternative only if selected. These
changes avoid moving work into a combat frame. Before delaying the sword or
later wave textures, measure the cost at the proposed earlier warmup point,
including direct wave jumps.

## Linear memory

Both observed WebAssembly growth calls during staging happened inside the
load of turns.png. Memory went from 1840 to 2293 to 3257 pages of 64 KiB
(115, 143.31 and 203.56 MiB). This measures capacity and does not identify
each temporary allocation. The runtime keeps the larger capacity after load.

The single-threaded Web export reads pack bytes synchronously from MEMFS.
Sharing the loader buffer avoids a copy but still retains that buffer.
A browser Blob or IndexedDB value cannot replace MEMFS contents directly.
A disk-backed experiment would need a worker with synchronous file access
and an engine filesystem adapter, or a different pack loading strategy.

## Verification

In the same 270 × 480 Web fixture, after stage construction and before
starting Wave 1, Godot reported 584.29 MiB with the original scripts and
544.63 MiB with this patch. The difference matches the three source sheets.
The two bound crowd textures retained their dimensions, mip counts and
pixel data hashes. Nine seeded opening samples matched through tick 64.
A separate headless check selected the default crimson and alternate green
textures. This test measures retained textures after setup. Peak process
memory and physical phone performance remain unverified.
