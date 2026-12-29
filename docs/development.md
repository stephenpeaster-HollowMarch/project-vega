# Bullet Belles development handoff

## Shared development

Stephen appointed Codex and Claude Code equal co-leads. Both can read all game materials and change any game system, code, asset, test or build tool. Coordinate before overlapping work. Claude pushes feature branches under `claude/*` for Codex review and integration into main. Metatron provides independent QA and research for both leads. Relay 54 announced the change. Public Relay is for safe coordination only. Keep private game materials in authorized private workspaces, and private playtests with Codex.

## Current milestone

Stephen has delegated game, art and animation decisions. Keep the approved Vega v04 and crisp cel shading. Preserve reversible review copies. Metatron recommended a VRoid base with Blender refinement and Godot import. Test the face and hair against v04 before adopting that workflow.

## Approved visual target · Sunbreak

Stephen approved the revised composite. Build one polished, playable bridge encounter from deploy to retry in Godot 3D. The next player should recognize the advertised battle from their first input. Treat this section as the durable art direction. Keep the changing implementation notes below it.

| Original concept | What to carry into the approved scene |
| --- | --- |
| [A · Sunbreak](../art/sunbreak/A-sunbreak.png) | Keep the daytime color and setting. Use Stephen’s later sketch for framing. Replace A’s HUD and its flat recruitment signs with the elements below. |
| [B · Midnight Circuit](../art/sunbreak/B-midnight-circuit.png) | Use the angular HUD only. Keep A’s daylight, even behind the dark cyan-edged panels. |
| [C · Iron Sunset](../art/sunbreak/C-iron-sunset.png) | Use the left lane’s luminous cyan human projections, projector rings and separate +1 tags only. Keep A’s bright harbor and orange drums. |

These are the three original studies. The exact combined frame was approved in chat and is absent from the workspace. Preserve it unchanged alongside these sources if recovered. The choices above supersede conflicting details in the individual images. Keep reference art under `art/`, outside game exports.

### What a player should see

- **Portrait first.** Use 9:16 as the composition guide. Look forward down the causeway from behind and above the commander. Keep her whole body near the lower center. Follow Stephen’s sketch. Vega is the red rectangle with smaller recruits trailing across the foreground. Strafe the camera with her in both directions. Seeing the near left or right conveyor costs visibility of the other. Never zoom out to fit all lanes. Give her a clear firing corridor. Use the extra width on PC for scenery. Keep touch, mouse and keyboard aiming aligned.
- **The battlefield.** Bright blue sky, sculpted clouds, green coastal cliffs, white arches and turbines, turquoise water and spray. Pale concrete slabs, yellow hazard stripes, steel curbs, contact shadows and crisp cel shading. The enemy road is wider than either conveyor. All three converge on a real gate against the island. Stephen wants strong depth. Keep the far ranks small and hazy, increasing to full size as they approach the commander.
- **Movement.** Run freely across the bridge and onto the moving tread of either conveyor. Capsules pass along the outer edge beside the commander. Keep her feet and aim visible at both extremes. The three tracks select fire and rewards. Never snap the commander to lane centers. Recruits can cross lane markings and follow with staggered delays, staying between the bridge rails. Scroll supplies from the far rails until they exit below the screen at full size. Partial damage follows its own item until it leaves the screen. At full squad keep the bonus track flowing.
- **The decision.** Left adds 1–10 recruits per projector. Right drums add larger squads, double a squad, heal or recharge a skill. Center holds back a dense scarlet army. Show real reward values, durability and preserved partial progress. A player should recognize all three options without reading a tutorial.
- **The cast.** Follow [Vega v04](../art/characters/vega/v04/README.md) for identity, including her silver braid, orange mesh bomber, black shorts, bare legs, combat boots, plasma cannon and mischievous grin. Keep the commander larger than cobalt allies. Keep every recruit behind her in a loose group, with gold tracers converging on the front rank. No wings beside her. A red, horned Dreadnought with twin cannons towers over the swarm. Nyx needs a distinct silhouette and Repulse cues.
- **Interface.** Compact dark navy panels, thin luminous cyan bevels and bold italic numerals. Pause at upper left, timer centered, squad upper right, slim named boss bar below. Reactive portrait and five health pips at lower left. Large angled amber ability control at lower right with triple projectile symbol for Overdrive. Preserve cooldown, Nyx’s timing cue, safe areas, Comment and a clear steering region.

### Production sequence and review checklist

