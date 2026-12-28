# Claude handoff 01 | Input ownership and horde density

Baseline 5379981. Branch claude/input-steering-01. Headless Linux and llvmpipe only. No physical phone or browser was tested.

## Fixed in this branch

Found by sending events through Godot's input queue, where the first finger is also mirrored as a mouse.

| Problem | Before | After |
| --- | --- | --- |
| Tap a visible pickup, then the thumb moves 1 px | 221 of 282 sampled taps changed target, often back to center | 0 of 282 |
| Steering thumb slides into the ability strip (y ≥ 866) | Steering froze at the last position | Keeps steering, never fires the ability |
| Finger that started on the ability slides up | Commander ran toward it | Ignored |
| Window loses focus with a key held behind Comment | Commander ran to the rail after closing | Stops |

Pickup taps now ignore movement under 16 logical px. The same margin applies when an older finger regains control. `tools/bridge3d/input.gd` covers all of this, fails on 5379981 and runs from build.sh. Simulation, projection and the replay format are unchanged. Seven suites, 372 checkpoints and both synthetic replays pass.

## Not changed, needs a decision

Touch selects the firing lane at once. The keyboard changes it when the body arrives. During a full right-to-left tap, 61 of 90 sampled Vega shots in the first 0.75 s went to a pickup that was off screen. Making touch follow the body would match the keyboard, at the cost of 0.1 to 0.5 s of response.

## Proposal: maximum engagement distance

Shots reach the spawn row, so a strong squad removes each wave as it appears. Scripted runs, seconds 4 to 72, enemies alive:

| Style | Vega median | Share of time under 20 | Nyx median | Share of time under 20 |
| --- | ---: | ---: | ---: | ---: |
| Skilled | 4 | 92% | 9 | 79% |
| Casual | 4 | 93% | 9 | 81% |

Letting center shots hit only enemies at y ≥ 360, with the boss exempt, raises the medians to 163 to 170 and p90 to 312 to 360. Spawns are identical and the scripted wins and losses did not change. At y ≥ 420 the casual script starts losing. These are three simple scripts, not players.

Before merging this needs a versioned replay flag, a hold-fire pose when nothing is in range, first-wave tuning, updated tips and a browser frame-time check, because far more enemies will be on screen.
