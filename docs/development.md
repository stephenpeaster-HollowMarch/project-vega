# Bullet Belles development handoff

## Current milestone

Stephen has delegated game, art and animation decisions. Keep the approved Vega v04 and crisp cel shading. Preserve reversible review copies. Metatron recommended a VRoid base with Blender refinement and Godot import. Test the face and hair against v04 before adopting that workflow.

## Approved visual target · Sunbreak

Stephen approved the revised composite. Build one polished, playable bridge encounter from deploy to retry in Godot 3D. The next player should recognize the advertised battle from their first input. Treat this section as the durable art direction. Keep the changing implementation notes below it.

| Original concept | What to carry into the approved scene |
| --- | --- |
| [A · Sunbreak](../art/sunbreak/A-sunbreak.png) | Use the entire daytime composition, camera, color and character placement. Replace A’s HUD and its flat recruitment signs with the elements below. |
| [B · Midnight Circuit](../art/sunbreak/B-midnight-circuit.png) | Use the angular HUD only. Keep A’s daylight, even behind the dark cyan-edged panels. |
| [C · Iron Sunset](../art/sunbreak/C-iron-sunset.png) | Use the left lane’s luminous cyan human projections, projector rings and separate +1 tags only. Keep A’s bright harbor and orange drums. |

These are the three original studies. The exact combined frame was approved in chat and is absent from the workspace. Preserve it unchanged alongside these sources if recovered. The choices above supersede conflicting details in the individual images. Keep reference art under `art/`, outside game exports.

### What a player should see

- **Portrait first.** Use 9:16 as the composition guide. Look forward down the causeway from behind and above the commander. Keep her whole body near the lower center, about one sixth of the screen height. Give her a clear firing corridor. Use the extra width on PC for scenery. Keep touch, mouse and keyboard aiming aligned.
- **The battlefield.** Bright blue sky, sculpted clouds, green coastal cliffs, white arches and turbines, turquoise water and spray. Pale concrete slabs, yellow hazard stripes, steel curbs, contact shadows and crisp cel shading. Use the broad center for enemies, roughly two thirds of the playable width near the choke. The current provisional layout spreads distant ranks across the upper frame and funnels them into a wide center lane. Stephen wants strong depth. Keep the far ranks small and hazy, increasing to full size as they approach the commander.
- **Movement.** Run freely across the bridge. The three tracks select fire and rewards. Never snap the commander to lane centers. Recruits can cross lane markings and follow with staggered delays, staying between the bridge rails. Scroll supplies from the far rails until they exit below the screen at full size. Partial damage follows its own item until it leaves the screen. At full squad keep the bonus track flowing.
- **The decision.** Left adds 1–10 recruits per projector. Right drums add larger squads, double a squad, heal or recharge a skill. Center holds back a dense scarlet army. Show real reward values, durability and preserved partial progress. A player should recognize all three options without reading a tutorial.
- **The cast.** Follow [Vega v04](../art/characters/vega/v04/README.md) for identity, including her silver braid, orange mesh bomber, black shorts, bare legs, combat boots, plasma cannon and mischievous grin. Keep the commander larger than cobalt allies. Keep every recruit behind her in a loose group, with gold tracers converging on the front rank. No wings beside her. A red, horned Dreadnought with twin cannons towers over the swarm. Nyx needs a distinct silhouette and Repulse cues.
- **Interface.** Compact dark navy panels, thin luminous cyan bevels and bold italic numerals. Pause at upper left, timer centered, squad upper right, slim named boss bar below. Reactive portrait and five health pips at lower left. Large angled amber ability control at lower right with triple projectile symbol for Overdrive. Preserve cooldown, Nyx’s timing cue, safe areas, Comment and a clear steering region.

### Production sequence and review checklist

The first pass at `6d23a38` added safety markings, supply meshes, the split visor boss, five health pips and a skill control. These are provisional. Work through the following in order, keeping a playable build throughout. Mark a step complete only after comparing an in-engine capture with its references. Record the commit, checks and remaining gaps in the handoff.

- [x] **1 · Coast and camera.** Start in `tools/bridge3d/bridge.gd`. Establish distant sea, shore, arches, clouds and scale. Tune perspective, sun direction and shadows. Compare opening, both movement extremes and boss arrival at phone size. The coast should frame a readable horde without obscuring either track.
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
