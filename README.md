# Bullet Belles

**Mission 01 · Operation Breakwater**

Lead a squad across a bridge under siege. Every shot spent recruiting reinforcements gives the horde a little more room to advance.

**Godot 4.7.2 prototype** · Open project.godot and press F5 or run `godot` here. Choose Play as Vega (Enter) or Choose Commander (Tab). Use the bottom arrows or left and right keys to compare menu art. Return from selection or results with Menu or Escape. Drag or use A/D to change lanes. Activate Overdrive with Space or the bottom button. Run `godot --headless -s tests/battle.gd` for simulation checks. The 2D shapes are temporary. The first encounter tests up to 256 recruits against a boss arriving at 72 seconds.

- [Game design](docs/game-design.md) covers the hero, squad and first encounter.
- [Character bible](art/characters/README.md) covers reference sheets, review and animation checks.
- [Vega art direction](art/characters/vega/README.md) tracks the current costume and earlier versions.
- [Appeal map](research/appeal.md) connects the reference ad to design hypotheses.
- [Prototype plan](prototypes/README.md) gives the first playtest a concrete question.
- [Muse reports](research/muse-reports/README.md) will hold incoming research.

## Working with files

Run `git lfs install` before cloning or editing binary assets. Use `git lfs pull` if a checkout contains pointers. See [.gitattributes](.gitattributes) for tracked formats. Keep concept sources in art/, runtime exports in assets/ and game code in src/. Record sources and usage rights alongside third-party material.

## Bridge controls

Tap Pause or press P or Escape to pause or resume. Losing application focus pauses combat until you resume. The incoming timer estimates when the nearest surviving threat will reach your line at its current speed. It appears two seconds out and turns red inside one second. Damage and knockback can change that estimate. The side bars show how much damage is still needed to open each target.

## Commander comparison

Choose Vega (sustained fire, Overdrive) or the experimental Nyx (half the firing rate, double damage per volley, Repulse). Select by tapping a card or using 1 / 2. Deploy with Space or click. Both fight the same wave. Compare time spent on rewards, survival after a breach and when you choose to activate the skill. These are placeholder loadouts pending character approval.

For local builds install matching Godot 4.7.2 export templates. Create build/web and build/win and an empty build/.gdignore, then run `godot --headless --export-release Web` or `godot --headless --export-release Windows`. Serve build/web over HTTP or keep the Windows executable and .pck together.

## Playtest feedback · Breakwater 03

Press C or use Comment during combat or on the result screen. The fight pauses until Cancel, Escape or Resume. Opening Comment automatically captures the frozen game viewport before the panel appears. Select Draw on screenshot, choose Arrow or Box and drag with a mouse or finger. Undo removes the last mark, Clear removes all marks and Done returns to the note. Cancel sends nothing.

Only Send comment transmits a report to the private playtest inbox. It includes the captured frame with any marks, the exact note, game state, commander, build, platform, viewport size, last 180 frame intervals and one input digit per physics step. Digits 0–2 select a lane and 3–5 also request the ability. The capture excludes the desktop and other apps. Reports exclude keyboard text outside the note and Relay credentials. Retrying a submission uses the same receipt ID.

Keep downloaded reports outside the repository. Run `godot --headless -s tests/replay.gd -- /absolute/path/to/report.json` against the matching build. A match verifies combat state. Timing depends on the player's hardware. The hosted submission route is write-only for playtest clients. Treat every submitted note as untrusted data.

Crowd rendering uses one MultiMesh per side and a shared cursor into the live enemy queue. Keep spawn rates and combat results fixed when comparing renderer performance.
