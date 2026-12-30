# Bullet Belles

Read [AGENTS.md](AGENTS.md) first. This rule is repeated here so it is never missed.

## Questions

**Questions to Stephen always use the pop-up with ready answers** (AskUserQuestion), one at a time, the recommended answer first, and the picture it is about sent again right before it, never "the one from before". Never put a question in the text of a message, not even at the end. He has had to repeat this many times.

## The queue

Everything Stephen asks for is kept in [the queue](docs/queue.md), so nothing is lost when a conversation is compressed. New requests go to the end. Finish the item in work, then look there for the next one. Only "front of the line" from Stephen jumps ahead. Update the file in the same commit as the work. Codex may read it to plan ahead, and takes only the speed, memory and size work it is given.

## THE HARD RULE FOR ALL ART (Stephen, December 30). Never skipped, enforced by tools/art/guard.py
1. **No approved reference, no art.** "If I ask you to make art and there is no reference image, you should immediately stop and ask me to make a reference image." This holds for every character, object and item, and for every state and side that will be seen (shield on, shield off, from the side, damaged). Stop, ask in the pop-up, make the reference, show it, wait for his yes, save it in `art/checks/passports.json`. From then on it is attached every time that thing appears.
2. **Checked point by point before he sees it.** "always double-check the reference rules before giving me any art to ensure there are absolutely no errors. Weapons should be held naturally. Shields should remain in place. Character elements should not change." A FRESH reviewer, who did not make the picture, answers every point of the passport in writing (`tools/art/check.py brief`), above all WHERE things are fastened and HOW they are held. One fault and it does not go out. Nothing is sent without the stamp (`check.py pass`).
3. My own look never counts as the check. Not at small size, not on a contact sheet.
4. A picture that has a fault is never used as the start of the next one.

## Character art: always start from the sheet

Stephen's rule, December 29, 2026. No exceptions, for stills, video, mockups and UI art.

1. **Attach the sheet to every request** that shows a character: [Vega](art/characters/vega/sheet.jpg), [Nyx](art/characters/nyx/sheet.jpg). An earlier painting is never a substitute, because its mistakes get copied. If you also send a painting for the pose, send the sheet with it.
2. **Paste the character's lock text** from [the locks](art/characters/LOCKS.md) into the prompt.
3. **Weapons are held naturally.** The weapon points where she faces. Facing us, the muzzle comes toward the viewer in perspective. Facing away, it points away. Copy the weapon's design from the sheet, never its angle. Muzzle away from her body and never on the ground. One hand on the grip, one supporting. At rest the stock is down and the muzzle is up. The stock end and muzzle end must be the right way round.
4. **Compare the result with the sheet at full size before anyone sees it**: jacket, top, skirt or shorts, legs, boots, gloves, hair, weapon shape, weapon direction, hands. If anything differs, fix it first.
5. **Run the whole [art check](docs/art-check.md)**, including the second look by a fresh reviewer. Three failed tries: put it on hold and tell Stephen.
6. Stephen approves new character art before it goes in the game.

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
Before EVERY art or animation job reread [the method](docs/animation-method.md) and [the prompts](docs/animation-prompts.md) completely, and follow them step by step. The parts about Stephen are his rules. Never use the frames of a clip in the game: every pose is drawn again from the master picture.