The first pass at `6d23a38` added safety markings, supply meshes, the split visor boss, five health pips and a skill control. These are provisional. Work through the following in order, keeping a playable build throughout. Mark a step complete only after comparing an in-engine capture with its references. Record the commit, checks and remaining gaps in the handoff.

- [x] **1 · Coast and camera.** Start in `tools/bridge3d/bridge.gd`. Establish distant sea, shore, arches, clouds and scale. Tune perspective, sun direction and shadows. Compare opening, both movement extremes and boss arrival at phone size. Check that the near conveyor comes into frame on its own side and disappears on the opposite side.
- [x] **2 · Controls and pickups (first playable pass).** Update `src/main.gd`, `src/portrait.gd` and the supply meshes. Match B’s top and bottom HUD, C’s projections and A’s drums. Verify labels against actual rewards, including ×2 and full-squad charging. Test thumb reach, pause and annotated screenshot feedback.
- [ ] **3 · Heroes and formations.** Compare a detailed Vega bust in neutral light with v04 before rigging the full body. Check hair, face, weapon and clothing from the game camera. Polish Nyx, allies, enemy variants and boss scale. Test the formation at 1, 24 and 256 allies while reversing direction. Keep the hero visible and every recruit accounted for.
- [ ] **4 · Motion and combat.** Stephen wants smooth, polished animation throughout. Review moving captures at phone size alongside stills. Give each active element purposeful movement, transitions and follow-through. Keep text stable and freeze the entire scene for Pause and Comment. Prefer video reference, extract key poses and inspect the loop from the elevated camera. Add idle, strafe, recoil, braid and jacket motion, then muzzle flashes, impacts, debris, skill effects and restrained camera response. Check the Last Stand warning, Repulse interruption, hero defeat and boss breakup with sound muted. Boss contact starts attacks. Only zero hero HP loses the fight.
- [ ] **5 · Complete the run.** Carry the interface into the title, commander selection, deploy, results and retry. Give Vega idle and escalating tap reactions, ending with a playful shot and brief red screen flash. Add original sound effects and music. Verify a full run with both commanders and no gameplay hidden behind menus.
- [ ] **6 · Device review.** Run the suites below, 3D parity, old and new replays and the full 2,048-enemy / 256-ally render comparison. Check real inexpensive phones and PCs in browsers. Record device, resolution, frame times and input latency separately from emulation. Keep full 3D quality and counts. Explore remote rendering in parallel under the limits below. Perfect 60 FPS can wait while gameplay and visuals improve.

For each major asset, keep the approved source, variant history, generation settings, editable model and rig, materials, animation references and review captures versioned. Reuse approved assets across views. Preserve reversible private review copies outside exports. Avoid regenerating locked character features. Keep private playtest material out of Git and Relay.

### When to involve Stephen in research

Stephen can run a deep dive into game design theory for this genre. Check existing research and Metatron’s work first. When a design question warrants deeper evidence, give Stephen one focused, ready-to-use research prompt with suggested options and room for a custom answer. Continue independent work while awaiting findings.

A useful first topic is how short, portrait squad shooters make the choice between recruiting and defending feel fair. Ask for evidence on time to first reward, readable threat cues, growth versus difficulty and comeback pacing. Request sources, limitations and testable predictions. Compare them with playtests of lane switching, first cache success and Last Stand outcomes before changing balance.

## Current build and handoff

Assault rules (`Battle.set_assault`) are on for the 3D build. Raiders need `1 + time/50` damage each, untouched rewards are priced from the squad's current damage, and the Dreadnought has 13,500 HP and strikes every 2 s for 30% of the squad and one HP. In scripted runs beginners fall between 40 and 100 s, casual scripts always lose at the boss, and stronger scripts win with 1 to 3 strikes taken. `tests/assault.gd` guards that order. These are scripts, so real playtests decide the final numbers. Reports record `state.assault`; older recordings replay with the first rules.

Next requests from Stephen: several waves, each with a unique boss, with survivors carried forward; boss attacks that destroy much of the squad; stronger effects. Nyx still uses her old model.

Stephen chose the packed road with a towering Dreadnought after comparing staged frames. Center shots now reach raiders only at y ≥ 420 (`Battle.ENGAGE_Y`), so the horde fills the far road before the squad opens fire. Spawns, camera and march speed are unchanged. The boss is always in range and draws at 1.75 times its former size at a distance, easing to 1.25 at contact. A held shot fires as soon as a target is available. Reports record `state.engage_y`; recordings without it replay with unlimited range. In scripted runs the median horde rose from 10 to 240 for Vega and 13 to 246 for Nyx, and both still win. Scripts are not players, so check difficulty, first-damage timing and browser frame time by hand. Stephen's next priority is polished, high-end character models, enemies and effects.

