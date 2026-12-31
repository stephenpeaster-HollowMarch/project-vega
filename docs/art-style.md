# How we make the art of Bullet Belles

Permanent. Written December 30, 2026, at Stephen's request: "Can you make sure
you save some permanent notes about how we should create the art for the game?
I don't want you to lose this context, because I think we're on the right track
here." Read this before EVERY picture, effect or animation. The approved look:
`docs/art-style.jpg`
(flame, fireballs and explosion style approved; the three rows of burning enemies
are new and still wait for his OK).

## RULE NUMBER ONE: ONE LIVING CARTOON WORLD (asked for by Stephen, December 30)

The heart of it: the game is a hand drawn cartoon that is REALLY HAPPENING in one
place. Nothing is laid on top of the picture. Everything is IN the world, touches
what is around it, and changes it. Drawn like a cartoon, behaves like it is real.

Everything we add must do all six:
1. IT HAS A PLACE. It stands at a real spot on the road. What is in front hides it, it hides what is behind. In a crowd it is between them and only partly seen.
2. IT COMES FROM SOMEWHERE AND GOES SOMEWHERE. Fire leaves the barrel, crosses the road, dives in among them. Nothing just appears.
3. IT TOUCHES THINGS, AND THEY ANSWER. Whoever is hit reacts to exactly that: fire burns them to ash, a blow throws them, a blast knocks them over.
4. IT SHARES THE LIGHT. It throws light on what is near, stands in the same sun, has a shadow.
5. IT LEAVES A MARK. Ash, smoke, scorched road, embers. Then the mark fades.
6. IT IS DRAWN BY THE SAME HAND. Ink outline, flat steps of colour, clean shapes, like the heroines. Never a photo, never real film.

The test, before he sees it: freeze the picture in the thickest crowd. If it could be
lifted off like a sticker, it is not finished.

## The look, in Stephen's words
- "This is the right art style." (the drawn flame, `art/effects/toon/jet-key.jpg`)
- "I like this fire effect." (the rolling fireballs, `art/effects/toon/puffs.jpg`)
- "While I do want better graphics, I don't necessarily want realism per se. I want to keep our cartoonish aesthetics, but just have higher fidelity animations."
- "It looks too realistic from a realism perspective. I want excellent graphics, but within the art style of the game."

## What that means
- Hand drawn, cel shaded, like a premium 2D animated action series.
- Clean, bold shapes. Dark brown ink outline around the outside, few lines inside.
- Colour in flat, clear steps. Fire: white-yellow core, golden yellow, orange, deep orange-red rim. Smoke: round dark plum-grey puffs with one lighter step on top. Dust: sand coloured puffs.
- High fidelity comes from the drawing and from many smooth pictures, never from photo texture.
- NEVER: real film fire or smoke, photo texture, noise, blur, soft glow blobs, thin code-drawn lines, boxes, plain stars or gears.
- Red is only for what can hurt the player. Fire belongs to the fire upgrade and to explosions, normal guns shoot TRACER BULLETS.
- Each cause has its own result: a burned enemy catches fire, chars and turns to ash. No bullet casings from a flamethrower, but smoke from its barrel.

## How we work with Stephen
- No concept sheets. Make several FINISHED versions that could go in the game, put them in the real game, film them side by side with numbers, he picks.
- Today next to new, half speed, about 10 seconds, under 2 MB, playable on his phone.
- What he has not picked stays switched off. What he likes is never changed without asking.
- KEEP: the QTE (shield duel). Stephen, December 31: "I'm very happy with the QTE event as it stands." No change to it without his word.
- EVERYTHING HAPPENS IN A WAY THAT MAKES SENSE IN THIS WORLD (Stephen, December 31: "everything in this world should happen in ways that make logical sense"). Nobody and nothing rises out of the road, falls from nowhere or fades in. Enemies and bosses come out of the gate, belts carry goods, flyers fly in. Before something new arrives: where does it come from, and could one see it coming? Things have WEIGHT and never pass through each other; a heavy thing does not bounce (Stephen, 155). KEEP: the furnace roller as it is.

