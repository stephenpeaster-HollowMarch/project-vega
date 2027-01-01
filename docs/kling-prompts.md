# THE KLING RULE. Read this whole page before EVERY prompt for a cutscene or QTE

Stephen, December 30: "Please write a permanent rule that you always have to check that instructs you on how to correctly prompt for cutscenes and QTEs using Kling 4.5. Make this something you always check before giving me a prompt to pass over every single time."

The proven example is `art/bosses/duel/films/1-charge/prompt.txt`. His words about its film: "It turned out much better." Take the words that worked from it (`tools/art/duel/prompts.py` keeps the shared parts), but put them into the structure below.

## The steps, every time, none skipped
1. Read this page. Look at every reference picture again, at full size.
2. Write the prompt in the structure below, as a FILE.
3. `python3 tools/art/film_check.py look <prompt.txt>`: the machine check. Every fault is repaired.
4. A STRANGER (fresh reviewer who did not write it) gets the text of `film_check.py brief <prompt.txt> <pictures...>` and answers in writing.
5. `film_check.py pass <prompt.txt> <review.json>`. Without this stamp the file cannot be sent, the lock in tools/art/guard.py refuses it.
6. Send: the pictures one at a time, numbered on the picture, in upload order. Then the prompt, copied from the stamped file, never retyped. Then the settings.
7. ONE film at a time. The next prompt goes out only after he has seen the last film.

## The settings, said in plain words with every prompt
Kling ignores length and shape in the text. The APP decides. On December 30 the app stood at 30 seconds: 5 seconds of action were stretched to 30, and it was unusable.
- Length in seconds, the same number as in the first line and at the end of the last beat.
- 9:16. 480p draft first, then render THAT draft in 1080p.
- Multi-Ref, pictures in the order 1, 2, 3.

## The full reference sheet goes along, every time (Stephen, December 31)
"And then we will always include the full character reference sheet in any video requests, along with any other references that may be needed." For EVERY character, enemy and item that is seen: `art/sheets/<name>.jpg` (without writing; the ones in `labelled` are only for people). The start picture stays @Image1, then the sheets, then close-ups. In the opening: "@Image2 is the full character reference sheet of ...: the same single character from all sides, in poses, faces and details. Take the design from it, never its layout." The Dreadnought has three sheets, one for each state: phase1, shield, bare.

## Films with an exact first and last picture (Stephen's yes, December 31, 10:14 PM)
Only for moves IN THE GAME that start and end in a finished drawing (he stands, he strikes, he stands again). Kling 4.5 then takes a first and a last picture and no other reference: no sheet. It starts exactly in the first picture (no collage, no lost half second) and ends exactly in the last one, so nothing jumps when the game changes from one clip to the next. Rules: both pictures have the same size, the same green, the same feet. Everything he can reach during the move must fit inside the picture with room to spare: on December 31 the sword tip was cut off at the lower edge for ten pictures. Every key picture itself is drawn with the whole sheet.

## The structure, always this one (Stephen, December 31)
He sent an example of a good prompt: "All of our prompts should follow this same structure plus whatever else kling 4.5 needs." Then he sent the template itself: [docs/kling-template.md](kling-template.md), READ IT TOO, every time, and fill it in. Every prompt has these parts, in this order, with the heading in round brackets exactly as written here. What we learned about Kling 4.5 sits inside them.

