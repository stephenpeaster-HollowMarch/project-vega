# The queue

Stephen's requests, oldest first. This file is the memory: it survives a
compressed or new conversation, and Codex can read it.

Rules
- A new request goes to the end of the list, in his words as closely as possible.
- Every comment goes in this queue. Finish the item in work, then go from oldest
  to newest, or in groups when that is more efficient or items depend on each other. Only "front of the line" from Stephen jumps ahead.
- Look here whenever an item is finished. Update this file in the same commit.
- NEW ART AND EFFECTS (Stephen, December 30, replaces mockups first): "Why not just give me options for new art effects. Generate several you think might be good and then present to me. Don't present me so much with concept art to choose from. Generate art that would actually go in the game and then let me decide what looks best." So: several FINISHED versions, running in the real game, filmed side by side with numbers, he picks. No concept sheets.
- QUESTIONS (Stephen, December 30, again): "Please do not embed questions in long streams of text. Keep them separate and ask me one at a time. If you're asking a question about art, ask that question with the art as a separate message but sent at the same time for me to review. Wait for my answer before you ask about a second set of art." Pop-ups are welcome again. Never list open choices at the end of a report.
- EXISTING ART IS NOT CHANGED WITHOUT TELLING HIM FIRST (Stephen, December 30): "Let me know what you plan to change before you change it, though, for the existing art, to match this rule, because I'm largely happy with the game as it stands." So: say what and how, show today beside new, wait for his yes. Until then it is switched off.
- Codex works on speed, memory and size only, never on how things look.
- RED IS ONLY FOR THINGS THAT HURT YOU (Stephen, December 29). Nothing good, nothing to pick up, is ever red.

## The core goals (Stephen, December 29). Everything is measured against these
- NOTHING IS STILL. Whatever is on the screen moves, turns, breathes, glints, also when it is gray, locked or waiting.
- EVERYTHING IS 3D or looks it from every side: solid, finished, never flat pieces, never low poly, never pasted on.
- HIGH FIDELITY, HIGH RESOLUTION. Drop dead gorgeous. If it would look poor beside a true AAA game, it is not finished.
- CARTOON, NEVER REALISM (Stephen, December 30). Cel shaded like the characters: drawn shapes, clean edges, flat layers of colour. High fidelity means better drawing and smoother animation, never a look like a real photo or film.
- ONE WORLD. Everything shares the same light, throws shadows, stands on the ground, passes in front of and behind other things.
- LIVELY, ENGAGING, ADDICTIVE: an arcade game that makes you want to keep playing, and very polished at the same time.
- NO EFFECT MADE OF CODE LINES OR BOXES. Glow, lightning, fire, smoke and sparks are painted or filmed, with real light. What was painted or filmed looks good, what was quickly drawn by code looked cheap.
- NO SHORTCUTS PAST THE MOCKUP. Every new look, also a small one, is shown to Stephen at full size before it goes in.
- JUDGED AT FULL PC SIZE, next to the best thing in the game. If it is weaker, it does not go in. Nothing is stretched.
Before anything goes in: does it move, is it 3D, is it sharp, does it take light and throw a shadow, is it fun?

## In work
10. DONE. Anime cutscene when a boss dies, 10 seconds at most. The boss shouts something as he falls. Cel shaded like the game, strictly from the reference sheets, can be skipped. Storyboard first.
   - Stephen, December 29: it plays on his final, real defeat, after phase 2, and it is dramatic. One version for Vega and one for Nyx. Built only from the character sheets, the boss sheets and the other references, so every detail matches the game.
   - APPROVED December 29: the storyboard, both versions.
   - Storyboard: five pictures for each heroine, on our own bridge, from the sheets.
   - Stephen, December 29: let Muse try to make it with Muse Video 2, with the action described and the references. Anime style action. This film only: the rule that only Claude animates the heroines stands for everything else. Brief and key frames: branch claude/mockups-01, mockups/cutscene/BRIEF.md. Asked on the Relay, test clip first.
   - Stephen, December 29: Muse makes the cutscenes, it saves money against RFab. No RFab filming for cutscenes.
   - December 29, passed on by Muse: Stephen likes the finishing move clip ("This is really good"). Changes: no wings on Vega, her blue army behind her, and at the end she turns to the soldiers, thumbs up and a wink while they cheer. It may be longer than 10 seconds.
   - Built: `src/cutscene.gd` plays the film, two taps skip it, the battle waits. Codex measured that our own video player stutters on slow phones, so on the web the browser itself should play the film (MP4 beside the game, not in the pack). Three dying shouts for the Dreadnought are recorded, he still has to pick one.
   - December 29: Vega's film is done (15 s, made with Muse, from Stephen). It is in: the browser plays `tools/bridge3d/films/film_dread_vega.bin`, the game adds the dying shout and the word DREADNOUGHT DEFEATED while he lies there. DEV, Bosses, Dreadnought, Final blow.
   - Dying shout chosen: "Impossible! NOOOO!".
   - Nyx's film: Stephen makes it himself with Kling, frames included. Nobody else makes frames for it. Her story: she jumps up, charges in the air, shoots the black hole, it sucks him in and crushes him, she lands, jumps and cheers, looks back at her troops, wink and thumbs up. It must be an ACTION ANIME scene: extreme angles, bodies in motion, things flying at the lens. No stiff standing poses. When it arrives: same path, `film_dread_nyx.bin`.
   - December 29: Nyx's film arrived from Stephen (black hole, landing, thumbs up) and is built in: tools/bridge3d/films/film_dread_nyx.bin. He is redoing Vega's film with a better model: when it arrives, replace film_dread_vega.bin and set its times in notes.html (FILM) and src/cutscene.gd (cues, TOLD). DONE December 29: his revised Vega film (24.8 s) is in, word at 18.25 s, shout cut off by her shot at 8.4 s.
