# The art check

THE HARD RULE is at the top of CLAUDE.md: no approved reference, no art, and nothing goes to Stephen without the stamp.
How: 1. write `art/checks/job.json` (everything in the picture). 2. The guard lets the request through only if all of it has an approved reference. 3. `tools/art/check.py brief <file> <who>` gives the text for a fresh reviewer, save the answer. 4. `check.py pass <file> <answer>` stamps it. 5. Only then can it be sent.
Why (December 30): the shield was forgotten in eight reference pictures and then drawn on the tip of the cannon in five. The guard did not see it, because the requests went through another tool, and the second look had been skipped.

Every picture that shows a character goes through these steps, in this order. No exceptions.

1. **Sheet attached.** Send `art/characters/<name>/sheet.jpg` with the request. `tools/art/guard.py` blocks requests without it.
   **Draw fresh from the sheet.** Never repair an older painting that is off the sheet: on December 29 the one drawn fresh passed at once, and three repairs failed.
2. **Lock text pasted** from [LOCKS.md](../art/characters/LOCKS.md), character and weapon both.
3. **Hands and weapon written out in the prompt**: how many hands show, what each hand holds, which end of the weapon is the muzzle, where the muzzle points, and what the weapon rests on.
4. **Own look, enlarged, beside the sheet**, down the list below.
5. **Second look** by a fresh reviewer who gets only the picture, the sheet and this list, and tries to find a fault.
6. **A fault means a new picture**, or a small recolour. After three failed tries it goes on hold and Stephen hears why.
7. **Stephen approves** before it goes in the game.

## The list

**Body.** Two arms, two hands, two legs, two feet. Five fingers. No limb from nowhere. Joints bend the right way. Weight sits over what carries it.

**Weapon hold.** Would a real person hold it like this?
- One hand closes round the grip, the other supports the body or the carry handle. No hand floats beside it or covers the muzzle.
- In a fight the muzzle points at the enemy, never at herself or the squad.
- **The weapon points where she faces.** Facing us, the muzzle comes toward the viewer in perspective. Facing away, it points away. Copy the weapon's design from the sheet, never its angle.
- At rest the back end is on the ground and the muzzle points up, or it hangs safely at her side. The muzzle never rests on the ground.
- Muzzle and stock are at the right ends, and the pistol grip is underneath.
- It never passes through her body, hair or clothes.

**Weapon shape.** Exactly the one on the sheet: same length against her body, same parts, same lights. Nothing added, nothing missing. One weapon, never two.

**Costume.** Go piece by piece against the sheet: hair, headset, jacket and how sheer it is, top, belt, shorts or skirt, legs, boots, gloves. Compare colours too.

**The set.** Same face, size and proportions as in her other approved pictures.
