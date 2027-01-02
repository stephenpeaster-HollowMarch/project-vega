# The art guide for Bullet Belles

Written December 30, 2026 by the Claude of Stephen's other game, after opening every linked picture, prompt, rule and tool at full size. Save this file as `docs/art-guide.md`. Where it disagrees with `docs/art-check.md`, `docs/animation-prompts.md`, `LOCKS.md` or `CLAUDE.md`, this file wins and the old line is deleted, not kept beside it.

How sure I am is marked everywhere:
- **[SEEN]** I looked at your picture or file and it is there.
- **[TESTED]** I tried it today on your robot. Six pictures, about 40 cents, plus your own 3D model and copies of your tools.
- **[WORKED BEFORE]** it held on our other games.
- **[GUESS]** my judgement, not tested. Treat it as such.

I have never used Kling. My own films were made with another model, as guides for drawings, never as finished films. Everything in section H about Kling is either from a published page or marked as a guess.

---

# A. DIAGNOSIS

## The one sentence
You decide what is true in words, you never build the thing, and then you ask an artist that cannot think in space to work out how it fits together. When it guesses wrong, you write more words.

## What is really wrong, in order of damage

**1. Your approved sheet contains the banned fault. [SEEN]**
Your passport says: "FAULT if the barrel points through the glass at us." Open `p2-shield-quarter.jpg`. The barrel points through the glass at us. The muzzle is behind the glass. The forearm does not run across. The front view of the same sheet shows the opposite: forearm sideways, muzzle free beside the shield. You attached BOTH to prompt A as "the shield of the second and third picture". You did not get a disobedient model. You got one that followed one of your two references. (`evidence/1-the-sheet-contradicts-itself.jpg`)

You noticed seven holes against eight. You did not notice that the arm itself is in two different poses. You found the freckle and missed the broken leg.

I gave that approved view to a fresh reviewer, without a hint. Verdict: **fatal**, "the shield looks free-floating in front of the muzzle". One honest look on the day of approval would have saved everything after it.

**2. That view was made with the same mistake as prompt A. [SEEN, the cause is my conclusion]**
Lay it beside `p1-quarter-left.jpg`. It is the same firing pose of the same arm, with a shield put on top. You never posed the arm for a shield. You added an object to a body that was busy doing something else. Prompt A repeated it, prompt B repeated it, five times in one evening.

**3. You ordered a picture that cannot exist. [TESTED]**
Prompt B asks for his side AND for the shield as a big readable plate in front of him. I bent the arm of your 3D model, bolted the shield to the forearm and looked from the side. **Worn on that forearm, the shield is a thin upright slab, seen from its edge.** Its broad face cannot be seen from there. The model had to choose between "side view", "strapped to the forearm" and "a big shield clearly seen". It gave up the forearm. No wording repairs that prompt. The camera was wrong, not the sentence. (`evidence/2-side-view-words-against-3d.jpg`)

**4. You own the answer and never used it. [SEEN]**
`tools/bridge3d/dreadnought.glb` has a full skeleton with a bone called `LeftForeArm`. Your game already bends that body in `dreadnought.gd`. `LOCKS.md` even claims the sheets "were drawn over his 3D model, so the shape is right from every side". For the shield that is false: the model has no shield. The one part that mattered was the one part nobody built.

**5. Your words describe a different shield than your pictures. [SEEN]**
- "Six sided": it has about twelve corners. It is a tall plate with cut corners, a step on each side and a blunt point.
- "Three glowing white bands meeting at one round white disc": there are FIVE bands and TWO meeting points. You never mention the lower V.
- The gem: "green" in the text, bright green in the three-quarter view, nearly colourless in the front views.
- The front view with the shield has lost the glow of the sword, has scraps of old background round the blade, a rim that changes from cyan to turquoise, and flat blue patches where the glass should be see-through. It was cut out and pasted, not drawn.
- `LOCKS.md`, phase 2, the text your own rule tells you to paste into every prompt, **does not contain the word shield**. Following your rule produces a robot without one.