8. DONE. Dreadnought reference sheet, whole and damaged. Then sheets for the other bosses, enemies and weapons.
   - Stephen, December 29: the sword version looked too different. In phase 2 he changes only a little and just looks battle damaged, not like a new character. Nothing goes in the game before he approves the art.
   - His idea: a plasma sword comes straight out of the busted end of his broken arm, no hand. It looks a little broken itself, with lightning and electric sparks flying out of the arm while he uses it.
   - Otherwise he is the same character with some broken parts, and electricity and sparks come out of several places to show the damage.
   - APPROVED December 29: `art/bosses/dreadnought/phase2.jpg`, lock text in `art/bosses/LOCKS.md`. 
   - Done: sheets and locks for the Hive Queen, the Thresher, the red soldier and the runner, taken from the real game models. The art guard asks for them. New species get theirs with item 13.

## Next, oldest first
11. DONE. Dreadnought's three big moves (missile rain, visor laser, volley) APPROVED December 29 and on in the normal fight, before the sword (flag `guns`). Thresher: twin saws, furnace blast and bull charge APPROVED and built December 29.
    - Hive Queen: sky dive, acid rain and laser drones APPROVED and built (December 29), on in the normal game. DEV, Bosses, has each one alone.
13. DONE. New enemy species, army evolution. Weapon drops later.
    - CHOSEN December 29: all three designs of each sheet, mixed (mockups/enemies-01 w2.jpg and w3.jpg). Wave 2: A mantis = the crowd, B crawler = slow tank, C wasp soldier = the fast one, flying. Wave 3: A saw worker = the crowd, B furnace brute = tank, C drill racer = the fast one. Filmed running, sheets and locks in art/enemies.
    - December 29: built. Each wave marches with its own army, same rules and same difficulty. Left: weapon drops.
    - Weapon drops CHOSEN December 29 (mockups/drops-01/choice.jpg): all three. When a big robot falls it leaves a floating core, running over it changes her shots for about 10 seconds: fire (burns the front rows), lightning (jumps through the crowd), rockets (blow holes). Each big robot drops a different one. Her own gun stays as designed. DONE December 29 (src/cores.gd, src/arms.gd). The rocket core and its rockets are green, red is for danger only. Wave 3 now really sends its brutes and drill racers, before it never did.
15. DONE. Coins and a shop after a boss. His idea, December 29:
    - After (or during) the celebration the total score flashes with the rank and turns into coins. Not one for one: the amount follows the rank.
    - The coins explode out of the score, land on the ground, then fly into the hero, like a jackpot. She does a small celebration: a hop and a "Woohoo!".
    - When the next wave starts the power gates cost coins. Two to three rounds of them. After the first boss there is usually enough for only one, unless she did exceptionally well.
    - One that is too expensive is grayish, perhaps with a crossed circle or an X. The price floats in the power-up.
    - Ask him the open questions one at a time, then concept art options, then build.
    - Stephen, December 29: the prices should float ABOVE the gates. Asked for generated pictures of that (mockups/shop-01).
    - CHOSEN December 29: number 3 (mockups/shop-01/above.jpg). Huge 3D gold numbers above each gate with small coins circling them. Too expensive: gray stone number, gray coins, gray gate. NO red X (his correction, December 29).
    - December 29: built (src/jackpot.gd, shop rules in src/battle.gd). Purse by rank S 160, A 110, B 80, C 50, a quarter more after the second boss. Two rows of gates after the first boss, three after the second. Prices 45 to 120, a second one of the same kind costs half as much again. Coins left over come along to the next shop. Running through a gray gate buys nothing.