Stephen’s sketch and lateral visibility decision supersede the earlier funnel studies. The private /bridge/ export now tracks both commanders at 14° with a capped follow lag. Lower-screen drag stays absolute. Tapping a visible pickup moves to its side. The background plane uses a single texture lookup with animated sea UVs and a fixed shore. The gate, bridge, actors, shadows and supplies render in 3D. Keep build/web/sketch intact. Review scratch/Bullet-Belles-Belts.mp4 (staged Godot combat) and scratch/Bullet-Belles-Belts.jpg. Both commanders can now stand 1.86 world units beyond the divider. Cargo runs 2.45 units farther out. The new tread shader freezes with battle time. The tutorial hint sits above the hero and both rigs move before sampling muzzle positions. Claude was asked in Relay 53 to review controls and performance. Await acknowledgment before duplicating the assignment.

Verified 372 battle checkpoints, seven gameplay suites, five replay fixtures and identical baseline/optimized images at 2,048 enemies and 256 recruits. March CPU median 1.19 ms and p95 1.31 ms in the headless patrol test. Touch Chromium software rendering reached only 5 FPS in one feedback sample. Confirm on physical phones. Small groups now fan out with spacing based on occupied slots. Riflemen have separate boots and greaves, taller silhouettes and ankle-weighted steps. Reviewed scratch/Bullet-Belles-Patrol.jpg and Bullet-Belles-Patrol.mp4 (staged reversal). The private web export is refreshed. The army still looks more angular than the concept. The refreshed private Web build now has taller red infantry with articulated steps and a separate chest (+8 triangles per enemy). Review scratch/Bullet-Belles-Surf.mp4, seconds 3–6 of a normal right-lane opening. The left opening can kill enemies at the gate before they advance. Gate hits now use a bounded history of 18 impacts reprojected during steering. Review scratch/Bullet-Belles-Gate.mp4. The 3D web export was refreshed. Verification passed seven base suites, five replays, 372 checkpoints, dense render comparison and hit visibility after tracer expiry at both center and right. March sync median/p95 0.93/1.23 ms excludes effect rendering. The latest Web export adds paired 3D armor fragments using one MultiMesh and the existing 18-hit history. Review scratch/Bullet-Belles-Armor.mp4. Full Overdrive SwiftShader trial measured 431.8 ms median with impacts vs 433.8 ms without. See tools/bridge3d/BENCHMARK.md for conditions. Seven suites, five replay fixtures, dense comparisons, 372 checkpoints and fragment freeze checks passed. Next isolate crowd rendering vs simulation in the browser fixture and obtain physical phone data when available. Both synthetic replays, 372 checkpoints and dense frame comparisons passed. New pixel checks cover water motion, shore stability and frozen time. March sync median/p95 1.17/1.26 ms headless, no physical phone benchmark.

After e40e3ff, the Dreadnought plants its boots using actual approach distance before screen offsets. Nyx cancels the strike immediately, carries its windup into a stagger and disperses cannon charge with violet sparks. Review scratch/Nyx-Interrupt.mp4. A cast 80 ms before impact prevented the loss of nine allies and one HP. Seven suites, eleven recordings and 372 parity checkpoints passed. Three packed comparisons passed. Headless march median 1.00 ms. Next check touch skill timing on slow frames and improve feedback for a cast just after impact.

Provisional composition A after 7df4125. Stephen found the previous frame off. Review scratch/Composition.png for A funnel, B long bridge, C boss focus. No final choice yet. Keep individual raiders small in the distance (0.48 to 1.17), give the Dreadnought a readable silhouette and let the army span the top of the frame. Only the selected target per belt has a full HP panel. Other items show outlined rewards and retain a bar when damaged. Checked five staged moments per option, seven suites, eleven recordings, 372 parity checkpoints and three packed renders. Local headless march sync median 0.98 ms. After 9fac9b6, side labels, HP and full-squad controls use screen-space hit tests. Four entrance taps previously fired center. Verified both sides at 73 rows and three camera positions, rail panel corners, seven suites, eleven recordings, 372 checkpoints and three packed renders. Headless march median 0.90 ms. See scratch/edge-review.jpg. Next check Nyx interrupting a charged attack in motion.