1. **Opening, without a heading.** First words: length and shape: `5 seconds, vertical 9:16, 24 frames per second.` Then the pictures: every picture is named and gets one job. `@Image1 is the exact opening picture and the definitive reference for the design.` Then `Strictly preserve` with the full list: face, horns, armor, each arm, sword, shield, line art, colors. Then `Full-screen footage from the very first frame. Do not show concept art, the reference pictures or a collage.` The sentence about the white bar being only a label.
2. **(Video Concept)** Two or three sentences: what the film is, its one big idea, how it is shown ("through the amount of movement of body AND camera"), how it opens and in what picture it ends.
3. **(Character)** Kling 4.5 needs it: the whole design in words. Each arm by its side OF THE PICTURE, from the shoulder outward, what it carries, what touches what, where it points.
4. **(Background and Lighting)** The place, the palette by color names, the light and its direction, what stands there and what does not.
5. **(Camera Work and Animation)** One continuous shot, or exactly where the cuts are. Named camera moves (rapid dolly, low angle, orbit, whip pan, crash zoom), where the camera starts and what it never does. Hand-drawn 2D anime, cel shading, ink outlines. Smears, things that swing after the movement, sudden acceleration, brief slow motion at a peak yes or no, white impact frames. "Fixed camera is prohibited" stands here in every scene film.
6. **The beats**, each its own paragraph: `(0-1.2 seconds) ...`. From 0 to the end without a gap, about one to one and a half seconds each. In EVERY beat, in this order: what the body does (with weight, which foot, which arm), what the camera does at the same moment, the change of speed, the one drawn effect, and the pose in which the beat ends. The first beat starts in the exact opening picture, the last beat names the closing picture.
7. **(Must Stay the Same)** What holds in every frame: the shield, the sword, the sides, the number of figures.
8. **(Music and Sound)** `Sound effects:` which one at which second. `Music:` yes or no. `Voices:` yes or no.
9. **(Prohibited)** First what would ruin the figure: turning it into another one, doubling it, simplifying the design, parts that vanish or multiply, bent joints, feet that float. Then what would ruin the film: slow drift, limited movement. Then subtitles, text, logos, watermarks, collage, photorealism, 3D look. Nothing that the beats ask for.

**Exception: figures for the game** (a robot on flat green that I cut out myself). Same structure and same beats, but "fixed camera, no zoom, no pan" and a flat green background, because the game moves the camera. No sound part.

The template filled in as an example: `art/bosses/duel/films/template.txt` (our proven charge in this structure).

## What makes it ACTION
- Something explosive happens within the first second. No long preparation.
- Strong verbs: snaps, explodes, smashes, tears, leaps. "Heavy steps" gave a slow walk. "Seven huge running strides, three per second" gave a sprint.
- THE CAMERA MOVES TOO. A fixed camera made it dull. It drops low, races backward in front of him, shakes with every hit.
- The ground answers: concrete shatters, stones fly past the lens, dust, sparks, speed lines.
- 5 to 7 seconds for one film, about five beats.
- End in the middle of the movement, one instant before the hit, when a target or the next film follows.

## What a QTE film needs besides
- The places the player taps must be free and large while they are tapped. Say so in (Must Stay the Same).
- He stays in the picture and in front of the camera, his body never leaves the frame while targets are open.
- Win and lose are their own films. A change of state (shield breaks) happens inside one film only when that is its whole story.
- No heroine in the films. The game shows her.
- The game makes its own sound. The film sound is still described, otherwise Kling invents music and voices.

## Mistakes already made, never again
- "Camera low above the road" while the picture is seen from high above. LOOK at the picture before writing where the camera is.
- A thing the text needs, but no picture shows (his sword in film 3): attach a picture of it.
- "Soldiers fire" while no rifle is visible: say what is seen instead.
- Asking in the timeline for something that stands under (Prohibited).
- Sending four prompts at once, and older and newer versions side by side. He gets ONE, the valid one.
- Drawing broken glass myself. Kling breaks things better: give it the start and the end picture.

- A thing described that no picture shows is drawn wrongly: leave it out, or say "completely outside the picture".
- An arm that moves away must also be told where it comes back to.
- "It" for two things in one sentence. Name the thing.