17. The big banner when the overdrive or the black hole is ready goes away, it hides too much. Her voice line announces it, the glowing UNLEASH button stays (Stephen, December 29). DONE.
18. Cabinet: after pressing, the green button turned into a smaller, static button. It must stay the same button and only go down, lit or not depending on what is going on (Stephen, December 29). DONE: assets/arcade/button.png, every step cut from the same painting.
19. Cabinet: the coin door has a blurred after image around the slot. Clean it. And the coin should really go into the machine, animated (Stephen, December 29). DONE: door repainted from itself, coin flies over, turns its edge, slides in, the lamp turns green. The lamp waits in amber now, red is for danger.
20. Character select: the heroine moves a little, an idle animation. When one is selected her name flashes, a sound plays, and she says something. Vega: a cheeky high pitched little laugh, "let's do this!". Nyx: "This will be too easy!" (Stephen, December 29). DONE (tools/art/film/select, assets/arcade/*_idle.ogv).
21. When you die: buttons on the screen to go back to the menu or to change the difficulty (Stephen, December 29). DONE, also on GAME OVER and the score table.
22. A comment button on the cabinet screen too: he wants to be able to leave a comment from every menu (Stephen, December 29). DONE.
23. No camera zoom when the coin goes in, the coin animation itself stays (Stephen, December 29). DONE.
24. DONE. After the boss kill film (Stephen, December 29): take out the "Woohoo, we did it" line and the celebration animation that play afterwards, the film does that job. When the film ends, go back into the game with the troops still cheering (the same cheering sound as in the film if possible), then back to the action. The blue soldiers should pump their fists and clap. The heroine stands in a pose with her hip popped out and the weapon on her shoulder when the game comes back.
    - CHOSEN December 29: pose A for both, seen from behind, looking back over her shoulder. Nyx holds her gun lower, by the handle on top, not on the shoulder. The heroines keep EXACTLY their size from the game. Smooth, filmed movement, never like cut out paper.
25. The mortar sound is too puny. BUILT, he still has to choose: DEV, Sounds, four options and the old one (tools/audio/punch.py). He wants more options that hit harder, to choose from (Stephen, comment on the page, wave 1, December 29).
26. DONE. When the boss says "This isn't over" and rises, he takes no damage until he is really attacking again (Stephen, two notes in the game, December 29).
27. DONE. While the overdrive ability is running, runners in range die by themselves, no tap needed (Stephen, note in the game, December 29).
28. Some of the boss's sword and melee attacks do not look like they hit the troops. Go through all of them until every blow visibly connects (Stephen, note in the game, December 29).
    - THE CHOP AND THE CHARGE are the first moves made by docs/animation-method.md: two versions each, video, pop-up.
    - Stephen, second note, December 29: the left to right swipe does not look like it hits us. The sword should really come across the area of damage, he may have to lunge forward and across the lanes. Mockups first, for discussion.
    - CHOSEN December 29: "Lunge": he lunges forward, the blade sweeps flat through the troops, lane by lane, and they fly one after the other when it reaches them (mockups branch, sweep).
29. DONE. Fire looks flat: the fire effect, the runners' explosions, everything with fire. And the light should fall on the world around it more naturally (Stephen, note in the game, December 29).
    - The flat fire he meant is the WEAPON UPGRADE (fire core), and the runner explosions too (Stephen, December 29). Both filmed in the cinematic style.
    - HE CHOSE (December 29): cinematic fireball, real rolling fire like in a film with dark smoke (mockups: booms, the left one). Filmed, used for runners, shells and traps, standing in the world and not on top of it.
    - Second note, December 29 (wave 1, VEGA, 62 s): this fire still looks super flat and terrible. Film real fire, options first.
30. DONE. The gate the enemies come out of: more detailed, higher resolution, more interesting (Stephen, note in the game, December 29). Mockups first.
    - Second note, December 29: too low poly, polished like a true AAA game, options to choose from.
    - CHOSEN December 29: the war fortress (mockups branch): two armored towers built into the rock, half raised blast door with yellow black teeth, tunnel with red lights going into the depth, steam.
31. DONE. No banner across the screen that announces wave 2 and the name of the enemy, it goes right into the wave (Stephen, note in the game, December 29).
32. DONE. On Medium and Hard one of the power-ups you can buy is "fewer traps", it lowers the traps by a sensible percentage (Stephen, note in the game, December 29).
33. DONE. Whoever stands in the power-up lane when a trap comes through always takes some damage, to her and to her troops (Stephen, note in the game, December 29).
34. DONE. The steamroller in wave 3 looks far too low resolution. It needs a high definition, polished one (Stephen, note in the game, December 29). Mockups first.
    - CHOSEN December 29: the furnace drum, ribbed steel with glowing hot slits, thick rings (mockups branch, vehicles).
35. DONE. Take the switch to 2D out completely, there is no way back from it (Stephen, December 29).
36. DONE. DEV menu: after a selection show clearly that it was selected and ask "Are you sure?" yes or no before it happens (Stephen, December 29).
37. DONE. Score and jackpot after a boss (Stephen, December 29, note in the game): the score runs up until it reaches the high score, the game says whether it is a new high score for you or not, then the score rumbles, shakes and explodes into a stream of coins with a jackpot sound. The better the score and the rank, the more extreme the effect. DISCUSS FIRST: show him the sequence before building it.
    - APPROVED December 29 (mockups branch, jackpot): run-up toward the high score with a bar, then NEW HIGH SCORE, shaking and cracking, then it bursts into real coins that bounce on the road and stream into her. About 6 seconds, a tap skips it. Rank C a handful, S floods the bridge.
    - Second note, December 29: the coins of today look pasted on. They have to belong to the world: lit, with shadows, bouncing on the road.
    - From the same note, done with item 24: no "Woohoo, we did it", no "woohoo" at the coins, and the old victory animation is gone after every boss (it broke Vega's costume).
38. DONE. On level 2 the jackpot sound goes off a lot for no clear reason, probably a bug (Stephen, note in the game, December 29).
39. DONE. DEV option "No defeat": she still loses soldiers and health, but there is never a game over while it is on (Stephen, December 29).
40. DONE. The cabinet's button and joystick look too perfect and clean, and disconnected from the rest of the machine. Tie them into it visually: same wear, same light (Stephen, note in the game, December 29). Mockups first.
    - HE CHOSE (December 29): worn original (mockups: controls, the top one).
41. DONE. On PC the shooting is hardly audible at the start of wave 1, and there seems to be a sound missing when items are being shot. The sound effects feel off in general (Stephen, note in the game, December 29).
42. DONE. While a weapon power-up is running (fire, lightning, rockets), runners die by themselves, no tap needed. The tough ones at the back still need a tap (Stephen, note in the game, December 29).
43. DONE. While the boss dies, Nyx's gun still fires: the muzzle flash stays visible. It must not (Stephen, note in the game, December 29).
44. DONE. The x2 power-up must be purple. And the diamonds do not look 3D and do not seem to rotate like the other power-ups (Stephen, note in the game, December 29).
    - CHOSEN December 29: the left design, a big cut diamond floating over a machine foot with prongs. Film a full turn.
45. DONE. After Yes or No in the DEV menu you are back in the DEV menu, so more can be chosen (Stephen, December 29).
46. The level music changes in wave 2 (Stephen, note in the game, December 29). Options to choose from first.
    - READY TO ASK: three ideas, 1 swarm, 2 heroic, 3 groove (mockups branch, wave2-music; preview wave2-music.mp4).
47. DONE. In overdrive there is a boxy, awkward box around the power-ups, where the colour effect leaves them out. It must not show (Stephen, note in the game, December 29).
    - Second note, December 29: grey box and colour distortions around almost every power-up in overdrive. Leave out the exact shape of the object, no rectangles.
48. DONE. "These enemies should start smaller and get bigger as they move towards the player" (Stephen, note in the game, wave 2, December 29; his picture is with note 1798593863932-5).
49. DONE. With "No defeat" on the game froze, because every enemy tried to finish her. The final blow must make her invincible until she has troops again, and this repeats (Stephen, December 29).
50. DONE. "Settings" in the pause menu. In it "Game": change the difficulty, turn the cutscenes off. Beside "Game" there is "Sound": one volume slider for the music and one for the sound effects (Stephen, December 29).
51. DONE. A weapon power-up on the road that is not picked up quickly blinks and then disappears, with a sound for the blinking and one for the disappearing (Stephen, note in the game, December 29).
52. DONE. The first boss's giant laser across all lanes fires a little faster, there is too much time to react. General rule: the time to react to boss attacks gets shorter with the difficulty, Easy is the most generous, Medium and Hard give less and less (Stephen, December 29).
53. DONE. The music cannot be heard over the sound effects in wave 1. The whole sound needs a better balance (Stephen, note in the game, December 29).
54. DONE. A power-up she already has, like "fewer traps", is not offered again after the next boss (Stephen, note in the game, December 29).
55. DONE. The train in wave 3 looks boxy, unfinished and pasted together from flat pieces. It must be a solid, finished 3D object (Stephen, second note in the game, December 29). Together with 34, mockups first.
    - CHOSEN December 29: the furnace locomotive, burning mouth with steel teeth, chains, side cannons, smoke. A real, solid 3D model.
56. DONE. The box at the bottom right that shows what is building up is REPLACED by the UNLEASH button when it is ready. The button shakes slightly, pulses from time to time, and now and then a jolt of energy runs across it (Stephen, note in the game, December 29).
57. DONE. Raiders who make it across the line never cost health while she has soldiers left. Only direct hits cost health. A runner costs health only if she stands in his lane and fails to kill him. Runners kill far more troops than ordinary raiders who get across (Stephen, note in the game, December 29).
58. DONE. The barricade shield: never red, when it is about to go it blinks in a yellowish colour. It looks too low poly, it must be a high fidelity, high resolution, well rendered 3D object (mockups first). And it slowly loses strength by itself during the level until it is gone (Stephen, note in the game, December 29).
    - HE CHOSE (December 29): the energy wall (mockups: barricades, the top one). Pylons with glowing cores, curved glass panes of light between them, a power box and cables at the foot.
59. DONE. The gray prices need 3D coins travelling around the numbers too, today they stand still (Stephen, note in the game, December 29).
60. DONE. Nyx's black hole: her gun first charges for two brief seconds, with an energy charging sound, and then unleashes the shot (Stephen, note in the game, December 29).
61. DONE. The new UNLEASH button looks terrible: too big, low resolution, cheap light (Stephen, note in the game, December 29). High quality light and effects. Painted designs first, he chooses, then filmed. The code-drawn lightning is out.
    - HE CHOSE (December 29): energy glass, the middle one of three. Slanted like her panel, blue edge, amber energy inside.
62. DONE. The line that just stays on the screen during the boss fight is visually confusing (Stephen, note in the game, December 29, wave 1, VEGA, 33 s). Take it away.
63. DONE. Enemies spawn and pour straight THROUGH the larger enemies that hang back, and can be seen through their bodies (Stephen, note in the game, December 29, wave 2, VEGA, 112 s). They must run around them, and a body must cover what is behind it.
64. DONE. When the boss kneels his knee hovers over the ground, it must touch the ground (Stephen, note in the game, December 29, wave 1, VEGA, 126 s).
65. DONE. The score breaking up and the coins still do not look good enough. Discuss how to get the output of a top, professionally made game: high resolution, well animated, high fidelity graphics, everything in one setting working together (Stephen, note in the game, December 29, wave 2, VEGA, 8 s). Films and options first.
    - HE CHOSE (December 29): the coin flood (mockups branch, burst-options.jpg, the middle one). The solid 3D gold digits crumble from the bottom up into a waterfall of real 3D coins that splashes on the road, piles up and rolls toward her.
    - COINS IN A NORMAL SIZE (Stephen): in the mockup they are far too big. Small beside Vega, about as wide as her hand, and many more of them.
    - THE RUN-UP STAYS (Stephen): first the score races up, played up a bit, dramatic, together with a ranking. Only then it crumbles into coins.
66. DONE. For every coin that flies into her body: the same coin sound that is heard when she gets soldiers or power-ups (Stephen, note in the game, December 29, wave 2, 15 s).
67. DONE. It looks like Vega stands on top of the danger ring, not inside it. It should gently rotate around her and be a 3D object as well (Stephen, note in the game, December 29, wave 2, VEGA, 44 s).
    - None of three new rings. He likes the CURRENT look of the danger area effects, but they need to be red and really animated, and she must appear INSIDE. Stay close to the style that is in the game (December 29).
68. DONE. The overdrive box is always this UNLEASH button. It fills up as she earns overdrive, until it is full (Stephen, note in the game, December 29).
69. DONE. Prices she cannot pay: no coins around them, the number plain gray, not sparkling. If she walks through such a lane the announcer (the voice of the game over screen) says "Not enough coins" (Stephen, note in the game, December 29; replaces 59).
70. DONE. The items look like they hover over the bridge. They must stand in the center of the conveyor belt as they travel down (Stephen, note in the game, December 29).
- KEEP: the way the front row of enemies dies now is good. Do not change it for the time being (Stephen, December 29).
71. HIS PLAYBOOK for all character art and animation (Stephen, December 29): docs/animation-method.md and docs/animation-prompts.md. His steps, in this order:
    - a. What went wrong with what he turned down, in a few plain sentences. b. What is done differently, five short points.
    - c. The best pictures of Vega, he taps one: the MASTER PICTURE. None: two new designs on different ideas.
      a and b DONE. c CHOSEN December 29: number 2, "ready to fight" = art/characters/vega/master.jpg.
    - d. The ONE animation he sees most: Vega running and shooting, seen from behind. Two versions the playbook's way, checked moving in the real game.
    - e. Video from the game: today's, A, B at full speed, A and B at half speed. One pop-up, the recommended first, with "Something is off".
      d BUILT, switched off (film.gd stance "a" or "b"): she stands and fires 75 % of the time, so it is the firing stance, not the run. A planted, B from the hip. e: the video is with him.
    - HIS ANSWER, December 30: "I like her current neutral stance, which allows her to move around, and I like the over-the-shoulder carry. Did I ask you to change this?" A and B are DROPPED. KEEP her neutral stance, how she moves and the over-the-shoulder carry. If she is ever redrawn: the SAME pose and motion, only a better drawing, and only after he says yes.
    - NO SECOND ANIMATION before he has picked the first.
72. THE PRIORITY LIST (Stephen, December 30: "Once you finish that, work on the rest of the priorities without stopping. And without my direct contribution for a while."). No pop-ups until he writes again. New looks are built switched off and collected for him, speed and fixes he asked for go in. Order:
    - 1 Vega sharper: SAME neutral stance, movement and shoulder carry (his pick, December 30), shown beside today's before it goes in. Then her run, fall and victory the same way.
      Built and switched off (`film.sharp`): the stance and the whole run, same poses, December 30. To show him. Still to draw: fall, victory, hop.
    - 2 faster start and 3 the freezes (with Codex). 4 Nyx sharper, same poses. 5 Hive Queen and Thresher to the Dreadnought's level. 6 the Dreadnought's chop and charge really hit.
    - 7 music for each wave (three ideas for wave 2 are ready). 8 the last cheap effects: bullet trails, shell casings, red cubes. 9 playtests with new people (needs him). 10 a reason to come back.
73. DONE. Vega stands nearer to the lens than the pickups, so she must be in front of their health bars (Stephen, in the chat, December 30). The bars hang in the 3D world now: heroines and troops cover them.
74. CARTOON, NOT REALISM (Stephen, in the chat, December 30, about the fireball at the boss's chop): "While I do want better graphics, I don't necessarily want realism per se. The explosion looks like a real fireball that I would see in real life. That's not what I'm going for. I want to keep our cartoonish aesthetics, but just have higher fidelity animations."
    - Redraw the explosion as a cel shaded one with ink edges and many frames. Then go through every other filmed or photo-like effect (fire weapon, burning enemies, smoke, dust) by the same rule.
75. The same for the flamethrower upgrade of the guns (Stephen, in the chat, December 30): "It looks too realistic from a realism perspective. I want excellent graphics, but within the art style of the game." Done together with 74: explosion first, then the fire weapon, both in one drawn style.
76. BULLETS, NOT FIREBALLS (Stephen, in the chat, December 30, on seeing the painted trails): "Vega is not shooting fireballs out of her gun unless she has the fire upgrade."
    - She shoots TRACER BULLETS (Stephen, same day): "Vega is shooting tracer bullets." A thin bright streak of light with a glowing tip, a crisp small muzzle flash, metal sparks where it hits. No flames. Fire belongs to the fire upgrade alone.

77. HIS PICK for the fire upgrade (December 30): the rolling stream "I like this fire effect", then the single drawn flame "I like this too. THIS IS THE RIGHT ART STYLE." The single flame is in, the rolling fireballs burn on the raiders. Drawn explosions in the same style are in.
    - "Remove the bullet casings though": none while she has the fire upgrade. DONE.
    - "Maybe smoke could come out of gun when using this upgrade." DONE, drawn, also for a moment after the fire runs out.
78. OPTIONS FOR ALL EFFECTS, game ready (his words in the rules above). Several finished versions each, filmed in the game: tracers with muzzle flash, hits, explosions, smoke, boss lightning and lasers, shield, coins and pickups sparkle.
    - Bullets: his pick 1 SLIM (December 30), tracers, flash, metal sparks and solid brass shells. IN.
    - Explosions: three finished ones filmed in the crowd (siege.look 0 mushroom, 1 round burst, 2 ground blast), sent to him, not answered yet. My advice: mix them by cause. Mushroom stays until he picks.
79. BURNING ENEMIES TURN TO ASH (Stephen, in the chat, December 30): "If we are burning enemies with a flamethrower, they should have a unique death where they catch on fire and turn to ash." Goes with the fire upgrade. Only that weapon; the way the front row dies otherwise stays. DONE: own drawn animation for each of the three waves.
80. THE FIRE IS INSIDE THE CROWD, NOT ON TOP (Stephen, in the chat, December 30, about the flame in wave 3): "If the fire plume is deep into enemy territory you shouldn't see it on top of them. It should literally be inside and in between them, burning them from between their ranks. It wouldn't be totally visible. It just looks pasted on top of them. This is the sort of cut and paste and uninterlocked world that I'm trying to avoid. I do think the art style is the right direction though."
    - DONE: the crowd now has depth (interlock in bridge.gd), the flame is a strip in the world that dives in between the ranks, flame tongues come up around it. Explosions are hidden by whoever stands in front of them too.
81. ART RULE NUMBER ONE written down at his request (December 30): ONE LIVING CARTOON WORLD, in docs/art-style.md and CLAUDE.md. DONE. Next: go through every effect in the game with its six points and fix what still looks like a sticker (boss lasers, sword, missile rain, coins, power gates, pickups, black hole, shield).
    - Boss attacks checked, December 30. IN (a mistake): no fire blast any more from blows that are not fire (Queen, Thresher).
    - BUILT, SENT TO HIM AS A FILM (boss-attacks.mp4), NOT LIVE: drawn laser and ball of power (siege.cel), furnace with the approved flame (yard.drawn), drawn smoke and dust in four ages (always on in the branch, so the branch goes live only after he has seen the film).
    - BUILT, NOT LIVE: the acid of the Queen drawn by hand (same switch, siege.cel), picture sent.
    - Next with the same rule: drone beams, sword blade, power gates, black hole, shield, coins.
    - OPEN, told to him: the ash deaths use the pictures of the clip. His method says every pose of a character is drawn again. Redrawing all 60 costs about 4 dollars.
    - Sharp Nyx waits: no second animation before he has picked the first (docs/animation-method.md).
82. (HIS PICKS, December 30: "Yes, use them" for the rules in docs/color-rules.md, "1 Crimson" for the Queen's poison. The other fixes are shown to him first, switched off: palette.gd strict.) COLOUR RULES (Stephen, in the chat, December 30, with a picture of the Queen's drone beams): "Because this is a chaotic game, the player needs to be able to rely on colors to communicate information quickly. Dark red should almost always be bad, and green should almost always be good. I'm concerned that some of these poison attacks could be confusing, as they are not immediately clear they are negative. I see a green circle on the ground, and it doesn't immediately communicate to me if that's somewhere I should stand or shouldn't stand. We need some standardized color rules for the player and everything in the game. Can you make a series of rules for me to review based on this methodology, and then make sure our current game aligns with those rules, and if it doesn't, suggest alternatives for each issue identified?"
83. DONE. Name entry for the leaderboard (Stephen, in the chat, December 30): "When selecting your alphabetic characters for the name for the leaderboard, clicking up should move towards A, clicking down should move towards Z."
84. DONE (his yes, December 30). ALL BUTTONS INSIDE THE CABINET SCREEN (Stephen, in the chat, December 30): "All of the buttons for the game when you are in the cabinet view should be on screen in the cabinet itself. Right now we have difficulty and menu buttons hovering above the cabinet. I want them actually in the game, like you're navigating menus in the arcade cabinet itself."
85. IDEAS FROM HIS WIFE (announced in the chat, December 30): changes to the overdrive effects, and a few updates to the boss fight of the first level. He sends them next. Write each one down here in his words, then plan and show before changing anything.
86. DONE (25% medium, 50% hard). (Stephen, note in the game, December 30, wave 1, VEGA, 126 s) "I think the boss needs more health on medium and hard difficulties in the second phase. I would say maybe 25 or even 50% more health, as he's dying a bit too quickly."
87. DONE (UNLEASH opens the belts for 10, 8 or 6 seconds, and a small squad gets more containers). (Stephen, note in the game, December 30, wave 2, VEGA, 269 s; "Overflex" is the dictation, he means Overdrive) "When using Overflex to find a boss, it should start spawning the opportunity to recover some of your squad. So troop containers should spawn. I'm not sure how many, as I don't want to make the game too easy. But I'm a fairly skilled player, and I'm unable to beat this boss, because my squad has been obliterated and there's no opportunity to recover it."
88. DONE. (Stephen, note in the game, December 30, wave 2, VEGA, 303 s) "I don't think you should be presented with health pickups during a boss fight on medium or hard difficulties. This makes it a little too easy, I think."
89. (Research and proposal: docs/tap-targets.md) SHIELD AND TAP TARGETS, DISCUSS FIRST, BUILD NOTHING YET (Stephen, in the chat, December 30): "In the second phase of the Dreadnought, I think a blue energy shield should generate on his free arm, not the arm with the sword. While he's in his animation with the sword coming out, everyone should keep shooting at him, but he should be blocking it with the energy shield to explain why he's not taking any damage. Then, while you're fighting him in the second stage, he should have more health. On the medium and hard difficulties, this should be pronounced. To defeat the shield, I'm imagining a Time Crisis style event where you have to actually tap on different parts of his body to break them and beat the shield. The kind of thing where if you don't tap on them quick enough, you take damage. Look up some Time Crisis video boss fights to see an example. This is classic arcade stuff. Then, before implementing anything here, let's discuss the best way to implement this game mechanic. I think this would be a fun mechanic to use on mini-bosses and bosses, to break specific parts of their body or prevent specific attacks. In this instance, I'd like to use it to break the shield. However, I don't want to change the art for his arm too much, because ultimately the cutscene has his arm looking a specific way, and I don't want that to change."
90. DONE. (HIS PICK, December 30: "1 Lightning", with the liquid of 92) OVERDRIVE BUTTON, first idea of his wife (Stephen, in the chat, December 30): "For overdrive, she mentioned that even though the character is saying overdrive is ready, she plays with the sound low so she's not hearing it. I don't like the big banner across the screen, but we need to make the button draw more attention to itself. I think while it's charging, it should be largely gray, and when it's ready, it should start flashing, pulsating, grow bigger, have lightning, just more things to draw the attention of the player to it, without looking corny or cheesy. Please mock up several options for me to choose from, or discuss with me." Several finished ones in the real game, side by side, then ONE question. No big banner.
91. DONE. (HIS PICK, December 30: "I like number 1, but I would just tone it down a little bit.") OVERDRIVE LIGHTNING ON VEGA (Stephen, in the chat, December 30, last of the ideas for now): "While in overdrive mode, the lightning effect on Vega is kind of corny looking. We need something more aligned with our art rules." Several finished ones in the real game, then ONE question, after 90 is answered.
92. DONE. LIQUID IN THE UNLEASH BUTTON (Stephen, in the chat, December 30), done together with 90: "Can the unleash button filling up look like it's a sloshy liquid that's filling it up from left to right? I think the current just straight line moving from left to right, adding saturation, is kind of boring and not a very cool effect."
93. THE START OF A LEVEL (Stephen, in the chat, December 30, "Number 1", more follow): "When starting a level, I think the power-ups shouldn't appear until a few seconds in. So basically the bridge should be empty when you load in. Also, I think the character should walk in, strike a pose, and say their signature line. Vega would say, "Let's do this." Nyx would say, "It'll be too easy." Then the player can move after they walk in and say their line with a cute pose, like a hip hop or something. They run over, grab their weapon, and the power-ups start coming."
   - Voice lines: check assets first, both may already exist. New movement only from the approved master pictures, docs/animation-method.md.
94. DONE (his yes: "It is really close. The only thing off is the countdown to continue timer is getting clipped at the top. Just fix that one item and then put it in."). STEP BACK TO THE CABINET WHEN SHE IS DOWN (Stephen, in the chat, December 30; build together with 84): "When down in game, I think the camera should zoom out. Like imagine the player is standing at the cabinet playing the arcade game. They lose, they take a step back. The camera zooms back to see the full cabinet again, and the down screen shows what it shows currently, but it's on the actual cabinet screen, and it follows the natural curvature of that screen, and lighting effects and so on. And so putting the coin in the machine to try again is similar to starting the level, where you tap the coin and then it goes into the machine itself."
95. DONE. UNLEASH BUTTON WITHOUT THE BOX (Stephen, in the chat, December 30; part of 90 and 92): "I do not like the dark black box and blue outline around the dark blue box from the unleash button."
96. (Laser designs 1 to 3 in art/characters/soldier/special, wait for his pick) SPECIAL SOLDIERS TO BUY (Stephen, in the chat, December 30, idea of his sister; think it through and present a few options first): "Once you get the money from the high score, which I have ideas to improve that, you should get a menu, just briefly, to buy different types of soldiers, and you can spend the money on that. We should have special soldiers that are unlocked with each boss fight. So maybe there would be a mortar soldier and a laser cannon soldier. If you buy them, then those soldier spawns would start appearing in the soldier packs. I think we got to think about the packs like almost like a slot machine, in that certain packs would be more rare than others and maybe include unique things for the player once you break it open. Right now, let's just keep that with the special soldiers, which would be first available after you beat the first boss. Let's start with the laser cannon soldier and mortar soldier designs and mechanics. Think through this and then present to me a few options. But these should be something you have to buy. Then, in terms of the upgrade gates that you have to spend money on, let's just have one of those after you buy the soldiers that you could still walk through and get one more upgrade. I would get rid of the multiple waves of upgrade gates. Let's just have the purchase soldier screen and then one upgrade gate that comes through."
   - He has more ideas for how the money comes from the score. Wait for them.
Notes written inside the game are in the page's list "notes" (NOT "comments"). Last one read: 1798641428908-3.

## Later, he said so
16. Every explosion, laser and light effect casts its own coloured light on all objects, pickups, characters and the road, so the world looks like one place. DONE December 29 (tools/bridge3d/lamps.gd, every light has its own colour, eight at once, the strongest first).

## Done lately
- The Thresher's big set: two real saw blades roll down two lanes, the furnace sets half the deck on fire, and he charges down a lane, rams the road and walks back.
- Hive Queen's big set: she dives on her own shadow, rains acid that stays on the road, and sends laser drones that can be shot down. Filmed effects, green light on everybody near them.
- Curved glass edge around the screen during play, medium (chosen).
- Menu music: "Quiet evening", soft 8 bit with almost no drums (chosen), quieter than the battle music.
- Full screen on a phone runs behind the camera instead of leaving a black strip, the bars stay below it. To confirm on his phone.
- Reduced startup texture data by 2.41 MiB by skipping two unused Dreadnought maps in staged builds. Source model unchanged.
- Airborne squad performance (Codex): each beam endpoint is read once per light query, the picture stays exactly the same.
- Name selection: the letters stand in the middle of the console screen, arrows above and below, OK underneath, and the joystick works there too.
- Dreadnought phase 2, filmed and playable: he goes down, the road is empty and the music sinks, then he rises, the plasma sword grows out of his broken arm, "This isn't over." Overhead chop, wide sweep there and back, bull charge. Health and pickups come after he has stood up. DEV menu, Bosses, "Sword phase" jumps there.
- Death screen: the shake calms down, Vega says "Yes! Let's do it!" when you continue, Nyx "Ha! Round two, baby!", both breathing films shot again without cut-out faults.
- Title screen: Vega and Nyx take turns, two new Nyx pictures drawn from her sheet.
- Sound: 8 bit slot machine set (chosen), levelled against the music. Chiptune battle music (track 2, chosen) and boss music. Nyx has her own win lines.
- All menus on the monitor: pixel letters on the frozen game, an arrow for touch, mouse and keys. Pause, DEV and the notes box (chosen style A).
- Overdrive ready: cut-in banner, she calls it out, and the UNLEASH button hovers just above the panel without covering it. Nyx has her own: BLACK HOLE READY.
- Tap a power-up: she runs to its lane, everyone fires at it, and it wears a bright outline. The automatically shot one has the same outline.
- Runners: flare, lit lane, bells. Tap him and she runs into his lane. Every special enemy that kills soldiers has to be tapped.
- The heart is gray while health is full, and keeps turning.
- Filmed continue screen: heavy breathing, announcer counts, CONTINUE pulses, she stands up and cheers, or throws the weapon down and says "No fair!"
- All belt items turn, filmed for a full circle. Green heart.
- Neon cabinet, unarmed start, black hole, empty belts after a boss, gentler Easy.