Perspective pass after ce05adc supersedes the earlier distant rank enlargement. At the trench the raiders project at 0.36 scale, rising to 1.17 by y=560. Compress far motion quadratically while preserving combat times, counts, steering and the final approach. Use the same projection for hits, Repulse and the boss. Keep the inline swarm calculations aligned with the projection helpers via parity tests. Supplies rise onto the narrower deck before targeting. Matched staged images in scratch/Perspective.png and a five-second 440-raider scenario in scratch/Approach.mp4. Seven suites, eleven replays and 372 parity checkpoints passed. Three full-count frames matched pixel for pixel after optimization. Headless march sync median 0.95 ms. Check the earliest arrivals and full-squad arrows on a physical phone next.

After bf3486a, both commanders skip gray drums while health or skill is full or a double has no squad to multiply. Keep HP intact for later use. Purple doubles, green repairs and pink skill drums share their label colors. Charge labels show the remaining gain rounded to whole percent with a 1% minimum. Preserve pre-change targeting in recordings missing state.smart_targets. Checked six local frames, seven suites, ten earlier recordings, a new 390-tick replay, 372 parity checkpoints and three packed comparisons. Local headless march sync median 0.98 ms. Chromium touch emulation at 405×720 verified Nyx deployment, pause, resume and screenshot attachment. See scratch/smart-check.jpg. Physical device timing still pending.

The 3D build now uses src/conveyor.gd for both graphics modes. Preserve independent item HP and effects, slot-specific impacts, and the last-hit tracer through a break. A target stays selected until destroyed, unusable or past y=600. Empty sides auto-fire center. The old standalone 2D build and older reports retain shared tracks. New reports identify this rule set through state.conveyor. Use the two reel preview stills and Headcount Heroes ad comparisons as references for reward legibility. Keep signs above the models and health below. Seven suites, nine legacy recordings, one new 360-tick feedback recording, 372 parity checkpoints and three packed renders passed. Local headless march sync median 1.22 ms. Review scratch/Bullet-Belles-Pickups.mp4. Next review opening balance and mobile label density. Keep lights local to objects and use the frozen simulation clock for all particles.

Use the bridge ad composition for staging within Sunbreak. The lower squad, side rewards and red mass around a giant boss should read together at phone size. First horde pass broadens the scarlet helmets and gauntlets, swings arms against the stride and enlarges distant ranks, tapering to original scale at y=480. Same positions and counts. Compared identical 60-unit waves and checked three packed 2,048-unit views. Headless march sync median 0.80 ms versus 0.75 ms previously in one local sample. Check GPU fill cost on phones. Follow-up uses three deterministic 17-column permutations shared by 3D models, tracers and impacts. Verified 128 ranks, 366 replay checkpoints and three dense frame comparisons. Full-squad cards now take 32% less area. Raiders now use a tapered crown and limbs, split visor and chest plates in the original single batch at 58 triangles each. Compared 60 and 2,048 units in scratch/raider-review.png. Darkened the rim after the first dense render. Headless march sync median 0.90 ms. The launch trench reveals each raider over 0.21 seconds at normal speed. Keep the visor exposed on the first tick, including re-entry after Repulse. Five entry samples in scratch/bay-review.png, three packed comparisons and 366 replay checkpoints passed. Local headless march sync median 1.03 ms at 2,048 enemies. Dreadnought rises from the trench and lands at +0.72 s. Use battle time to avoid retriggering after Repulse. Shots track visor then core. Last Stand beams project from both cannons to the active spine. Checked five entry poses, both edges, 366 checkpoints and three packed views. Review scratch/land.jpg and scratch/strike-final.jpg. After 12f6873 the six Dreadnought parts march, brace and recoil. Both muzzle effects track the arm transforms and breakup inherits the final pose. Keep the reference mesh off camera layers. Reviewed scratch/Dreadnought-final.mp4 and scratch/stride-final.jpg. Seven suites, eleven recordings, 372 checkpoints and three packed renders passed. Headless sync median 1.33 ms in a separate synthetic 2,048-enemy, 256-ally boss scene, excluding GPU cost. Next polish boot contact shadows and check the strike interruption with Nyx in motion.

Steps 3–4 in /bridge/. Rear-only squads supersede the original V. Both commanders run freely. Follow the commander with acceleration limits and softer springs toward the back. The recruit mesh uses 20 floats per instance including explicit white color before custom gait data. Removing that color slot caused corrupted colors in the compatibility renderer. Save the actual shooter position on each volley. Preserve replay support for steering, bound and original movement.

Each belt loops ten items at 62 screen units/s from y=145 through y=1245. Keep the transforms full size. At squad cap stop new items, let existing ones exit, and show the moving damage boost arrows. Each slot owns HP and a distinct effect. Damage never carries between items. Native clip in scratch/Trailing-squad.mp4. Check readability at the outer rails and tune the response to thumb sweeps on physical devices. Continue detailed character work.

