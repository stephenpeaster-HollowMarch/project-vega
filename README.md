# Project Vega

Lead a squad across a bridge under siege. Every shot spent recruiting reinforcements gives the horde a little more room to advance.

**Godot 4.7.2 prototype** · Open project.godot and press F5 or run `godot` here. Tap to start. Drag or use A/D to change lanes. Activate Overdrive with Space or the bottom button. Run `godot --headless -s tests/battle.gd` for simulation checks. The 2D shapes are temporary. The first encounter tests up to 256 recruits against a boss arriving at 72 seconds.

- [Game design](docs/game-design.md) covers the hero, squad and first encounter.
- [Vega art direction](art/characters/vega/README.md) tracks the current costume and earlier versions.
- [Appeal map](research/appeal.md) connects the reference ad to design hypotheses.
- [Prototype plan](prototypes/README.md) gives the first playtest a concrete question.
- [Muse reports](research/muse-reports/README.md) will hold incoming research.

## Working with files

Run `git lfs install` before cloning or editing binary assets. Use `git lfs pull` if a checkout contains pointers. See [.gitattributes](.gitattributes) for tracked formats. Keep concept sources in art/, runtime exports in assets/ and game code in src/. Record sources and usage rights alongside third-party material.