## After every film
Downloading a finished film from the storage of the film service (rfab-media on Amazon) is allowed for every film ordered for Bullet Belles (Stephen, December 31, pop-up: "Yes, every film for the game").
Look at it four pictures a second, from start to end. Write down here what worked and what did not, in one line each.
- December 30, charge, first prompt, 30 s: the shield holds perfectly, everything far too slow.
- December 30, charge, action prompt, 5 s: crouch, white impact frame, sprint, leap, all as written. Shield right in every picture. The label bar never showed. At the end he fills the picture as asked. Weak: from 1.2 to 3.7 s he hardly comes closer, and in some strides the shield is cut by the right edge and the cannon points at us. Next time: say how large he is at the end of each beat, and "the whole shield stays inside the picture".
- December 30, shield breaks, 6 s in 1080p: hail of bullets, web of cracks, burst in slow motion are superb. WRONG: his sword was missing (Stephen saw it at once), because the prompt said "completely outside the picture" and the start picture cut it off. And after the burst, where the prompt let the cannon arm swing away and come back, Kling lost the arm: cannon over the head, a claw hand, an empty tube, then a head with one fin. LESSONS: the sword belongs INTO every start picture, never cut off. Never let the cannon arm swing: "forearm, cannon and clamp stay where they are, only his head and chest are thrown back". Nothing after the climax: end the film in it.
- Repaired without a new film: tools/art/duel/sword_in.py paints the sword and the clamp plate in, the film ends in the glass at 4.4 s in a white flash.
- December 31, he goes down on one knee, 6 s in 1080p: the fall, the sword in the road, the glowing cracks, the push-in and the burning eyes at the end are superb. The close-ups of both arms worked: from 2.3 s on everything sits right. WRONG: an explosion ON the shoulder of the cannon arm tore the whole arm off (1.1 to 1.5 s), then it was back. LESSON: never let anything explode on a shoulder or joint that must stay whole, use chest, hip or road. Repair: cut at the white impact frame (pictures 27 to 37 out, 5.6 s left). A white impact frame is a free place to cut, always ask for one.
- The reviewer needs the approved view of every difficult part BESIDE the film picture, otherwise he judges the buried sword as a "tube".
- Before film 4 (seven strangers needed): work out on the start picture WHAT STANDS BETWEEN camera and robot. A camera that sinks behind other figures hides him. And count the way: at 1.5 times his size he has gone only a third of the way to the camera, so three strides, not five. When two reviewers contradict each other, the plan is wrong, not the wording.
- December 31, he rams the soldiers, 6 s, 480p draft: from 2.3 s on superb: sprint, line-drawn impact frame, four soldiers in the air, last stride from below. Exactly four soldiers, sword on the correct side, shield whole. WRONG: for half a second it showed the three reference pictures as a collage with their labels, although the text forbids it, then he stood still until 1.9 s. LESSON: count on the first two seconds being lost, never put anything needed there. Weak: in slow motion the soldiers hang almost still, and while he runs the shield arm swings out to the side (2.5 to 3.2 s). Repair: start at 2.3 s.
- December 31, sword figures on green for the game (3 s, Kling 4.5 over the interface, start picture + end pose + design as references): chop with shield, chop and sweep without. The end pose is met exactly, clamp, cannon and shield hold in all three. The first 0.6 s are lost: a collage of the references, or he starts from another pose. The blow itself takes only 2 or 3 pictures. LESSON: cut the start off, use the end pose of one film as the start of the next.
- December 31, orders for game figures (rise from the knee, sweep): a fresh director found in the first ones that the KEY PICTURES did not agree (feet slid, the cannon arm was a whole piece shorter, sword and shield changed size). No wording mends that. LESSON: make ALL key pictures of one move from ONE good drawing, only the arm that moves is drawn anew ("everything else stays exactly, line for line"), and lay them side by side before the prompt is written.
- December 31: the 3D pose guide lost the red forearm, and every drawing made from it lost it too. LESSON: a guide may lack nothing that the sheet shows, or its lack is named in the order.
- December 31: where the sword or an arm passes in front of a leg that moves, say WHEN it passes and where it stays afterwards, or leg and blade melt together.
- December 31, night, nine figures on green with EXACT first and last picture (boss 1: sweep with and without shield, getting up, breathing): nine of nine usable at the first try. No collage, no lost half second, nothing jumps at either end, shield and legs whole in every picture. What made it work: (1) the first picture is the sharp cut-out from the game itself, the last one the same drawing with one limb drawn anew, (2) one movement in three seconds, never two, (3) the way of the sword told station by station with what it passes IN FRONT of, (4) a stranger read each order twice, (5) "one even slow speed": Kling draws it on threes, sometimes on sixes, and may rest for ten pictures in the middle. So choose the pictures for the game by the ANGLE of the blade, not by time.
- A standing picture among the references pulls every pose back to standing. For a crouch it took the 3D pose guide and the kneeling drawing as the base.
- January 1, the soldier cheers, 5 s on green with EXACT first and last picture, both the same drawing: usable at the first try, knees, push, fist and rifle as written, nothing jumps at either end. What made it work: a stranger read it twice (the rifle is held in its LOWER THIRD, not in the middle; a level rifle would have gone through the head), the rifle never turns, dead stop at every top, he stands smaller in the picture so the raised rifle fits. Weak: single smeared drawings in the fastest moments (17, 36, 37, 98): leave them out when choosing.