## The steps that work
1. KEY PICTURE. One picture of the strongest moment, `replicate:google/nano-banana-3` (about 7 cents), on flat solid pure blue #0030FF (green #00BA38 for the heroines). The background colour must not be in the drawing.
2. Characters and enemies: always attach their `sheet.jpg`, and the approved flame as the picture for the style.
3. FIRST AND LAST PICTURE, when it must begin or end in a certain way: edit the key picture ("The same drawing, but its first instant ...").
4. ANIMATE with `atlascloud:h3-developer-i2v` (about 20 cents for 4 seconds, 480p). Key picture as the first frame, `lastFrameUrl` for the end or, for a loop, the same picture again. Always say: hand drawn 2D anime effects animation, cel shaded, ink outlines, flat colours, camera completely still, the background stays one flat solid pure blue the whole time.
5. LOOK at all pictures in a row before using them.
6. CUT OUT and pack 16 to 20 of the best pictures on one sheet: `tools/art/toon_fire.py` (key, size, bleed), `tools/art/gunfire_sheet.py`, `tools/art/ash_sheet.py`. Fast moments get more pictures, slow ones fewer.
7. INTERLOCKED, NEVER PASTED ON (Stephen, December 30: "This is the sort of cut and paste and uninterlocked world that I'm trying to avoid"). Every effect has a real place and depth on the road. What stands in front of it hides it, fire in a crowd burns between the ranks and is only partly seen. Test it in the thickest crowd (wave 3), not only on the empty road.
8. IN THE GAME: one drawing stepped from picture to picture, never melted together. It stands on the road, has a shadow, throws light, is sorted with the others. One big drawn shape beats many small overlapping ones.
9. FILM IT in the real game, enlarge it, compare with `docs/art-style.jpg`, fix, then all checks.
The heroines have their own method on top of this: `docs/animation-method.md`. For them
the frames of a clip are never used, every pose is drawn again. Effects may use
their clip pictures (the approved flame does).

## Prompts that gave the approved results
Explosion: "One big explosion for a stylized cel shaded anime arcade game, hand drawn look like in a premium 2D animated action series. Chunky rounded fire clouds with clean bold shapes, dark brown ink outlines, flat layers of colour in clear steps: white-yellow in the hot centre, golden yellow, orange, deep orange at the rims, then a few round puffs of dark plum-grey smoke with one lighter step on their upper edges. Curling cartoon flame tips, a few drawn sparks and small rock chips flying outward. NOT realistic, no photo texture, no noise, no soft photographic fire, no lens blur. ... The background is one flat solid pure blue #0030FF everywhere, right up to the outline. No glow on the background, no shadow, no ground, no text."

Flame: "One big FLAMETHROWER JET ... Long flowing drawn flame licks run along the stream. Clean bold shapes, thin dark brown ink outline around the outside, only a few inner lines, flat steps of colour: white-yellow core along the middle, golden yellow, orange, deep orange at the edges. ..."

Enemy on fire: "ONE single [enemy] from the FIRST picture, exactly his design, seen from the front, full body ... He has just caught fire: drawn cartoon flames in exactly the style and colours of the SECOND picture lick up from his legs, arms, shoulders and back, his armour is still clearly visible. ..." and the film: "... The fire turns him completely black like charcoal, with glowing orange cracks. He freezes as a black statue of ash. Then he crumbles from the head downward ... Only a small low heap of grey ash with a few orange embers remains ..."

## Learned the hard way
- Asking for "painted" or "filmed" fire gives realism. Ask for "hand drawn, cel shaded, ink outlines, flat steps of colour" and list what it must not be.
- Bullets with their brass case still on, five pointed stars and gear shaped flashes are wrong: say so in the prompt.
- Ribbons of fire behind normal bullets look like fireballs. Tracers are slim needles of light.

## When Stephen names a game as the model (December 30, the treasure chest: "Great job, you successfully did it.")
Two of our own ideas for the payout were turned down before. This one worked, and this is why:
1. FIND REAL FOOTAGE and look at it picture by picture, every size and variant. Not articles about it, not memory.
2. MEASURE: seconds, how many beams, how many coins in the air, tempo, where the hits fall, when it is silent, what gives the big prize away and how early. Write it down (docs/payout.md) and have a second pair of eyes measure it too.
3. KEEP THE BUILD of their scene closely, in their order and with their lengths. Do not "improve" it.
4. MAKE EVERY PICTURE AND NOTE OUR OWN: our chest, our colours by our rules, drawn light, our tune.
5. A REAL 3D OBJECT from drawings: front view (nano-banana-3), side view as an edit of it, both at one height on white, RFab 3D from both views (30,000 tokens with texture), cut and finished with tools/art/payout/chest.py. Light is drawn in grey steps and coloured in the game.
6. Look at it at full size and fix at least four things before he sees it. Film with sound, the best version first.

