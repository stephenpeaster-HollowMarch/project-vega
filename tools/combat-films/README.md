# First moving boss frames under squad fire

Use the 4c464cf Git object (claude/wave3-01), Git LFS objects, Godot
4.7.2 Web templates, Chromium and Playwright. Run from the repository
root and substitute the directory printed by the first command.

```bash
export CHROMIUM=/usr/bin/chromium
bash tools/combat-films/stage.sh
bash tools/combat-films/run.sh build/combat.XXXXXX
python3 tools/combat-films/results.py build/combat.XXXXXX/results.jsonl
```

The disposable stage uses the original Web bridge, materials, video
players and ten clips in the shield export. The old unshielded rise is
absent from prepare.sh. The probe forces only the film selection and
free-running playback target in Sword.show, counts emitted squad rounds
after muzzle culling and uses a synthetic battle driver. No production
files change. Players prepare one per sync while the boss has guns.
After 36 warmup frames the boss enters sword mode. Two fresh pages
request every film once, in opposite orders, to expose first-use costs.

Vega fires with 60 recruits, all 24 visible slots, full gunfire density,
a fixed centered formation and an unobstructed shot at the boss. The
driver advances battle time by 1/30 second per frame and fires six
volleys per simulated second through Battle.shoot, Gunfire.capture
and Embers.tick. It omits menus, audio, unrelated enemy spawns, the
full simulation and player input. These are synthetic clip transitions,
including normally non-firing moments, to hold the workload constant.

Ready means the first Godot post-draw callback with the requested film
shown, a nonempty player texture bound to the visible sword quad and
playback past the game's 0.03 s handoff threshold. This measures the
application's handoff, not when a pixel reaches the display. The worst
gap is the longest post-draw interval during that switch. Neighbors are
the median of the six intervals before and six after. Round counts
cover the switch and following six frames. Chromium uses SwiftShader
at 270×480, no additional CPU throttle. Browser scheduling and software
rasterization affect all timings. No phone or hardware GPU was measured.

## Results

Each cell shows forward / reverse order in milliseconds. All 20 samples
had 24 visible allies and 25–52 emitted squad rounds per measured window.

| Clip | Ready | Worst gap | Neighbor median |
|---|---:|---:|---:|
| rise2 | 1065 / 678 | 666 / 246 | 219 / 238 |
| guard | 569 / 936 | 222 / 412 | 135 / 198 |
| march | 533 / 703 | 221 / 359 | 184 / 185 |
| chop | 505 / 773 | 186 / 373 | 187 / 214 |
| sweep | 473 / 436 | 181 / 149 | 150 / 151 |
| charge | 388 / 554 | 144 / 216 | 150 / 136 |
| wait | 414 / 523 | 161 / 231 | 166 / 145 |
| lift | 463 / 406 | 178 / 162 | 173 / 131 |
| drop | 480 / 427 | 178 / 164 | 137 / 126 |
| shatter | 396 / 890 | 133 / 518 | 143 / 214 |

Both pages had their longest gap on the first film, despite preparing
all players in advance. First clips crossed the readiness threshold in
two callbacks. Every later switch took three. Ready time includes those
multiple frames, so it must not be attributed entirely to decoding.
First-use setup is a better next experiment than re-encoding rise2 based
on this sample. Guard also showed an elevated gap both ways. Test a
hidden warm draw separately and check synchronized playback, memory
and actual device timing before proposing a runtime change.