**6. You fired five edits in under three seconds. [SEEN in the account's log]**
The five shield edits were ordered together. Nobody could have looked at the first before paying for the fifth. One mistake, multiplied by five, by design.

**7. Your film prompts contradict the sheet and themselves. [SEEN]**
- "It never covers his chest." In the approved front it covers the chest.
- In one film he carries it "beside his body", "held out in front of him like a battering ram" and "pulled back at the right edge". Three ways of wearing it, no movement that leads from one to the next.
- "As in @Image1, @Image2 and @Image3": all three showed the fault.
- You burn a white bar with a black number and words into every reference picture, then write "never show the reference pictures, white borders, numbers or text". You put it in and ask the model to take it out. The bar also ruins the shape: 756 by 1442 is not 9:16. Without it your picture was 756 by 1344, which is.

## Your own explanations (section 6), judged

| Yours | Verdict |
|---|---|
| 1. I check for presence, not relation | **Right, but too small.** You also PROMPT for presence. "Strapped to the forearm" names a relation without showing one. |
| 2. I see what I meant to draw | Right. |
| 3. I look too small | True, and **not the cause**. The fault in 3-side is visible at the size of a stamp. Stephen saw it at once, on a phone. You were not blind, you were not asking. |
| 4. My prompt contradicts the sheet | Half. The sheet contradicts ITSELF, and the prompt contradicts itself and physics. |
| 5. I edit a faulty picture, so the fault survives | **Wrong as you wrote it.** Your one good arm (s-start) was made by editing a faulty picture. What failed in A was not "editing". It was the order "keep his pose" when the pose WAS the fault. See D. |
| 6. My sheets are incomplete | Right, and worse: they are wrong in a place you have not noticed until now. |
| 7. I invent sides no reference shows | Right. |
| 8. I skip my rules when I hurry | Right, but a rule that can be skipped is not a system. |
| 9. My guard watched only three tools | True and nearly irrelevant. I ran your NEW guard: it would let all three lost films through again. See J. |
| 10. I lose details in summaries | True for wording. The contradictions sit in the files, not in the summaries. A perfect memory would have remembered them perfectly. |
| 11. When he is angry I speed up | Right. See I. |

## What you do not see at all
1. **You treat approval as proof.** Stephen approves a LOOK, on a phone. He does not certify that five views agree. That is your job BEFORE he sees it. "He approved it" is not an argument for a picture that contradicts itself.
2. **You repair the last mistake.** No shield, so you add shields. Wrong arm, so you describe the arm. Seven holes, so you will now count holes. Each time you ask how to fix the picture, never what produces such pictures.
3. **You give every fault the same weight.** A shield on the gun and seven holes instead of eight both count as "refused". With "in doubt it is a fault", nothing will ever pass, and you will start to wave things through. That is how 61 of 61 happens.
4. **You add rules instead of removing causes.** You have a "hard rule for all art", an "art rule number one", "core goals", a seven step check, a thirteen point method, locks and passports. They already disagree with each other (see J). More rules will not save you. One built object will.
5. **The design hides its own fastening.** No picture shows a strap, a clamp or a bracket. You ask everybody to draw "strapped" and nobody has ever seen the strap.

---

# B. THE SHEET

A sheet has one purpose: **nobody who uses it ever has to imagine anything.** Test every sheet with that sentence.

## Characters
**Views, all at one height on one floor line:** front, back, left side, right side, three-quarter from the left, three-quarter from the right. A character who is not the same on both sides (yours is not) needs BOTH sides. Your phase 2 sheet has no view at all from the cannon side. [SEEN]

**One set per state.** Shield on, shield off, broken. A state that will be seen from a side needs a picture of that state from that side. "Front and quarter exist" does not cover "side".

**Say the camera in the label, not a nickname.** On your sheet "SWORD SIDE" and "SHIELD SIDE" are three-quarter views and "SIDE" is the sword side. You then asked for a "side view" and picked the wrong one. Labels: `FRONT`, `BACK`, `LEFT SIDE 90 (cannon arm nearest)`, `RIGHT SIDE 90 (sword arm nearest)`, `THREE-QUARTER 45, cannon arm nearest`.

**Close-ups, each large enough to fill a quarter of the sheet:** head, each arm from shoulder to end, each hand on its weapon, feet, and **every place where two things join**.

**Scale:** a height line at the side, and one line-up picture of everybody who appears together.

**Labels are for you and Stephen.** Never send the assembled sheet to an image or film model. Send the single clean views, without text. Text in a reference comes back as text, and on a sheet with six figures the model picks one for you.

## Weapons and shields: a sheet of their own
You have none for the shield, and this is where it began.
1. **Alone, straight from the front**, flat like a door, on a plain colour.
2. Straight from the side and from the back, **with the fastening visible**.
3. Alone, at 45 degrees.
4. **Held or worn**, close-up, from two cameras.
5. Its size against its owner.

I made number 1 from your approved front today. **It shows that the shield is symmetrical.** Your front view has always shown it slightly tilted, and every description and every edit since has been built on the tilted one. [TESTED]

## Objects and places
Front, side, three-quarter, one picture beside a character for the size, and one line that says what it stands on or hangs from.

## Showing how something is fastened, so that it cannot be misread
**Give the relation a part of its own.** This is the most useful line in this guide.

"The shield is strapped to the forearm" is an idea. "A dark steel clamp round the forearm, with a round plate, and the disc of the shield sits on that plate" is an OBJECT. A model can draw an object, a reviewer can look for it, and Stephen can see it. When I gave the dummy a clamp and named it, the model drew a steel clamp between arm and shield in both side views. [TESTED]

So:
1. **Design the joint.** Two materials that touch, with a visible part between them.
2. **Show it once without the thing**, so the empty clamp is seen, **and once with it.**
3. **Show it from two cameras.** One camera cannot tell "on the arm" from "in front of the arm".
4. **Name the chain** from the body outward: shoulder plate, upper arm, elbow disc, forearm with clamp, collar, cannon. The shield hangs on link four.
5. **Give the angle between the two:** "glass and forearm lie parallel, like a book on a table". Without this sentence you get a shield on the END of the arm, which looks right and is wrong. It happened to me today. (`evidence/3-what-went-wrong-in-my-tests.jpg`, middle)

A clamp is a small change to an approved design. **Ask Stephen first.** It also solves your WIN film: when the glass breaks, the empty, sparking clamp stays on the arm and tells the story.

---

# C. AGREEMENT

**Views agree because they come from one thing, not because you compared them well.** Comparing is only the test.

1. **Build it once.** In 3D for shape, pose and place. One painted master for each hard object. One painted close-up for each difficult part.
2. **Photograph that one thing from every camera.** `tools/pose_dreadnought.py` does it: I bent the arm, bolted the shield on and photographed him from six sides, and the relation is right in all six because it cannot be otherwise. The pictures are in `guides/`. [TESTED]
3. **Lay hard objects on in code.** The shield is a flat plate. A flat plate seen from anywhere is an exact perspective warp of ONE painting. `tools/lay_shield.py` does it: same shield, same bands, same rim in the front view and both three-quarter views. (`evidence/4-one-shield-painting-laid-on-three-views.jpg`) [TESTED on the grey model, not yet on a finished painting. The edge of the glass still needs tuning.] We lay every weapon on in code in our other game, and since then no weapon has changed its length or shape. [WORKED BEFORE]
4. **Copy small parts, do not redraw them.** Muzzle, gem, chevrons: cut from the master, warp, place.

## Counting parts
Do not trust a number in a prompt. Today I asked for "a circle of eight dark holes" and got **six**. In the front view I got **seven**, because the reference has seven. **The picture beats the word, every time.** [TESTED] So correct the reference once, by laying one good muzzle on it in code, and after that everybody copies the right one.

## The test before Stephen approves
Make one table: **parts down the side, views across.** For every cell write what you SEE: a number, a colour, a direction. Then read each ROW. A row with two different answers is a contradiction. Yours would have looked like this, and it takes ten minutes:

| Part | front, off | front, on | three-quarter, on | side | back |
|---|---|---|---|---|---|
| holes in the muzzle | 8 | **7** | 3 seen, rest covered | 6 seen | not seen |
| cannon points | at us, down | **sideways** | **at us, through the glass** | forward | down |
| what is behind the disc | no shield | **forearm** | **pod and elbow** | no shield | no shield |
| gem | **pale** | **pale** | bright green | not seen | not seen |
| glow of the sword | yes | **none** | yes | yes | yes |

Then three more tests:
- **The overlay.** Lay each painting half see-through over its 3D photograph. Elbow, wrist, muzzle, disc and feet must fall on each other.
- **The stranger.** A fresh reviewer gets two views and one question: "Are these two photographs of the same object in the same moment? Name every difference."
- **The robot builder.** Ask: "Could somebody build this from these pictures without asking me anything?"

Only then Stephen. And tell him what he is approving: "This one shows how he wears it. From now on every picture copies this arm."

---

# D. METHOD

## Which method when

| The situation | Do this |
|---|---|
| The pose is right, one part is wrong | **Edit.** "Redraw exactly the FIRST picture. Change ONE thing." |
| The pose itself is the fault | **Never edit with "keep his pose".** New guide, new picture. |
| A thing must be ADDED that changes how a limb is held | New guide. Adding to a busy limb is what failed in A and B. |
| The side has never been drawn | 3D photograph first. Never from words. |
| A hard object with a fixed shape (shield, gun, sword) | Draw it once, lay it on in code. |
| The style or the character is off in many places | Fresh from the sheet. |
| No 3D model exists | A flat dummy: one plain colour for each part. |

Your rule 4, "a picture that has a fault is never the start of the next one", is wrong, and your own best picture breaks it. Replace it with: **"A picture whose POSE or HOLD is wrong is never the start of the next one. A picture with one wrong PART may be edited, one part at a time."**

One change means ONE. Today I wrote "the fist is GONE and the small cannon is GONE". The fist went, the small cannon stayed. A second edit with only that in it worked at once. [TESTED]

## Dummy or 3D photograph
- **The flat dummy** (grey body, red forearm, black cannon, cyan shield, as the FIRST picture, with a sentence for each colour) put the shield in the right place on the first try, in a view that had never existed. [TESTED]
- **Its weakness:** blobs. Where my dummy had an unclear patch, the model invented a fist. Where the arm pointed away from the camera, the flat colour could not show it, and the model stretched the arm toward the shield. [TESTED]
- **So:** the dummy for simple silhouettes. The shaded 3D photograph where a limb comes toward you or goes away from you. [GUESS that it is better there. I could only send small pictures today. Your own sheets were drawn over 3D photographs and their bodies are right, which speaks for it.]
- **If the guide and a painted reference show the same view, the painted one wins.** My front came back with the body of your painting, not of my dummy. Useful when the painting is right, deadly when it is wrong. [TESTED]

## Your 3D model, here, now
1. Bend the arm: upper arm down, elbow bent, forearm across the belly.
2. Make the shield a real object and hang it on the bone `LeftForeArm`. In Godot that is a `BoneAttachment3D`. Then it follows every pose for the rest of the project.
3. Hide the right cannon, put a stump and a plain blade there.
4. Photograph: the six sheet views, **and the exact camera of every film shot**.
5. Show Stephen the grey turnaround BEFORE any painting. Correcting an elbow costs nothing there.
6. Put the same shield on him in the GAME. Then sheet, film and game agree because they are the same object.

`pose_dreadnought.py` does 1 to 4 today with nothing but numpy and Pillow. One warning: I traced the shield's outline from your tilted front view. When the flat shield is approved, trace that one and replace the list `OUT`.

---

# E. REFERENCES

**Fewer, cleaner, each with one job.** Three is the normal number.

1. **FIRST: where everything is.** The 3D photograph, the dummy, or the picture being edited.
2. **SECOND: how it looks.** The clean single view closest to this camera. One, not two.
3. **THIRD: the difficult part**, as a close-up.
4. A fourth only for style or place.

**The FIRST picture has the most power.** The model tends to copy the pose of whatever you put there. When we put a finished sheet first and asked for a different step in words, we got the same step back, three times. With plain coloured dummies first and the finished sheet second, it worked. [WORKED BEFORE]

**For each picture write two things: what to take, and what to ignore.** "In the SECOND picture the far arm is stretched forward: ignore that arm completely."

**When more makes it worse:** as soon as two references answer the same question differently. That, not the number, is the limit. The model takes up to 14 pictures. That is a capacity, not advice.

**A reference that is right in one place and wrong in another**
1. **Crop** to the right part. Best.
2. **Paint the wrong part over in flat grey.** What is not there cannot be copied.
3. Repair it once, have it checked, and use only the repaired one from then on.
4. Never attach it whole and hope the words win. Never remove it silently either. You threw out the one view with the correct arm because of a flaw in the GLASS. You should have cropped the arm out of it.

Before you drop or replace any approved picture, write one line: "What does ONLY this picture show?" If the answer is not "nothing", it stays, cropped.

---

# F. PROMPTS

## How to write a hold
Five parts, always in this order:

1. **The chain.** The limb from the shoulder outward, every part named.
2. **The direction of each long part, in the picture:** "elbow at the RIGHT, cannon mouth at the LEFT". Directions in the picture, never "his left" alone.
3. **The contact.** Which part touches which, and the part between them.
4. **The angle between the two.** Parallel, at a right angle, on top.
5. **The layers.** What is in front, what is directly behind the middle, what sticks out and where.

Then the picture's facts as numbers: one robot, two arms, one cannon, one shield, no hand.

## Words that cause trouble

| Word | Why | Say instead |
|---|---|---|
| "keep his pose" together with a new held thing | the two fight | "Everything stays, EXCEPT the left arm, which is drawn new" |
| strapped to, worn, attached | names no place, no side, no angle | clamp, place, parallel |
| in front of | in front of him? nearer to us? | "nearer to us than", "to the right of" |
| behind it, right behind | same | "seen through the glass", "hidden by" |
| "add only one thing" | a held thing is never one thing, it changes the arm | "draw the left arm new, with" |
| like a knight's shield | every knight in the training pictures holds it differently | the five parts above |
| his left, his right | gets mirrored | "at the right of the picture", once with "his left arm" beside it |
| smaller, bigger | changes the SHAPE too. "The shield is smaller" cost me its whole lower half. [TESTED] | give the size in the FIRST picture, say nothing |
| eight holes | counts are not followed | a correct reference |
| never X, no X | naming a thing can bring it in | say what IS there. But for hands and extra limbs write the "no" as well: I left it out and got a fist. [TESTED] |
| six sided | made him look for a hexagon | describe the outline once round, corner by corner |

## Finding contradictions before you pay
Do this on the ticket, before every request:
1. **Draw it.** Stick figure or 3D. If you cannot draw it in thirty seconds, the model cannot either.
2. **The three-way test.** For every sentence ask: do ALL references agree with it? Do all other sentences? Can a real camera stand there and see it?
3. **Hunt "keep".** List everything the prompt keeps. Is the thing you want changed among them, or attached to one of them?
4. **The stranger draws.** Give a fresh helper ONLY the prompt, no pictures, and ask: "Describe where shield, forearm and gun are. List everything that cannot be true at the same time." Cheap, and it would have caught both A and B.

**Your prompt A, tested:** kept: "his pose". Wanted: a forearm that carries a shield. The pose has a forearm pointing at the camera. Contradiction in the first line. **Your prompt B:** "The barrel of the cannon ends right behind it." You ordered the fault, word for word.

## Prompt A, rewritten (start picture, from the front)
Attach: 1 the 3D photograph of this pose from the camera of this shot. 2 the finished start picture without a shield, its left arm painted over in flat grey. 3 the approved arm close-up with the clamp. Then lay the shield on in code.

> Repaint the FIRST picture. The FIRST picture is a photograph of a rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Do not copy its rough facets or its flat colours.
>
> His left arm, at the right of the picture, named from the shoulder outward: red shoulder plate, upper arm hanging down, grey round elbow disc, red forearm with its red pod, round red collar, grey rusty gatling cannon. Forearm and cannon make one straight horizontal bar in front of his left hip: elbow at the right, cannon mouth at the left, pointing to the left side of the picture, not at us. Round the middle of the forearm sits a dark steel clamp with one round flat plate facing us. He has no hand, no fist and no fingers. Take this arm from the THIRD picture.
>
> Everything else comes from the SECOND picture: the robot, his face, both golden horns, the sword, the bridge, the sea, the mountains, the light and the drawing style. The grey patch in the SECOND picture means nothing.
>
> One robot, two arms, two legs, one cannon, one sword. No text.

If you must do it without code, add after the clamp: "The energy shield of the FOURTH picture lies flat on this plate, glass and forearm parallel. Its white disc sits exactly on the plate. The red forearm is seen through the glass behind the disc. The cannon mouth sticks out free past the left rim of the shield."

## Prompt B, rewritten (side)
First the decision: from the side the shield is a slab seen from its edge. **If the shield has to be READ in this shot, do not film from the side. Go to the three-quarter view from the sword side** (`guides/guide-quarter-sword.png`): there sword, cannon, forearm and the broad face of the shield are all seen at once.

For the sheet you need the true side as well. This is the prompt that worked today, with what I learned built in: `prompts/6-side-sword.txt`, printed in full in K.

---

# G. CHECKING

## Three grades, not one
- **FATAL:** wrong thing, wrong limb, wrong count of limbs or weapons, wrong hold, wrong state, two pictures of a set that contradict each other. Never goes out.
- **VISIBLE:** seen at the size Stephen looks at it. Repaired, or made again.
- **SMALL:** only seen enlarged. In a film picture it may go out, and you TELL him in one line. On a SHEET it is repaired, because everything will copy it.

Seven holes in a film picture is small. On the sheet it is visible. That one distinction ends most of your endless loops.

## The checklist, in this order
**First, without the passport, from the picture alone:**
1. COUNT heads, arms, legs, hands, horns, weapons, shields. Write numbers.
2. CARRY: which limb carries each thing? Follow it with your finger from the shoulder and name each part you cross.
3. TOUCH: what touches it, and where?
4. ANGLE: do limb and thing lie parallel, or does one run INTO the other?
5. POINT: where does each weapon point, in the picture?
6. LAYERS: what is directly in front of it, and directly behind its middle?
7. STRANGE: name the three strangest things. There are always three.

**Then against the ticket and the passport:**
8. Is this the right state for this moment of the story?
9. Every point of the passport, with its grade.
10. Every other picture of the same set, one by one.

## How large
- **Whole picture first**, as large as a phone shows it. Would a stranger understand the hold in one second?
- **Then every joint and every held thing cropped and enlarged** until the crop is about 900 pixels wide, **beside the same part of the approved view**. `check.py crops` makes that one picture.
- Contact sheets only for "do they belong together", never for "is it right".
- For films: one picture for every half second, and every picture round each cut.

## Making the reviewer hunt
1. **He describes before he learns what it should be.** Once he has read "shield on forearm" he will see it there.
2. **He is told to assume a fault** and what each mistake costs: a wrong yes is a film, a wrong no is seven cents.
3. **He is asked "what do you see", never "is it right".** Yes and no are not answers.
4. **He never hears who made it, how many tries it took or that Stephen is waiting.**
5. **Test the reviewer.** Once a week, and after every change to his instructions, give him three pictures you KNOW are wrong. Take `3-side.jpg`, `p2-shield-quarter.jpg` and my shield side test. If he passes one, repair the instructions before anything else.

I tested these instructions today, on the cheaper model, with the two trickiest pictures: your approved three-quarter view and my own shield side, which looks fine at first glance. **Both came back fatal, with the right reason.** It also raised false alarms, such as horns and shoulder spikes that are simply hidden from that side. That is the right way round. Read them, do not obey them blindly.

## Keeping it affordable
- He opens **two** pictures: the new one and the crop sheet. Not the assembled sheet of 2360 by 2198 pixels.
- Use the cheaper model. He looks, he does not design. My two reviews took about 65,000 fresh tokens each, most of it the project's own rules being loaded, not the looking. Yours took 139,000. A helper that does not load the project's rules is cheaper still. [GUESS how much]
- Review **the first** picture of a set before the second one is ordered. One review saves four pictures.
- No review for things that cannot contain a character: a plain effect, a colour change made in code.

## How many tries
**Three with one method. Then the METHOD changes, not the wording.** The ladder:
1. a prompt with references
2. the same with a dummy or 3D photograph first
3. the difficult part drawn alone and laid on in code
4. another camera, so that the difficult thing is not needed
5. change the design, with Stephen's yes

Say which step you are on. If you have written "more exact description" twice in a row, you are on step 1 and it is over.

---

# H. FILMS

## What is known
A published page for Kling 4.5's reference mode (fal.ai, "Kling 4.5 Preview Reference to Video", read today) says: up to nine pictures, shape between 2:5 and 5:2, 3 to 45 seconds, and that it "**combines up to nine reference images into a composite first frame**". There a 480p draft costs 6.6 cents a second and 1080p 24.6 cents. **Stephen's app may differ in price and behaviour. I have not used it.**

If that sentence holds for his app, it explains a lot, and this is my reading of it [GUESS]:
- The references shape the BEGINNING. They are not looked up again for every shot.
- After a hard cut the model works from memory. **Every cut is a chance to lose the shield.**
- "The last frame is exactly @Image5" is a wish, not a setting. If his app offers a first and last picture, use that for such a shot.
- Nine pictures are nine things mixed into one first picture. Contradictions go straight in.

## How Kling 4.5 wants its prompt (researched December 30, after Stephen: "Your prompts are not detailed enough")
Sources: Kling's own anime page, Pika Academy, Higgsfield, Pixo, Aumentados, CloudsPress (December 2026).
- BLOCKS, always in this order: REFERENCES (every picture gets a job, and what NOT to take from it), FORMAT, LOOK, THE CHARACTER, THE PLACE, CAMERA, TIMELINE, SOUND, RULES, AVOID. The tool tools/art/duel/prompts.py writes them all from the same blocks.
- TIMELINE in seconds, one main action per beat, each beat says how it ends, the last one says the closing picture. The beats add up to the length.
- IT MAKES SOUND BY ITSELF. Say it every time: sound effects yes and which one at which second, music none, voices none.
- Length, shape and sharpness come from the SETTINGS of the app, the text alone does nothing. Give Stephen the settings with every film.
- "One continuous shot, no cuts" when it is meant. Slow motion with its seconds.
- ACTION NEEDS A PACE BLOCK: "high-speed anime battle, not a slow walk", strides per second, a camera that races with him, no preparation longer than half a second. "Heavy steps" gives a slow walk. A length of 30 s in the app stretches 5 s of action to 30.
- AVOID: one short list at the very end, always with subtitles, text, logos, watermarks. Never anything that the timeline asks for.
- Draft in 480p, then render THAT draft in 1080p (possible for 14 days), not a new one.
- An exact opening or closing picture is strongest with First frame / Last frame. That needs pictures WITHOUT a label. Multi-Ref only uses them as a guide.
- A stranger reads the prompt beside the pictures before it goes out. On December 30 he found: "camera low" for a picture from high above, a sword that no picture showed, soldiers "firing" without a visible gun.

## The rules
1. **One shot, one film.** Join them afterwards. Then a failure costs one shot, not three, and every shot starts from a checked picture.
2. **The first picture already shows the hold, right, large and uncropped.** A film never repairs its first picture.
3. **Three or four references:** start picture, arm close-up with the clamp, one clean view of him from this camera, and the place or the end picture if needed.
4. **Clean pictures.** No white bar, no number, exactly 9:16. The number goes into the FILE NAME, and Stephen gets a separate small overview picture with the numbers that is not for uploading.
5. **One way of wearing it per film.** He turns his BODY to move the shield, never the arm alone: "arm, cannon and shield move together as one solid piece".
6. **Say the hold in the same words in every film**, one paragraph, copied, never retyped.
7. **A change of state happens at a cut.** The shield breaks at the end of one film. The next one starts from a picture with a bare arm, and the word shield is not in its prompt.
8. **Few people.** "Twelve identical soldiers" is asking them to jump. Four or five, each with a place: "two at the left, two at the right".
9. **No numbers that contradict the camera.** "A third of his height" is false for a soldier who stands beside the camera.

## Testing before Stephen pays
1. **The strip.** Start picture, a middle picture and the end picture side by side. Does a body get from one to the next without the shield changing its place? If you cannot see it, the film will not invent it.
2. **The 3D version.** Animate your model roughly through the shot with the camera of the shot. Free. It shows at once when the shield hides him or leaves the picture.
3. **A cheap clip from the same start picture** with the video model you already use for your effects (about 20 cents for 4 seconds in your notes). Look only at one thing: does the shield stay on the arm? A bad result means the start picture is hard to read. A good one proves nothing about Kling. [GUESS that it carries over]
4. **Then ONE draft of ONE shot by Stephen**, the hardest. Check it every half second. Only then the prompts for the others.

**Check a film for:** the shield in every half second (which part carries it, what is behind the disc), the first picture after every cut, the size of the shield against his head, the number of horns, arms, cannons, the sword arm not swapped, people who appear, vanish or jump, and the last second separately.

## Your films, rewritten
**Before anything else, Stephen's decision:** the player taps targets on his body during the CHARGE. In the approved front the shield covers the chest. In s-start it stands beside him and the chest is free. You need the second. It must be decided once, on the sheet.

**The hold paragraph. Identical in every film where the shield is whole:**
> His left arm, at the right of the picture, is bent. The red forearm lies sideways in front of his left hip, and the grey cannon at its end points to the left side of the picture. His tall see-through blue energy shield lies flat on the outside of this forearm, held by a dark steel clamp behind its white disc. His chest and his face are free. Arm, cannon and shield always move together as one solid piece.

**The style line. Identical in every film:**
> Vertical 9:16 hand drawn 2D anime action film, cel shaded, bold dark ink outlines, flat steps of colour, bright daylight. The giant red war robot of @Image1, exactly this design in every frame. His right arm, at the left of the picture, ends in a torn metal stump, and one broad straight plasma sword grows out of it.

### CHARGE, three films
**Charge 1, 4 seconds.** @Image1 start picture, front. @Image2 arm close-up with shield. @Image3 front view.
> [style line] [hold paragraph, "as in @Image2"]
> The place is the concrete bridge of @Image1. One continuous shot, the camera stands low above the road and does not move. He lowers his horns like a bull. One foot scrapes the road and throws dust. The tip of his sword drags sparks along the concrete. Then he pushes off and comes two heavy steps toward the camera. The shield stays at his side the whole time. No people, no gunfire, no text, no music, no speech.

**Charge 2, 5 seconds.** @Image1 a picture of the long stride from the THREE-QUARTER camera on his sword side. @Image2 arm close-up. @Image3 three-quarter view.
> [style line] [hold paragraph, but: "the cannon at its end points toward the lower left, in front of his belly"]
> One continuous shot in extreme slow motion. The camera glides backward in front of him, a little to his sword side, so that sword and shield are both seen the whole time. He is in one long floating stride, both feet off the ground, stones and dust hang in the air. His body is sharp and clear. The sword leaves a thin glowing cut in the road. No people, no text, no music, no speech.

This replaces your side shot. From the side the shield is a line.

**Charge 3, 5 seconds.** @Image1 him close, sword drawn back. @Image2 the last moment. @Image3 arm close-up. If his app offers a first and last picture, use 1 and 2 there instead.
> [style line] [hold paragraph]
> One continuous shot in extreme slow motion, camera at the height of his chest, it does not move. He thrusts the sword slowly toward the lens. The blade comes closer and grows, its light spreads over his chest. Thin lightning crawls round the stump. His eyes flare. The shield stays at the right edge of the picture, on his bent arm. It ends as in @Image2, the blade fills the lower half. The blow does not land. No people, no text, no music, no speech.

### WIN, two films. The change of state is the cut
**Win 1, 3 to 4 seconds.** @Image1 him close, front, shield whole. @Image2 the burst: **remade**, splinters flying away from the FOREARM, not from the cannon as in your present picture 6. @Image3 arm close-up.
> [style line] [hold paragraph]
> One continuous shot, the camera does not move. He turns his left shoulder forward, so that arm, cannon and shield swing together in front of him. Bright golden bullets from below hit the glass one after another. Each leaves a white star, cracks run from star to star. Then, in slow motion, the glass bursts as in @Image2: a white flash at the disc, big blue splinters spin away from the forearm toward the camera. The arm behind it is whole. No people, no text, no music, no speech.

**Win 2, 6 seconds.** @Image1 a picture directly after: bare left arm, empty sparking clamp, splinters in the air. @Image2 him down on one knee, bare arm. @Image3 the front view WITHOUT shield. The word "shield" does not appear.
> [style line] His left arm carries only the burnt out grey cannon and an empty dark clamp that gives off small sparks.
> One continuous shot, the camera low above the road, slowly moving back. Splinters of blue glass fall round him and go out on the concrete. He staggers back two heavy steps. Drawn yellow orange explosions burst on his shoulder and on his knee. He crashes down on one knee and rams the sword into the road, as in @Image2. He stays there. Smoke rises. His eyes flicker, go dark and slowly light up again. The camera stands still. He keeps both horns, both arms and the sword. No people, no text, no music, no speech.

### LOSE, three films
**The blue soldier has no approval in your passports. That comes first.** Your present picture 6 for LOSE also shows the old wrong arm. It must be remade.

**Lose 1, 5 seconds.** @Image1 start: him charging, two soldiers left and two right, seen from behind, on their feet. @Image2 the ram, remade. @Image3 arm close-up. @Image4 the soldier.
> [style line] [hold paragraph]
> Four blue robot soldiers of @Image4 stand with their backs to us, two at the left, two at the right, and fire at him. We stand between them. One continuous shot, the camera does not move. He charges straight at us with heavy steps and turns his left shoulder forward, so that the shield leads. He rams the soldiers. Extreme slow motion, as in @Image2: the two at the left fly up to the left, the two at the right fly up to the right, turning over, their rifles spin away. Stones and cyan sparks hang in the air. The soldiers stay whole. There is nobody else: no woman, no human, no hands and no weapon in front of the camera. No text, no music, no speech.

**Lose 2, 3 seconds, cut down to the best second and a half.** @Image1 him directly in front of us, sword raised at the left. @Image2 sword close-up.
> [style line] He is so close that only his chest, his head and his sword arm are seen.
> One continuous shot at full speed. He swings the sword from the left side of the picture to the right, straight through the camera. The white hot blade sweeps across the whole picture and everything becomes white and orange. No people, no text, no music, no speech.

Leave the shield out of this one: crop the start picture so that the left arm is not in it. What is not seen cannot be wrong.

**Lose 3, 4 seconds.** @Image1 a start picture from the ground: he towers over us against the sky, made from a 3D photograph with exactly this camera. @Image2 arm close-up.
> [style line] [hold paragraph]
> One continuous shot. The camera lies tilted on the road and looks up at him. His foot comes down beside the camera and cracks the concrete, dust and sparks fall. He leans down over us, his eyes flare up. He stays there and looks into the camera until the end. No people, no text, no music, no speech.

---

# I. DISCIPLINE

## Surviving a summary
1. **A rule that lives in your memory is lost. A rule that lives in a tool is not.** The ticket makes you write the hold down before you can pay. That is worth more than any reminder.
2. **State in files, not in the conversation:** `story.json` (who wears what in which scene), `passports.json`, and the ticket with its tries. After a summary you read the open ticket and know where you are.
3. **One page that is printed at every start: the short version below.** Not five documents. Your session hook prints the queue, the art check and three lock files. Nobody reads that, and neither do you.
4. **Never write a fact about a picture from memory.** Open the picture. A summary that says "sheet approved" does not know that the sheet is wrong.
5. **His words go into the file the same minute**, with the date. Before starting any art job, read his newest notes in the game. The note "He should always keep the shield on his body" was there. You had not read it.

## Not skipping in a hurry
- **One at a time.** One picture, one look, then the next. The five edits at once saved about two minutes and cost an evening.
- **No ticket, no picture. No stamp, no sending.** In code, and closed when the code breaks.
- **Never say "all" and never say "right" without evidence.** Forbidden: "The shield came out right in all five pictures." Allowed: "In picture 3 the clamp sits on the forearm, the muzzle is free. I am unsure about the rim."
- **A check that prints a number must fail loudly.** 61 of 61 with a failure in the log means that something counts lines, not results. Let the check stop at the first failure and show it.
- **Never ask him about something he may not have received.** Make sure it arrived first, then ask.

## When Stephen is angry
He is not asking for speed. He is telling you that he no longer trusts what you say. Speed proves him right.
1. **Stop everything that is running.** Order nothing.
2. **Open the picture he means**, at full size, before you answer.
3. **Say what is wrong, in one sentence, concretely.** "The shield hangs on the muzzle. You said forearm, and twice." No excuse, no list of measures, no long apology.
4. **Find the cause, not the picture.** Where else is the same fault? Say so before he finds it.
5. **Tell him what happens next, what it costs and when he sees something.** One line.
6. **Send ONE thing that is right**, not nine that are new.
7. If he says the same thing twice, it is not a correction any more. It is a missing rule or a wrong reference. Repair that first.

He takes honest weak points well. He does not take "it is right" from somebody who did not look.

---

# J. YOUR NEW SYSTEM

**Keep:** the idea of the passport, the fresh reviewer, the stamp on the file itself, "no approved reference, no art".

## I attacked your guard. Seven tries, seven times through [TESTED on a copy]

| What I tried | Your guard | Why |
|---|---|---|
| A SIDE view with the shield, which does not exist | let through | `approved` holds the sentence "front and quarter view only; side and back are missing". Any text counts as yes. |
| **The first lost set: declared `dreadnought-bare`, "No shield"** | **let through** | Nobody asks which state belongs to this moment. **Your three lost films would be lost again.** |
| Shield and sword in the prompt, only a phase 1 picture attached | let through | Any link with `dreadnought/` in it is good enough. |
| Twelve soldiers, the job names only Vega | let through | The job is never compared with the prompt. |
| The same request with its body sent as text | let through | The guard gives up silently. |
| A damaged passports file | let through | The guard crashes, and a crash is not a no. |
| A review with the WRONG state and one sentence for every point | **stamped** | The reviewer chooses the passport himself, and eight letters are an answer. |

Two more holes, from reading: a job file stays valid for 15 minutes, for any other picture. And `check.py free` lets you stamp anything yourself.

Your brief also asks the reviewer "is this how he looks in THIS part of the fight?" without telling him which part it is, and "does it agree with the other pictures of the set?" without naming one. He can only guess.

## The exact changes

**1. Replace the two tools.** `tools/guard.py` and `tools/check.py` in this package go to `tools/art/`, `story.json` and `words.json` to `art/checks/`. Keep your own `session` and `remind`. The same attacks are refused now, a proper request goes through. [TESTED on a copy, not in your project: run your own test after putting them in.] What is new:
- **One ticket per picture** instead of one job file for everything. The prompt starts with its name in brackets and must be the prompt on the ticket, word for word.
- **`story.json`:** who is in which state in which scene. The ticket names the scene, the guard knows the state. This is the lock that was missing on the first evening.
- **`words.json`:** the words that give a character away. If the prompt speaks of blue soldiers and the ticket does not list them, the answer is no.
- **`views` in every passport:** one file for each side. No file, no picture. `approved` must be exactly `true`.
- **Every reference says what to take and what to ignore. Every held thing has its five answers:** carried by, touches, points, in front, behind.
- **Three tries for one method**, counted by the guard.
- **If anything breaks, the answer is no.**
- **The review** must be about the state on the ticket, has a part without the passport first, knows the moment and the set, uses grades, and refuses the same sentence twice.
- `free` is gone. `game` is only for pictures taken from the running game.

**2. In `.claude/settings.json`** change the first matcher under `PreToolUse` to:
```
mcp__.*__(edit_image|generate_image|generate_video|api_request|upscale_image|character_lab_create|character_lab_run|cutelab_.*)|Bash
```
Without `Bash` a request through the shell goes past everything.

**3. In `art/checks/passports.json`** replace the three Dreadnought entries with `tools/passports-dreadnought.json`. Take the three-quarter view with the shield out of the approved ones, and tell Stephen why, with `evidence/1`. For all others: put `approved` to `true` or `false` and fill in `views`. **Eleven of your sixteen passports have no approval at all**, the blue soldier among them, and he is in a film.

**4. Split the points.** "Exactly this design: ..." with ten facts in it is one tick for ten questions. One fact, one point. "Weapon design exactly as on the sheet" is not a point either, it is a wish.

**5. Delete what contradicts.** These lines fight each other today:

| File | Line | Change |
|---|---|---|
| `CLAUDE.md`, hard rule 4 | a faulty picture is never the start | wrong pose or hold: never. One wrong part: yes, one change at a time |
| `docs/art-check.md`, step 1 and 6 | "Never repair", "a new picture" | the same sentence as above |
| `docs/animation-prompts.md`, 7 | "Repairing instead of starting again" | keep it, with "only when pose and hold are right" |
| `art/bosses/LOCKS.md`, phase 2 | the pasted text has no shield; the older sheets `phase1.jpg` and `phase2.jpg` are still listed as "Sheets" | one text for each STATE, and only the current sheets |
| `art/bosses/LOCKS.md` | "drawn over his 3D model, so the shape is right from every side" | delete, until the shield is on the model |
| all | "six sides, three white bands" | the outline and the five bands from the new passport |
| `CLAUDE.md` and `AGENTS.md` | the same art rules twice, in two wordings | one line in both: "Art: read docs/art-guide.md, short version" |

**6. One list of rules, not four.** The short version at the end is what the session start prints. All else is looked up.

## What a lock can never do
It checks that you filled in the form. **It cannot see that your approved picture is wrong.** That is what the table in C and the weekly test of the reviewer are for. And it still believes your `story.json`. Let Stephen confirm that list once, in plain words: "In the second half he always wears the shield until it breaks. Right?"

---

# K. THE NEXT STEP

**No picture is ordered before step 3.** Cost: at most 8 pictures times 3 tries, 80,640 tokens, about $1.60.

**1. Two questions for Stephen,** one at a time, as the pop-up, each with a picture directly before it.
- With `evidence/1` and `guides/guide-front.png`: *"One of the two approved shield pictures shows the gun pointing through the glass. That is why it kept coming back. How should he wear it in the fight?"* **On the forearm, held to the side, chest free (Recommended)** / On the forearm, covering the chest / Something is off
- With `guides/guide-shield-side.png`: *"May I add a small dark steel clamp that holds the shield on the arm? Then everybody can see how it is fastened, and it stays behind when the glass breaks."* **Yes, add it (Recommended)** / No, keep it hidden / Something is off

Also tell him: as painted, the tip of the shield reaches below his feet. He could not take a step with it. The guides use 86 percent of the painted size.

**2. The model.** Shield and clamp onto the bone `LeftForeArm`. Set the pose he chose: with "chest free" move the shield a little further toward the elbow. Photograph six views and one close-up of the arm. **Show him the grey turnaround.** That is the cheapest yes in the whole project.

**3. The shield alone.** Prompt 1. Fresh reviewer. Stephen's yes. Trace its outline into the model and photograph again.

**4. The arm close-up with the empty clamp.** Prompt 2. Repair the muzzle once in code, so that it has its eight holes. Reviewer, Stephen's yes. From now on this picture is attached to everything.

**5. The views, one after the other, in this order:** front, three-quarter sword side, three-quarter shield side, side sword, side shield, back. Each one reviewed before the next is ordered. Lay the shield on in code for the first three. In the two side views and the back it is only an edge, so it is drawn with the rest.

**6. The agreement table** from C, the overlay, the stranger.

**7. Put the sheet together:** six views on one floor line, below them the shield alone, the arm with the empty clamp, the arm with the shield, the muzzle, the gem, the sword at the stump, the colours. Labels with the camera. Show it to Stephen beside the old one, with one sentence about what changed. After his yes: every single view into `views` in the passport.

**8. Then the same photographs for the film cameras,** then the start pictures, then ONE draft: Charge 1.

## The eight prompts
They are also in `prompts/`, one file each. Numbers 1 and 6 are close to what I tested today. **2, 3, 4, 5, 7 and 8 are written from what I learned and have not been run.** Run one, look, and change it if you must. "Painted over in flat grey" is a job of ten seconds in code and must be done before the request.

### 1 shield alone
**ATTACH: views/p2-shield-front.jpg (cropped to the shield)**

> One single object, alone: an energy shield, seen exactly from the front, flat like a door, not tilted. It is the shield of the attached picture, without the robot. A tall plate with a slightly hollow top edge, cut corners, one small step inward on each side about two thirds of the way down, narrowing to a blunt point at the bottom. Thick pale cyan rim. Glowing white bands: from one round white disc one band goes up left to the rim, one goes up right to the rim and one goes straight down. The one going down ends in a second meeting point, from which two more bands run up left and up right to the rim. Between the bands clear light blue glass, evenly coloured, with nothing behind it. Hand drawn cartoon, bold dark blue outlines, flat steps of colour. The background is one flat solid pure green #00BA38 everywhere outside the rim. No robot, no arm, no text.

### 2 arm closeup
**ATTACH: 1 guide-front-arm-only.png cropped to the arm, 2 views/p2-shield-front.jpg cropped to the same arm**

> Repaint the FIRST picture, a close-up of one robot arm. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His LEFT arm, named from the shoulder outward: red shoulder plate, upper arm hanging down, grey round elbow disc, red forearm with its red pod, round red collar, grey rusty gatling cannon. The upper arm hangs down. The forearm and the cannon together make one straight horizontal bar: elbow at the RIGHT edge of the picture, cannon mouth at the LEFT, pointing to the left side of the picture, not at us. Round the middle of the red forearm sits a dark steel clamp with one round flat steel plate facing us. This plate is empty. He has no hand, no fist and no fingers anywhere.
>
> Take the looks of the armour, the pod with its vent slots, the elbow disc and the cannon from the SECOND picture. There the arm is seen through blue glass: draw it here in its true colours, without any glass.
>
> The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke. Plain light grey background. No text.

### 3 front arm only
**ATTACH: 1 guide-front-arm-only.png, 2 the approved arm close-up, 3 the FRONT, SHIELD OFF view of the sheet with its cannon arm painted over in flat grey**

> Repaint the FIRST picture. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His LEFT arm, named from the shoulder outward: red shoulder plate, upper arm hanging down, grey round elbow disc, red forearm with its red pod, round red collar, grey rusty gatling cannon. The upper arm hangs down. Forearm and cannon make one straight horizontal bar across his belly: elbow at the RIGHT of the picture, cannon mouth at the LEFT, pointing to the left side of the picture, not at us. On the middle of the forearm sits a dark steel clamp with one round flat plate facing us. Take this arm from the SECOND picture. He has no hand, no fist and no fingers anywhere.
>
> His RIGHT arm: round red collar, torn metal stump with hanging wires, and one broad straight plasma sword growing out of the stump, white hot core, orange red edge. Three glowing yellow chevrons on his chest.
>
> Take everything except his left arm from the THIRD picture. The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke.
>
> One robot, two arms, two legs, two horns, one cannon, one sword. Plain light grey background. No text, no ground. He carries no shield in this picture.

### 4 three quarter sword arm only
**ATTACH: 1 guide-quarter-sword-arm-only.png, 2 the approved arm close-up, 3 views/p2-quarter.jpg with its cannon arm painted over in flat grey**

> Repaint the FIRST picture: he is turned so that his sword side is nearer to us. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His LEFT arm, named from the shoulder outward: red shoulder plate, upper arm hanging down, grey round elbow disc, red forearm with its red pod, round red collar, grey rusty gatling cannon. The forearm runs across in front of his belly from the RIGHT of the picture toward the LEFT and a little toward us, so we see the cannon mouth at a slant in front of his belly. On the forearm sits a dark steel clamp with one round flat plate that faces the way he faces. Take this arm from the SECOND picture. He has no hand, no fist and no fingers anywhere.
>
> His RIGHT arm: round red collar, torn metal stump with hanging wires, and one broad straight plasma sword growing out of the stump, white hot core, orange red edge. Three glowing yellow chevrons on his chest.
>
> Take everything except his left arm from the THIRD picture. The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke.
>
> One robot, two arms, two legs, two horns, one cannon, one sword. Plain light grey background. No text, no ground. He carries no shield in this picture.

### 5 three quarter shield arm only
**ATTACH: 1 guide-quarter-shield-arm-only.png, 2 the approved arm close-up, 3 views/p2-shield-quarter.jpg with arm AND shield painted over in flat grey**

> Repaint the FIRST picture: he is turned so that his cannon side is nearer to us. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His LEFT arm, named from the shoulder outward: red shoulder plate, upper arm hanging down, grey round elbow disc, red forearm with its red pod, round red collar, grey rusty gatling cannon. The elbow is nearest to us, at the RIGHT. From there the forearm runs across in front of his belly to the LEFT and away from us, and the cannon points to the left side of the picture and away from us, so its mouth is NOT seen from the front. On the outer side of the forearm sits a dark steel clamp with one round flat plate. Take this arm from the SECOND picture. He has no hand, no fist and no fingers anywhere.
>
> His RIGHT arm: round red collar, torn metal stump with hanging wires, and one broad straight plasma sword growing out of the stump, white hot core, orange red edge. It is behind him, on the far side.
>
> Take everything except his left arm from the THIRD picture. The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke.
>
> One robot, two arms, two legs, two horns, one cannon, one sword. Plain light grey background. No text, no ground. He carries no shield in this picture.

### 6 side sword
**ATTACH: 1 guide-sword-side.png, 2 views/p2-side.jpg with its far arm painted over in flat grey, 3 the approved arm close-up**

> Repaint the FIRST picture: he is seen exactly from the side and faces right. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His far arm is bent. The forearm runs across in front of his belly TOWARD us, so its one cannon points at us and we see its round mouth, a thick grey ring with a circle of dark holes, in front of his belly. The glowing sword crosses in front of it. Behind the grey ring a little of the red collar and forearm is seen. On the side toward the shield a dark steel clamp goes round this forearm.
>
> The energy shield is fixed to this clamp. It stands upright in front of him and we see it from its EDGE: a tall, narrow slab of blue glass with a thick pale cyan rim, no wider than his foot is high. Its broad face looks to the right, away from him. It is never turned toward us.
>
> His RIGHT arm: round red collar, torn metal stump with hanging wires, and one broad straight plasma sword growing out of the stump, white hot core, orange red edge.
>
> Take his looks from the SECOND picture. The cannon looks like the one in the THIRD picture. The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke.
>
> One robot, two arms, two legs, two horns, one cannon, one sword. Plain light grey background. No text, no ground. One shield. No hand, no fist, no fingers.

### 7 side shield
**ATTACH: 1 guide-shield-side.png, 2 views/p1-side-left.jpg with its arm painted over in flat grey, 3 views/p2-side.jpg for the damage**

> Repaint the FIRST picture: he is seen exactly from the side and faces left. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His near arm is bent. The red upper arm hangs down. The elbow points AT US: from the elbow the forearm runs AWAY from us, across in front of his belly, so we see only the round elbow disc and the short end of the forearm behind it, never its full length. The cannon is on the far side and cannot be seen. The arm does not reach toward the shield.
>
> The energy shield lies along the outer long side of this forearm. We see it from its EDGE: a tall, narrow, upright slab of blue glass with a thick pale cyan rim, directly in front of the elbow, almost touching it. A dark steel clamp sits BETWEEN elbow and glass, behind the shield, and does not grip round its rim. The tip of his glowing sword shows beyond the shield; it belongs to the far arm.
>
> Take his looks from the SECOND picture, the damage and the glow of the sword from the THIRD. The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke.
>
> One robot, two horns, one shield, one sword tip. No hand, no fist, no fingers. No pale second leg behind him. Plain light grey background. No text.

### 8 back
**ATTACH: 1 guide-back.png, 2 views/p2-back.jpg with its cannon arm painted over in flat grey**

> Repaint the FIRST picture: he is seen exactly from behind. The FIRST picture is a photograph of his rough 3D model. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is. Do not copy its rough facets or its flat colours.
>
> His LEFT arm is at the LEFT of the picture now. It is bent forward, so only the shoulder plate, the back of the upper arm and the elbow are seen. Forearm and cannon are hidden in front of his body. The energy shield is in front of him, on the far side: only its left rim and a strip of blue glass look out past his left arm. Everything else of it is hidden by his body.
>
> His RIGHT arm: round red collar, torn metal stump with hanging wires, and one broad straight plasma sword growing out of the stump, white hot core, orange red edge. It is at the RIGHT of the picture and points down to the right.
>
> Take his looks from the SECOND picture: the grey spine with one vent between two red back plates. No exhaust pipes, no chevrons. The drawing style: hand drawn cartoon, cel shaded, bold dark ink outlines, flat steps of colour, never realistic. His looks: red armour, dark grey joints, golden horns, small bright green gem on the forehead, orange eyes, orange face plate, bullet holes, scratches, thin glowing orange cracks, a little smoke.
>
> One robot, two arms, two legs, two horns, one sword. No cannon is seen from behind. No hand. Plain light grey background. No text.

---

# SHORT VERSION. Read this before every single picture

**Before you order**
1. **Which moment is it, and what does he wear then?** Look into `story.json`, not into your memory.
2. **Is there an approved picture of this state FROM THIS SIDE?** No: stop, make the reference, ask Stephen.
3. **Can I draw it as a stick figure in thirty seconds?** No: 3D first. The picture model never works out how things fit together. I do.
4. **ACT IT OUT FIRST** (Stephen, January 1). How would a real person hold it: what carries the weight, what does the right hand do, what the left, where is the trigger? Build it once in 3D, he approves it (`holds.json`). Then every picture attached to the order is compared with it (`check.py refs`). **For each held thing, five answers:** which limb carries it, which part touches which, are they parallel or at a right angle, where does it point in the picture, what is in front and directly behind.
5. **Can a real camera see all of this at once?** A shield worn on the arm is a thin line from the side.
6. **Do all references say the same?** Crop or paint over in grey what is wrong. The picture beats the word.
7. **Look for "keep".** Does it keep the very thing that must change?
8. **Three references:** first where everything is, second how it looks, third the difficult part. For each: take this, ignore that.
9. **NEW ART IS ALWAYS GENERATED** (Stephen, December 31, stands above everything here). No cutting, pasting, turning, bending, cloning or patching of drawings to make a new pose, a picture in between, a missing part or a new side, unless he says yes to that one case. (The older advice "hard objects are painted once and laid on in code" and the pasting in number 15 now need his yes.)
   **THE WHOLE REFERENCE SHEET goes along with every order, every single time,** besides the approved view of this side and the close-ups.

**After it comes**
10. **ONE picture. Look. Then the next.** Never five at once.
11. **Look as if somebody else had made it.** What carries it? What touches it? What is behind the middle? Three strange things.
12. **Fresh reviewer,** with the enlarged parts beside the approved view. He describes first, then he learns what it should be.
    **An animation: EVERY picture of it, enlarged.** Count arms, legs, feet, hands, weapons in each. Follow every outline: cut lines, holes, floating parts. Look hardest where dust, smoke or light sits.
13. **A known fault is mended or told, never covered up. Fatal: never goes out. Visible: repaired. Small: tell him.**
14. **Pose or hold wrong: new guide. One part wrong: edit, ONE change.**
    **A picture between two finished ones** (Nyx, January 1, seven tries): start from ONE of the two and move one leg or one arm. Never lay the other one beside it: the model copies it. It does not lower or raise a whole figure.
15. **Three tries, then another METHOD,** not other words. **One small thing wrong on a big sheet:** cut that ONE drawing out, enlarge it to a square of 1024, give a right drawing as the second picture, say which side of the PICTURE, then paste it back (Vega's headset, December 31: wrong three times on the sheet, right at once alone).

**Before a film**
16. One shot, one film. Clean pictures, no numbers in them, exactly 9:16. The first picture already shows everything right. A change of state is a cut. One draft of the hardest shot first.

**When he is angry**
17. Stop. Open the picture. One sentence about what is wrong. Find the cause. Send one thing that is right.

**Never say "it is right". Say what you see.**

## Learnt at Nyx's run (January 1): redrawing soft film pictures one after the other
- Words do not beat the picture. What must not be drawn (a skirt that flies up, a pouch) is painted over in the guide: a flat patch in the right size.
- Every hand, leg and tail of a model drawing comes along as a third one. The finished neighbour goes along WITHOUT its legs, moved to where the body is in this pose.
- A finished drawing of the same move is too strong as a model when the pose differs: the result is a copy. Take the model from another move.
- A fault in one drawing is handed on to the next. Mend it before its neighbour is ordered.
- A changed reference needs a NEW FILE NAME, the address is cached for minutes.
- First run with half the poses, a fresh reviewer, then the poses in between: the causes are found before the other half is paid for.
