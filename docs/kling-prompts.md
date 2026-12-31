# THE KLING RULE. Read this whole page before EVERY prompt for a cutscene or QTE

Stephen, December 30: "Please write a permanent rule that you always have to check that instructs you on how to correctly prompt for cutscenes and QTEs using Kling 4.5. Make this something you always check before giving me a prompt to pass over every single time."

The proven example is `art/bosses/duel/films/1-charge/prompt.txt`. His words about its film: "It turned out much better." Start every new prompt from it (`tools/art/duel/prompts.py` keeps the shared blocks).

## The steps, every time, none skipped
1. Read this page. Look at every reference picture again, at full size.
2. Write the prompt from the blocks below, as a FILE.
3. `python3 tools/art/film_check.py look <prompt.txt>`: the machine check. Every fault is repaired.
4. A STRANGER (fresh reviewer who did not write it) gets the text of `film_check.py brief <prompt.txt> <pictures...>` and answers in writing.
5. `film_check.py pass <prompt.txt> <review.json>`. Without this stamp the file cannot be sent, the lock in tools/art/guard.py refuses it.
6. Send: the pictures one at a time, numbered on the picture, in upload order. Then the prompt, copied from the stamped file, never retyped. Then the settings.
7. ONE film at a time. The next prompt goes out only after he has seen the last film.

## The settings, said in plain words with every prompt
Kling ignores length and shape in the text. The APP decides. On December 30 the app stood at 30 seconds: 5 seconds of action were stretched to 30, and it was unusable.
- Length in seconds, the same number as in FORMAT and at the end of the TIMELINE.
- 9:16. 480p draft first, then render THAT draft in 1080p.
- Multi-Ref, pictures in the order 1, 2, 3.

## The blocks, in this order
1. REFERENCES. Every picture gets one job, and what NOT to take from it. @Image1 is the exact opening picture. The sentence about the white label bar is always in it.
2. FORMAT. Length, 9:16, 24 frames per second, one continuous shot or exactly where the cuts are.
3. LOOK. Hand-drawn 2D anime, cel shading, ink outlines, colors by name, light and its direction, drawn effects.
4. PACE. For action: "high-speed anime battle scene, not a slow walk", speed lines, smears, white impact frames. Says whether there is slow motion.
5. THE CHARACTER. The whole design in words. Each arm by its side OF THE PICTURE, from the shoulder outward, what it carries, what touches what, where it points.
6. THE PLACE.
7. CAMERA. Where it starts (as in @Image1), how it moves, how it reacts to hits, what it never does.
8. TIMELINE. Beats in seconds, from 0.0 to the end without a gap. One main action per beat. The last beat names the closing picture.
9. SOUND. Sound effects yes or no, and which one at which second. Music yes or no. Voices yes or no.
10. RULES. What must stay the same in every frame: the shield, the sword, the sides, the number of people.
11. AVOID. The last line, short: subtitles, captions, text, logos, watermarks, user interface, collage, extra limbs. Nothing that the timeline asks for.

## What makes it ACTION
- Something explosive happens within the first second. No long preparation.
- Strong verbs: snaps, explodes, smashes, tears, leaps. "Heavy steps" gave a slow walk. "Seven huge running strides, three per second" gave a sprint.
- THE CAMERA MOVES TOO. A fixed camera made it dull. It drops low, races backward in front of him, shakes with every hit.
- The ground answers: concrete shatters, stones fly past the lens, dust, sparks, speed lines.
- 5 to 7 seconds for one film, about five beats.
- End in the middle of the movement, one instant before the hit, when a target or the next film follows.

## What a QTE film needs besides
- The places the player taps must be free and large while they are tapped. Say so in RULES.
- He stays in the picture and in front of the camera, his body never leaves the frame while targets are open.
- Win and lose are their own films. A change of state (shield breaks) happens inside one film only when that is its whole story.
- No heroine in the films. The game shows her.
- The game makes its own sound. The film sound is still described, otherwise Kling invents music and voices.

## Mistakes already made, never again
- "Camera low above the road" while the picture is seen from high above. LOOK at the picture before writing where the camera is.
- A thing the text needs, but no picture shows (his sword in film 3): attach a picture of it.
- "Soldiers fire" while no rifle is visible: say what is seen instead.
- Asking in the timeline for something that stands under AVOID.
- Sending four prompts at once, and older and newer versions side by side. He gets ONE, the valid one.
- Drawing broken glass myself. Kling breaks things better: give it the start and the end picture.

- A thing described that no picture shows is drawn wrongly: leave it out, or say "completely outside the picture".
- An arm that moves away must also be told where it comes back to.
- "It" for two things in one sentence. Name the thing.

## After every film
Look at it four pictures a second, from start to end. Write down here what worked and what did not, in one line each.
- December 30, charge, first prompt, 30 s: the shield holds perfectly, everything far too slow.
- December 30, charge, action prompt, 5 s: crouch, white impact frame, sprint, leap, all as written. Shield right in every picture. The label bar never showed. At the end he fills the picture as asked. Weak: from 1.2 to 3.7 s he hardly comes closer, and in some strides the shield is cut by the right edge and the cannon points at us. Next time: say how large he is at the end of each beat, and "the whole shield stays inside the picture".
- December 30, shield breaks, 6 s in 1080p: hail of bullets, web of cracks, burst in slow motion are superb. WRONG: his sword was missing (Stephen saw it at once), because the prompt said "completely outside the picture" and the start picture cut it off. And after the burst, where the prompt let the cannon arm swing away and come back, Kling lost the arm: cannon over the head, a claw hand, an empty tube, then a head with one fin. LESSONS: the sword belongs INTO every start picture, never cut off. Never let the cannon arm swing: "forearm, cannon and clamp stay where they are, only his head and chest are thrown back". Nothing after the climax: end the film in it.
- Repaired without a new film: tools/art/duel/sword_in.py paints the sword and the clamp plate in, the film ends in the glass at 4.4 s in a white flash.
- December 31, he goes down on one knee, 6 s in 1080p: the fall, the sword in the road, the glowing cracks, the push-in and the burning eyes at the end are superb. The close-ups of both arms worked: from 2.3 s on everything sits right. WRONG: an explosion ON the shoulder of the cannon arm tore the whole arm off (1.1 to 1.5 s), then it was back. LESSON: never let anything explode on a shoulder or joint that must stay whole, use chest, hip or road. Repair: cut at the white impact frame (pictures 27 to 37 out, 5.6 s left). A white impact frame is a free place to cut, always ask for one.
- The reviewer needs the approved view of every difficult part BESIDE the film picture, otherwise he judges the buried sword as a "tube".
- Before film 4 (seven strangers needed): work out on the start picture WHAT STANDS BETWEEN camera and robot. A camera that sinks behind other figures hides him. And count the way: at 1.5 times his size he has gone only a third of the way to the camera, so three strides, not five. When two reviewers contradict each other, the plan is wrong, not the wording.
- December 31, he rams the soldiers, 6 s, 480p draft: from 2.3 s on superb: sprint, line-drawn impact frame, four soldiers in the air, last stride from below. Exactly four soldiers, sword on the correct side, shield whole. WRONG: for half a second it showed the three reference pictures as a collage with their labels, although the text forbids it, then he stood still until 1.9 s. LESSON: count on the first two seconds being lost, never put anything needed there. Weak: in slow motion the soldiers hang almost still, and while he runs the shield arm swings out to the side (2.5 to 3.2 s). Repair: start at 2.3 s.
