# Bullet Belles

Read [AGENTS.md](AGENTS.md) first. This rule is repeated here so it is never missed.

## Questions

**Questions to Stephen always use the pop-up with ready answers** (AskUserQuestion), one at a time, the recommended answer first, and the picture it is about sent for this question, never "the one from before". The picture or video goes out ALONE in its own step, small; then a line of text that it is there; then at least twenty seconds of other work; only then the pop-up, in a step of its own ("I do not see the picture? Why do we keep having this problem", December 31). Never put a question in the text of a message, not even at the end. He has had to repeat this many times.

## His playbook
Stephen's private website "Stephen's game playbook" says what it takes to make a game with him, the living world above all. Read it before designing anything new. It is kept by the Claude in the chat "Game development
playbook" (his wish, January 1): when he says something new about how games are made with him, send it there by message, with his words and the date. Its posts for the Relay arrive here as messages that begin with
"RELAY POST": post them unchanged when they are safe for the public, and answer with the number. Never link or quote the playbook in public (this repository, the Relay).

## The queue

**The order of work stands in [the list of ten](docs/priorities.md). There is always one list of ten, and number 10 is ALWAYS "determine the next ten things to improve or make" (Stephen's permanent rule, December 31). Check and update it after every item and with every comment from Stephen (his rule, December 31). Every idea and possible improvement, from anybody, goes into [the ideas journal](docs/ideas.md) at once; nothing in it is built until Stephen takes it off that list. Never idle while it has an open line.** Everything Stephen asks for is kept in [the queue](docs/queue.md), so nothing is lost when a conversation is compressed. New requests go to the end. Finish the item in work, then look there for the next one. Only "front of the line" from Stephen jumps ahead. Update the file in the same commit as the work. Codex may read it to plan ahead, and takes only the speed, memory and size work it is given.

## THE HARD RULE FOR ALL ART (Stephen, December 30). Never skipped, enforced by tools/art/guard.py
1. **No approved reference, no art.** "If I ask you to make art and there is no reference image, you should immediately stop and ask me to make a reference image." This holds for every character, object and item, and for every state and side that will be seen (shield on, shield off, from the side, damaged). Stop, ask in the pop-up, make the reference, show it, wait for his yes, save it in `art/checks/passports.json`. From then on it is attached every time that thing appears.
2. **Checked point by point before he sees it.** "always double-check the reference rules before giving me any art to ensure there are absolutely no errors. Weapons should be held naturally. Shields should remain in place. Character elements should not change." A FRESH reviewer, who did not make the picture, answers every point of the passport in writing (`tools/art/check.py brief`, one ticket per picture in `art/checks/tickets`), above all WHERE things are fastened and HOW they are held. One fault and it does not go out. Nothing is sent without the stamp (`check.py pass`).
3. My own look never counts as the check. Not at small size, not on a contact sheet.
4. A picture whose POSE or HOLD is wrong is never the start of the next one. One wrong PART may be edited, one part at a time.
5. **NEW ART IS ALWAYS GENERATED** (Stephen, December 31, permanent). "I don't like it when you use cutting and copying and pasting to fill in animations that art should be generated for. It looks sloppy and isn't professional. I want a permanent rule that for any new art that's needed, we always generate it. We don't use copy and paste and cuts unless I explicitly approve it. If you think it makes sense to, you can ask me, but I would prefer a polished look over doing that approach." So: a pose, a picture between two pictures, a missing limb, a new side: ordered from the picture or film model with the approved references, or made by Stephen in Kling from my prompt. Never put together from pieces of other drawings, never turned, bent, cloned or patched by code. Cutting a finished generated drawing free of its background, making it sharper or larger, and light, dust and fire on top are no new art and stay allowed. Anything else: ask him first, for that one case.
6. **LOOK LIKE A PLAYER WHO WANTS TO FIND A FAULT, AND NEVER HIDE ONE** (Stephen, December 31). "You don't seem to notice mistakes like missing limbs or weird and awkward cut out lines that I can easily see and other players will easily see. Don't take for granted that people won't notice this and that it doesn't dramatically diminish the quality of the game." It happened like this: I saw that the boss had no lower leg while he stood up, put dust over it, sent the video and said nothing. Every new animation is looked at picture by picture and enlarged, by a fresh reviewer who counts arms, legs, feet, hands and weapons in EVERY picture and follows every outline for cut lines, holes, floating parts and jumps. A fault is mended or told to him in plain words before he looks. It is never covered with dust, smoke, light or speed. The stamp (`check.py game`) refuses without that answer.
7. **THE WHOLE REFERENCE SHEET, EVERY SINGLE TIME** (Stephen, December 31). "Don't forget, when generating new art for a character, you should always reference its full reference materials, including its entire reference sheet. Every single time." Every order for a picture or film with a character, enemy, boss or item takes along: its complete approved sheet, the approved view from this side, and close-ups of the difficult parts. The guard refuses an order without the sheet. No approved sheet of this state: stop, make it first. ONE EXCEPTION (Stephen, December 31, 10:14 PM, pop-up, "Yes, exact pictures"): a FILM of a move in the game that starts and ends in a finished drawing may be ordered with its exact first and last picture instead of the sheet, because the film model takes only one of the two. Every DRAWING made for it still gets the whole sheet.

## Every mistake Stephen finds gets a test (his pick, January 1)
Whatever he finds by eye (a sliding foot, something floating, a part that jumps or is missing) gets a test of its own, so it never comes back. Mend the general cause, never only the one spot.

## MEND THE CAUSE, NOT THE PICTURE (Stephen, January 1, 9:16 PM, pop-up: "Yes, with the lock"). Enforced by tools/art/check.py
His words: "Record a note to yourself to avoid "lazy" solutions to problems like the one we just discussed." He had said the flamethrower moves badly through objects. I made the jet swerve
round the power-up: the ugly cut was gone from the picture, and nothing was solved, the fire still touched nothing. The cause was that it never aimed at the power-up at all. The same pattern
before: dust over a missing leg, a fall played backwards as getting up, pieces pasted together, soldiers made see-through. Each time the sight of the fault was taken away and not the fault.
1. **Three sentences BEFORE anything he reported is built**, in `art/checks/causes/<name>.json`, for effects, rules and code as well as for art: what would REALLY happen here, in this world? Why
   does the game do something else (the cause, looked up in the code, never guessed)? What would Stephen object to in this solution? If I can name it, I do not build it.
2. **Words that mean a workaround:** avoid, dodge, hide, fade, cover, shrink, skip, reverse, reuse, switch off, see-through, blur. If one of them describes my solution: stop, solve the cause, or ask
   him for that one case.
3. **He gets the plan in one line before I build it** ("the fire will hit it and wash over it"), so he can stop a bad idea before hours go into it. Work goes on, it is no question.
4. **The lock:** `check.py cause <name>` before building, and `check.py game` refuses a video without it and without the fresh reviewer's answer to "does this solve the cause or only hide it?".
   `tools/art/prove_cause.py` plants the lazy solutions of the past and must catch them all.

## ACT IT OUT FIRST (Stephen, January 1, about 11 PM, two pop-ups: "Yes, with the lock" and "Yes, all three"). Enforced by guard.py and check.py, proved by tools/art/prove_hold.py
His words, about a drawing of Vega running with her cannon: "What do you think I would have against this picture?" and "Consider how a heavy weapon like this may be held naturally by a soldier when they've
mounted it on their shoulder. Where would the hand be holding? Where would the trigger be squeezed, and so on?" Nobody held the grip, one arm was missing, the cannon lay on her back. The order had said "both
hands, on her right shoulder", but the drawing attached to it as a model showed the empty grip, and I had looked only at the feet.
1. **Before someone holds, carries or uses something in a picture:** work out how a real person does it (what carries the weight, what each hand does, where the trigger is), build it once with a 3D figure,
   and he approves that hold. It stands in `art/checks/holds.json`; every order names it (`"acted_out"`).
2. **References must match the plan.** A fresh reviewer compares EVERY picture attached to the order with the planned hold (`check.py refs`). One that shows another hold is not used, even if it is our own finished drawing.
3. **Always the whole figure.** Every check begins with who holds what and whether both arms are there, whatever part was changed.
3b. **Where it POINTS is measured** (Stephen, January 2, 12:30 AM: "Remember, it needs to look like the gun is pointing downrange towards the approaching enemies." and about Nyx "Her weapon looks like it's pointing off
   to the right the entire time, even when she's facing forward."). In battle barrel, shots and enemies lie on one line, standing, running and turning, measured with the game's camera and seen in motion as a 3D doll on
   the real bridge BEFORE a drawing is ordered (`aim` in holds.json, the lock refuses without it). He picked "A, straight at them".
4. **One mistake means checking the whole set.** `check.py fault <set> "<what>"` closes the set (`art/checks/sets.json`) until every picture made the same way was checked for it (`check.py set`).

## Honest tests, and what was NOT checked (Stephen's pick, January 1, 12:21 PM, from his playbook)
- **A test counts only after it has caught a fault planted on purpose.** Every new test gets such a proof (`tools/look/drawings.py --prove` is the pattern). On January 1 a new test said "passed" although a check in it had failed.
- **Every update tells him in one line what was NOT checked** ("not tried on a real phone"), at the end of the version notes and in the chat.
- **His phone is the judge.** The game measures how smoothly it runs there and sends it with his notes. An update that runs worse is mended before anything new.
- **An answer to a question of his is never left between two work steps.** He does not see it there ("Are you ignoring this?", January 1). Answer, and go to the pop-up at once.

## THE KLING RULE (Stephen, December 30). Before EVERY prompt for a cutscene or QTE
"Please write a permanent rule that you always have to check that instructs you on how to correctly prompt for cutscenes and QTEs using Kling 4.5. Make this something you always check before giving me a prompt to pass over every single time."
Read [docs/kling-prompts.md](docs/kling-prompts.md) and his template [docs/kling-template.md](docs/kling-template.md) completely, every time. Then `film_check.py look`, a stranger, `film_check.py pass`. The structure is always the one of his example of December 31 (opening with length and references, concept, character, background and light, camera and animation, beats in seconds, what stays, sound, prohibited). For every character, enemy and item that is seen, its full reference sheet (`art/sheets/<name>.jpg`) goes along, always. Without the stamp a prompt does not go out, not as a file (the lock refuses it) and not pasted into the chat. One prompt at a time, with its pictures and the app settings, the length first.

## Art
Read [the art guide](docs/art-guide.md), the short version at its end before every single picture. One list of rules, not four.

## Before changing anything that exists (Stephen, December 30)
"Let me know what you plan to change before you change it, for the existing art, because I'm largely happy with the game as it stands." Say what and how, show today beside new, wait for his yes. Until then it stays switched off.

## Before an update goes live
Look at pictures from the real browser build, not only at films from the test machine: a drawing step of width zero (`smoothstep(0,0,x)`, an unguarded `fwidth`) is filled here and see-through in the browser. Always write `max(fwidth(x), small)`.

## Colours
Read `docs/color-rules.md`: red is danger, green is safe, blue is your side, gold is reward, purple is special power. The floor only speaks red and green. Red stays until the danger is over.

## Art rule number one (Stephen, December 30): ONE LIVING CARTOON WORLD
Drawn like a cartoon, behaves like it is real. Nothing is laid on top of the picture, everything is in the world. Whatever we add (1) has a real place and depth, is hidden by what stands in front, (2) comes from somewhere and goes somewhere, (3) touches things and they answer to exactly that, (4) shares the light and has a shadow, (5) leaves a mark that fades, (6) is drawn by the same hand: ink outline, flat steps of colour. Test: freeze it in the thickest crowd. If it could be lifted off like a sticker, it is not finished. More in `docs/art-style.md`.

## The core goals (Stephen, December 29). Everything is measured against these
- NOTHING IS STILL. Whatever is on the screen moves, turns, breathes, glints, also when it is gray, locked or waiting.
- EVERYTHING IS 3D or looks it from every side: solid, finished, never flat pieces, never low poly, never pasted on.
- HIGH FIDELITY, HIGH RESOLUTION. Drop dead gorgeous. If it would look poor beside a true AAA game, it is not finished.
- ART: read `docs/art-style.md` and look at `docs/art-style.jpg` BEFORE every picture, effect or animation. It holds the look Stephen approved ("This is the right art style"), the prompts and the steps. Never lose it.
- CARTOON, NEVER REALISM (Stephen, December 30). Cel shaded like the characters: drawn shapes, clean edges, flat layers of colour. High fidelity means better drawing and smoother animation, never the look of a photo or a real film.
- ONE WORLD. Everything shares the same light, throws shadows, stands on the ground, passes in front of and behind other things.
- LIVELY, ENGAGING, ADDICTIVE: an arcade game that makes you want to keep playing, and very polished at the same time.
- NO EFFECT MADE OF CODE LINES OR BOXES. Painted, or animated in the game's drawn style, with light on its surroundings.
- OPTIONS, NOT CONCEPT SHEETS (Stephen, December 30): several finished versions running in the real game, filmed side by side, he picks. Nothing new goes live before he has seen it.
- JUDGED AT FULL PC SIZE, next to the best thing in the game. Nothing is stretched.
Before anything goes in: does it move, is it 3D, is it sharp, does it take light and throw a shadow, is it fun?

## Version notes (Stephen's rule, December 29)
Every update of the live game gets short version notes of everything that changed: at the top of docs/versions.md, and the same list in the chat right after the update.

## Character art and animations (Stephen, December 29)
The art guide comes first. For animation also reread [the method](docs/animation-method.md) and [the prompts](docs/animation-prompts.md) completely, and follow them step by step. The parts about Stephen are his rules. Never use the frames of a clip in the game: every pose is drawn again from the master picture.

## Where she is told to run (Stephen, December 31)
Before any attack is added or changed: read docs/safe-areas.md, give it an entry in FROM (src/attack_cycle.gd), run tests/shelter.gd and tests/haven.gd, and look at a picture of the moment of the blow. She never dodges toward a laser, a sweep, a flame or a charge.

## Did he ask for it?
Before work on anything he can see begins: did Stephen ask for exactly this, or is it only my own finding? My own finding is one line to him first,
never a night of work (January 2: Vega's run was redrawn from faults I had found myself, and he asked "Why are you changing this again I think the one
from today looks pretty good?").
A QUESTION OF HIS IS A QUESTION. Answer it, then ask what he wants. I had turned that one into "Vega is off limits", and he said (2:38 AM):
"I'm not saying Vega is off limits, I was just asking."
What he has really fixed: the way the front row of enemies dies, the furnace roller of the last boss, the QTE.