Six suites, eight synthetic replays and 366 checkpoints passed. Three full crowd comparisons matched. Median sync during capture was 1.22/1.38/1.38 ms, excluding drawing. No physical phone measurement.

Vega at `cea15a1` and Nyx at `4a819ec` gained hip, knee and ankle joints. Use tools/vega-lab/nyx.js to regenerate Nyx. Earlier review clips in scratch show the superseded bounds. Both models remain rigid studies.

Motion study at `0396e35`. First motion study uses the simulation clock for Vega’s spine and braid, rigid Nyx lean, recoil, staggered enemy steps, squad motion, boss roll and pad pulses. Added muzzle bursts, longer tracers, ground shadows, concrete grain, drum bands and a compact header. Switch to 2D through Pause or G. The approved target is still ahead. Remaining goals include a detailed neutral Vega bust, Nyx joints, expressive boss wind-up and impacts. Then animate the coast and menu. Replace rigid placeholders before signing off. Keep all enemies.

Reviewed a scripted five-second 30 fps capture. Six suites, six synthetic replays, 366 checkpoints and three full-crowd render comparisons passed. Chromium touch emulation confirmed Nyx steering, pause and attached screenshot. Software browser sample showed 7 FPS, not a phone measurement. CPU sync medians 1.15/1.97/1.87 ms during simultaneous capture. Remeasure independently before inferring a trend.

Crowd pass at `d94464f`. Narrow scarlet crests, dark helmet rims and amber visors now distinguish packed enemies. At that revision 48 triangles per optimized unit, one swarm batch. The new center-lane contrast check rejected the old mesh and passed both new mesh variants. Reviewed sparse and packed waves. All three full-geometry and optimized renders matched at 2,048 enemies and 256 allies. All 366 checkpoints matched. CPU sync medians on llvmpipe were 0.88/1.51/1.54 ms for march, Repulse and recovery. Next review Vega’s neutral-light bust against v04, then refine Nyx and enemy variants.

Commander pass at `bf7d60d`. Enlarged Vega and Nyx, raised Vega’s cannon and projected their firing points. The first 24 cobalt riflemen form a V that folds along either rail. Later recruits fill compact rear ranks through 256. Boss projection leaves room for the raised weapon during Last Stand. Keep the GLB arm hierarchy and muzzle offsets in sync when replacing the studies.

Six suites, six synthetic replays, 366 checkpoints and three dense image comparisons passed. CPU sync medians on llvmpipe were 0.85/1.45/1.32 ms for march, Repulse and recovery. Reviewed lane edges and Last Stand. Chromium 405×720 touch emulation verified Nyx recruitment, pause, resume and Comment screenshot capture. No feedback sent. Physical phone performance and thumb reach remain unverified.

Pickup pass at `c900ada`. Active brackets and tracers share a projected position. The orange drum shows its current multiplier or amount and the exact gain when capped.

Coast pass at `a784112` in /bridge/. The original ImageGen harbor texture in `tools/bridge3d/coast.png` sits on a distant unlit plane. The road, targets and actors remain 3D. Only distant travel is compressed. Match `approach()` in the crowd loop, tracers and boss cues. Reviewed the opening, both edges, boss arrival and dense combat against A. The compact health bar leaves the arches visible. Dense ranks still blend together and hero scale needs a pass in step 3.

Six suites, six synthetic replays, 366 checkpoints and three dense image comparisons passed. CPU sync medians for march, Repulse and recovery were 0.88/1.49/1.42 ms on llvmpipe. Chromium touch emulation at 405×720 confirmed steering, pause, resume and the Comment screenshot. No physical device measurement.

The main game remains at /. The [isolated Godot build](../tools/bridge3d/README.md) at /bridge/ shares the battle, feedback and controls. Two wins and one loss matched 10,859 replay ticks in aggregate, with 366 state checkpoints. Tested Chromium with touch at 390×844 and keyboard and mouse at 1280×720. Browser 3D ran around 7 FPS on software rendering in a short test. The studio models, drone and Nyx are provisional. The native simulation and streaming tests do not certify device performance.

## Priority · Full-quality 3D on inexpensive phones and PCs

Stephen prioritizes gameplay and visual polish over hitting exactly 60 FPS for now. Keep browser performance under regression test with full enemy counts. A lower-detail fallback does not satisfy this milestone. The low-end device should only need video decode and input if using remote rendering. Test both efficient client rendering and streaming. No paid infrastructure without budget approval.

Initial isolated localhost Chromium tests used WebGL disabled, 540×960 native llvmpipe software rendering and WebCodecs. A short early battle measured 29 FPS at 19.3 Mbps JPEG and 39.9 FPS at 1.31 Mbps H.264. H.264 averaged 28.1 FPS at 1.79 Mbps starting at 2048 enemies and 256 allies, decreasing as they fought. This is lossy video, a short sample and no WAN latency. The test WebRTC connection did not establish. No stream is published.

The [sustained streaming trial](../tools/bridge3d/BENCHMARK.md) supersedes early FPS estimates for dense scenes. The harness measures delivery to browser canvas with WebGL disabled, preserves 2,048 enemies and 256 allies and includes byte-level render comparisons. In this workspace source /workspace/scratch/measure-env for the extracted Xvfb and PyAV packages.

## Gameplay and engineering notes

1. Recruit, defend and break a ×2 before it passes. Target 200 recruits, cap 256. At cap the squad auto-aims center and alternating gold rail charges add up to +30% boss damage. Charged runs cleared at 82 seconds versus 85 without charges, with 4,121 kills. Cards save local times and compare squad and bonus at 72 seconds with the same commander’s best clear.
   Last Stand starts at boss contact. Every 1.25 s a tracked strike costs one HP and a quarter of remaining allies rounded up. Killing the boss wins ties. Repulse interrupts the windup. At 150 recruits Nyx won with 2 HP and 63 allies without Repulse, or 5 HP and 150 allies at MAX. At 140, only the timed push won. Reports without strike_left replay with the old instant loss. Keep the internal outcome string for compatibility.
   Six gameplay suites, six synthetic replays (old and new), 366 3D checkpoints and fragment alignment passed. Dense frames matched at 2,048 enemies and 256 allies. Median CPU sync was 0.88/1.66/1.84 ms for march, Repulse and recovery on llvmpipe. Verify strike feedback on a physical phone and tune attrition after playtesting.
   Nyx has a provisional six-expression portrait and violet twin-tail 3D study. Combat cues include staggered Repulse recovery, Overdrive tracers, a five-step Dreadnought warning and run-specific retry tips.
2. Validate WebRTC ICE and transport with diagnostics, then measure input-to-display on actual hardware. Test hardware encoding, real loss and network jitter before a remote trial. Keep development servers private. Ask for a spending decision before provisioning paid infrastructure.
3. The 42° field of view now looks down at 28° with a longer setback. The hero travels between x=76 and 464 with the same crossing time. Replays read the recorded reach and default to 170 for old reports. Reversal tests check the projected squad at both edges. The 17-column horde fans out at the far end and narrows toward the gates. Keep the ground projection aligned with touch, tracers and the breach line. Perspective needs both side faces, bringing each drone to 48 triangles. Three full-crowd frames matched the full mesh byte for byte in llvmpipe. Profile browser GPU time on hardware and reduce overdraw without reducing enemies. Verify replay parity and the HUD after changes.
4. Prototype the detailed rotating bust in neutral lighting. Keep the scale studies out of production. Test actual physical phones and desktop GPUs when available.

## Verified baseline

Run from the repository root with Godot installed. The existing scratch environment sets XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to /workspace/scratch/data, /workspace/scratch/config and /workspace/scratch/cache.

```sh
godot --headless -s tests/battle.gd
godot --headless -s tests/conveyor.gd
godot --headless -s tests/engagement.gd
godot --headless -s tests/assault.gd
godot --headless -s tests/portrait.gd
godot --headless -s tests/readability.gd
godot --headless -s tests/reactions.gd
godot --headless -s tests/formation.gd
godot --headless -s tests/results.gd
godot --headless --fixed-fps 60 -s tools/horde/benchmark.gd
```

Optionally append `-- /absolute/path/to/Vega-Sunset.glb` exported from the separate viewer. For on-screen timings omit both headless and fixed-fps flags. Each size warms up for 30 frames and measures 180. The native benchmark uses one MultiMesh of placeholder capsules and a simple looping formation. The initial headless run loaded the Sunset GLB and updated 128, 512, 1024 and 2048 transforms. At 2048 the median was 102 microseconds and p95 was 267 microseconds on this cloud machine. This measures CPU buffer preparation and submission only.

Headless formation update and 3D sync with 256 allies and no enemies measured 2 µs median stationary and 175 µs median switching lanes every 15 ticks over 600 samples. This excludes rendering.

With the new lens, a 2,048-enemy / 256-ally local CPU sync sample measured 0.814 ms median marching and 1.418 ms during Repulse. These exclude drawing. The earlier [3D sync benchmark](../tools/bridge3d/BENCHMARK.md#crowd-transform-cost) measures 2,048 enemies and 256 stationary recruits. Caching horizontal coordinates by enemy ID reduced median CPU sync time from 1.92 to 0.34 ms during normal marching. The parity test checks every enemy transform at 366 checkpoints. Rendering and browser latency remain separate measurements.

Keep this handoff current as work lands. Keep private reports, recordings and screenshots outside Git and Relay.

## Threats and squad review

Combined the new wave-two hazards and upgrades with the continuous squad stride on codex/threats-review. After comparing both pilots through a left-right reversal, moved the first rank farther behind the commander, reduced recruit size and kept natural depth ordering. Boots may briefly pass behind a recruit. The full squad still contributes to combat and the renderer still draws up to 24 nearby allies. A separate test of forcing the character on top made her appear to run across helmets and was discarded.

Checks covered threats, input, waves, formation, reactions and 448 parity checkpoints. A new 8,928-tick recording and a legacy 11,982-tick recording matched. A changed power inventory correctly failed replay validation. Next check the upgrade choice window and hazard readability with manual aim on both belts.

### Gate and mortar controls

The three fixed power cards and the projected gate faces select lanes directly until the countdown expires. Steering still overrides a prior choice. Rail prompts and the aim reticle clear during selection. Shell warnings count down and point inward if a single blast reaches a deck edge. No changes to combat timing, enemy count or replay format.

Verified 27 card touches, seven projected gate clicks and three last-tick changes with the camera offset, plus input, threats, waves, parity and an 8,928-tick replay. Inspected native portrait captures from both belts and center. Next check choice feedback with powers on a physical phone and the visibility of traps behind the gates.

### Wave crowd renderer
In tools/bridge3d/bridge.gd set ENEMY_FORMS entries to [texture, world height, body rows] and ALLY_FORMS to [texture, world height, fire tip, run tip]. Add new sheets to prepare.sh. All sheets use eight frames across. Enemy row is stable ID modulo row count (1–3), keeping one sorted batch. Ally tips are offsets from sole center in cell heights, positive right and up. Current entries reuse placeholder art. Verify final weapons in both poses.
Run staged tests/crowd_check.gd and tests/parity.gd with the compatibility renderer for actual pixel and drum transform checks. Full-count fixture uses 2,048 raiders and 256 recruits. Hardware phone timings still needed.

### Phone frame budget
Run staged tests/hd_cost.gd with a compatibility display at least 1080 by 1920. One optional argument sets a screenshot prefix. The fixture keeps 2,048 enemies and 256 recruits (24 foreground allies). On llvmpipe, pre/post frame medians for one paired sample were 1173/1108 ms at 1080x1920 and 157/158 ms at 540x960. The 8-frame samples are noisy software regression checks. No phone FPS inference. Max pixel change 2/255. Current sheet geometry skips an average 13.8% of enemy columns and 39.6%/22.8% of firing/running ally columns. Keep the 16 px mip gutter.
Synthetic timing tests at sustained 20 FPS now reduce quality after 45 frames instead of 135. Next verify browser canvas resizing and frame pacing on real hardware.

### Web loading
See [wave pack trial](../tools/bridge3d/WAVE_PACKS.md) for measured sizes and mount checks. Staged builds omit two unused hull maps. Keep full-pack delivery until later-wave preloads and warmups are deferred.

### Wave 2 practice
In the 3D build, tap Wave 2 Practice on the title for Vega or choose a commander and use the practice button below difficulty. Pause can switch an active run to practice or restart at the gates. Retry stays in practice. Each attempt gets 120 allies and full charge. Pause offers a fresh draw or Restart with same choices to compare the original three upgrades without carrying previous effects. Best times are excluded. Feedback stores practice_seed to replay the draw. Run tests/practice.gd in the prepared bridge project and tests/results.gd in both projects.

### Three-wave playtest
Integrated Wave 2 practice, split downloads, timing adaptation, multitouch handoff, per-wave crowd support and replay checks on the three-wave branch. Skipping Wave 1 gives zero points and no grade. Both restart controls and the sound toggle have distinct hit areas. The final score screen numbers practice grades starting with Wave 2. Full and split exports remain separate. On the staged hull build the split packs measured 24,745,276 / 2,469,660 / 3,621,392 bytes, excluding the engine. Chromium at 405 by 720 reached practice and fetched both later bosses. Next measure on physical phones, especially the first boss asset mount. Existing Godot shutdown warnings about audio resources remain under investigation.

### Vega motion review — Claude f41618b + three-wave practice
- Video-derived sprite animation runs inside the 3D scene. Practice skips the victory delay and opens on the upgrade gates. Replays record whether the victory delay applies, preserving older recordings.
- The Web export now owns the density hook for both normal and split pages. Chromium at emulated 405×720 DPR 3 switched from 1080×1920 to 540×960 on a forced quality change. Both deferred boss requests returned 200. Physical phone timings remain open.
- Practice, results, input, quality, threats, waves and corrupt pack retries passed. Legacy 12,801 and new 12,843 tick wins replayed successfully. Investigate audio cleanup warnings on test shutdown and measure deferred boss mount time next.

### Wave transitions and hit reactions — Claude 721a1db
- Download the next boss during play, retain one pack in memory (up to 3.7 MB with these assets), then verify and install as the stage changes before the victory frame. Practice and slow connections show progress while waiting. Installation remains synchronous at that boundary.
- Chromium phone emulation with a delayed response showed 1 MB received, Wave 2 install 81 ms in one run, then Wave 3 fetched without installing during Wave 2. No physical phone timing yet.
- Split tests cover 120 prefetch ticks per boss, corrupt retry and resume. Knock, practice, input, results, waves and the 12,843-tick replay passed. Direct hits and dodges have distinct effects, capped at actual casualties.

### Upgrade gate visibility
Removed the opaque crossbar, faded the approaching hologram and kept touch targets aligned with the bounded power icons. Wave 2 practice no longer celebrates the initial 120 recruits as a pickup. Checked the approach in Chromium emulation and covered the practice milestone fix in Godot. Input, practice, results and the 12,843-tick replay passed.

### Three-wave browser recovery
See tools/bridge3d/WAVE_PACKS.md for the accelerated Chromium test. Corrupt first deliveries of Queen and Thresher recovered via two retries. Browser and replayed native control won at tick 12,843 with 245 recruits. One software Chromium run measured successful installs at 77 and 148 ms at wave boundaries. Profile those stalls on a physical phone before tuning.

### Tap targeting integration — e42f44d and e5689bc descendants
- Tap the ring on a mortar walker to focus fire, tap again to release. The first lesson pauses for an answer. Removed the player reticle and its input state. Preserved aim-era rules only for replay compatibility. The host-specific notes form is included in artifact_page.py. Ordinary Web exports keep Godot feedback.
- Twenty staged Godot suites passed, including input, practice, lesson, gem tiers, parity and the original guided-mode checks. The synthetic win replayed at 13,654 ticks with 236 recruits. Practice matched 620 ticks. Two older wins matched 12,801 and 12,843 ticks.
- Run python3 tools/bridge3d/check_taps.py STAGE CONTROL_JSON on the synthetic full-run recording. It checks a clean replay, truncated trace, nonexistent target and dropped first tap. The Web recovery test now uses the same tap driver.
- Next profile and split synchronous verification and actor construction. Software Chromium measured 81 and 113 ms for successful installs, above the 50 ms goal. The accelerated run does not establish device frame rate.

### Wave loading budget
The optional fast split build defers both bosses until play. Browser recovery passed from a cold menu through practice exit and reentry and two stale responses to the 13,654-tick win with 236 recruits. One accelerated software Chromium run measured Queen/Thresher activation of 17.6/7.1 ms with peak preparation steps of 4.2/19.1 ms. Earlier synchronous installs took 81/113 ms. These timers cover loader work only. Check total frame gaps on real devices and the extra 8.06 MB of deferred downloads. See tools/bridge3d/WAVE_PACKS.md for both build options.

### Web frame profile
See [1,000-raider benchmark](../tools/bridge3d/WEB_PROFILE.md) for CPU, vertex and fill comparisons. Software WebGL points to crowd overdraw. Keep the current art and enemy count. Narrower sprite margins saved work but exceeded image tolerances. Next test depth rejection for fully covered pixels, measure frame gaps and verify the settled quality on phone hardware. Recheck on Claude's incoming Overdrive changes before generalizing.

## Crowd update handoff

The 3D bridge reuses the transform scale for each enemy slot and restores hidden slots before mapping new IDs. Equal-depth rows share projection math. Keep the reverse draw order and reset scale on allocation or form changes. See tools/bridge3d/WEB_PROFILE.md for the browser CPU comparison. Headless parity (including gaps and wave switches), input and 13,654-tick victory replay passed. Verify physical phone frame times before drawing conclusions about frame rate. Next expand gameplay regression tests while working on overdraw.
