# How character art and animations are made (Stephen's method, December 29)

He gave this method to every Claude that animates for him. It counts for every
character: heroines, bosses, enemies, soldiers. Props, effects and places follow
the core goals in queue.md.

Reread this file and [animation-prompts.md](animation-prompts.md) before EVERY art or animation job.
The parts about Stephen are his rules. What he says in the chat comes first if the two disagree.
Our style: cel shaded, high resolution, seen from behind. The pixel art of the examples is not ours.
Check Rfab's model list before spending. No second animation before he has picked the first.

KEEP (Stephen, December 30): Vega's neutral firing stance, how she moves in it, and the over-the-shoulder carry.
Improving an animation means the same pose and the same motion, drawn better. A new pose or idea only when he asked for one.

## The rules
1. THE LOOK FIRST. No animation before he has picked the character's look. Two designs built on different ideas, beside something already approved, at game size and enlarged. What he picks is the MASTER PICTURE, reference number one in every later request. For our characters that is the sheet in art/characters and art/bosses.
2. PLAN IN FIVE LINES: what triggers the move, what it is for, its weight, the frame the blow lands on, what makes it unlike every other move. Heavy things start slowly and hit terribly, light things are quick and many.
3. ONE CLIP FOR THE MOTION. Image to video, the approved ready pose as first AND last frame, locked camera, flat plain background, no effects. Describe an exercise everybody knows, step by step, with its still moments. 480p is enough, it is a guide.
4. NEVER SHIP THE CLIP. Pick its best poses and draw each one again: 1 the master picture for the looks, 2 the clip's frame for the pose only, 3 a finished drawing of the same move. Say in words which is for what. Write the costume out every time, the same paragraph.
5. ONE POSE FIRST, beside three approved drawings on one floor line: height, head, forearms, hands, lightness. Go on only when it matches. One or two poses a picture, never big sheets. One scale for the whole move, never stretch.
6. EVERY BLOW HAS A POSE ON ITS WAY THROUGH. No weapon turns more than 60 degrees between two drawings. The contact pose is held a few frames. A walk needs 12 drawings. Nothing stays longer than four game frames unless it is meant to stand still.
7. WEAPONS are laid on in code where that is possible: ask for a plain straight blue stick, then lay the real weapon over it.
8. CHECK, ENLARGED AND MOVING IN THE GAME, full and half speed: arms, hands, fingers, legs counted; weapon straight and one size; planted feet do not slide; hands small, fingers only hinted; everything rests and hangs as it really would. Blind test: mixed with approved drawings it must not stand out. If it fails, make it again.
9. TWO VERSIONS that differ in idea, both finished, beside today's. Say which one you would take and why, in one line. Built in, switched off.
10. SHOW IT AS A VIDEO from the real game (MP4, about 10 seconds, under 2 MB: today's, A, B at full speed, then A and B at half speed, a small label on each), then one still picture with every drawing in a row, then ONE pop-up: the recommended answer first, always with "Something is off". If he taps that, ask with named faults: legs, arms or hands, proportions, choppy, flicker, the idea itself. Change only that.
11. HIS CHOICE GOES IN THE SAME DAY. Write down his words. Never touch a move he has passed unless he asks. When he praises something, its files and prompts are the model for the next one.
12. If several things were turned down already, stop and find the cause first: the design, not the same character, the motion, or it does not belong. Then one animation, the one seen most.
13. REPAIR: "Redraw exactly the FIRST picture. Change ONE thing: ..." One change at a time. Three failed tries, then stop: the pose or the design is wrong.

## Tools
- Clip: `atlascloud:h3-developer-i2v`, imageUrl and lastFrameUrl the same picture, duration 4 or 5, 480p.
- A frame of the clip as a link: POST /api/video-editor/extract-frame {videoUrl, timestamp}, free. For frame n ask (n - 0.8) / 24.
- Redraw: POST /api/image-generation/img2img with `replicate:google/nano-banana-3`, imageUrls [master, pose, finished drawing], transparentBackground true, outputFormat png, async true. This gives a truly transparent picture, edit_image does not.
- Finished pictures together: GET /api/image-generation/gallery?limit=100, with a name at the start of each prompt.
- Keep every original with its prompt beside it. Ceiling before each job, ask him above $10.

## Heavy attacks: movement first, pictures after (January 1, after Stephen's "stiff everything still looks")

What went wrong with the first sweep of boss 1: twelve drawings, and in all of them legs, hips, chest and head were the same picture. Only the arm went round. All drawings lay where nothing happens, none in the blow. Playing it faster does not help.

1. **Before one picture is ordered, the move exists as movement** on the 3D skeleton, in the running game, with the right timing (`tools/art/film/boss/moves`, costs nothing). Stephen judges the movement there, beside today's. If the plain version looks stiff, no painting will save it.
2. **Key poses of a heavy blow,** each with an outline of its own (black outlines of two neighbours look alike: it is no key pose):
   stance, sink (both knees, weight on one leg), wound up and HELD, **hips first while the blade is still back**, blade passes low in front of us, contact, over-swing past the balance, caught (sinks once more), push up, stance. The pose everybody forgets is hips first. It makes him heavy.
3. **Order inside the movement:** hips, then chest, then arm, then blade. Head stays on the player, then follows last. The other arm swings against it. Feet stay planted until he steps, and the body moves over the foot that carries it.
4. **Timing at 60 pictures a second:** sink 8, wind-up 11, still 20 or longer with a growing tremble, hips 4, blade across in about 6, contact frozen 7, over-swing 8, caught 10, back 30 to 40. Uneven on purpose: fast and lethal comes from the stillness before it. A longer warning makes the stillness longer, never the movement slower.
5. **No more than about 60 degrees of blade** between two drawings, except inside the trail of light, which follows the true path of the blade.
6. If a move is filmed after all: never one film from stance to stance. Key poses first, then film from pose to pose, so that the body HAS to change.

## A solid body that looks drawn (January 1, 2027, boss 1, tools in tools/art/skin and tools/art/film/boss/moves)
The answer to "stiff" and "blurred" at once: the figure is a real body with a skeleton, and its surface is a painting in the
hand of its sheet. Every move can be changed in minutes, every picture is sharp, nothing has to be filmed.
1. `views.gd` photographs the model at rest from six sides (front, back, left, right, front and back from above), no perspective.
2. Each photograph is painted over (nano-banana, 2k, 10 cents): FIRST the photograph, SECOND the whole sheet, THIRD the approved
   view from that side, and NOTHING else. A further drawing of the whole figure pulls the pose to itself (four horns, long legs).
   Say what stays: the same height in the picture for horns, shoulders, knees and feet, the number of horns, "nothing is added to
   it" for an arm that ends. Say what light: even and soft, no cast shadow.
3. `bake.py` lays the six paintings back on the model. Each spot takes the painting that looks at it most directly; near an edge
   between near and far only if no other sees it; what nobody sees gets the old colour, taught by the painted spots.
4. What the model does not have (torn sleeve, clamp, collar) is modelled as a solid shape (`parts.py`), photographed from four
   sides in one picture, painted over the same way, laid back on (`parts_uv.py`).
5. What must go (the lost cannon) leaves the mesh itself. What stands off is pressed flat, never cut: a cut leaves a hole that
   is seen as soon as he turns.
6. Look in the game: painted surface, one flat step of shade, one of light, warm light from the blade, an ink line of always the
   same width on the screen (the body once more, a little larger, only its far side).
7. Parts sit on the axis of the arm, measured on the mesh, not on the bone: they were 15 degrees apart.
8. The heroine is always in front: everything of him keeps its place on the screen, only its depth moves behind hers.

### What four fresh reviews of boss 1 taught (January 1, 4:30 AM). Check these before the first review of the next body
- **One body from the first to the last picture.** Film and body in one fight give a hard cut that everybody sees. The body also does the
  kneeling, the getting up, the waiting.
- **The blow must be fair and readable.** Measure where the point of the weapon and the front foot end (`reaches` in body.gd) and stop
  them where the red ends. Never in the green, never beside her boots. The blow lands on the road in full view, not under the buttons.
- **The weapon is seen in its full length.** Pointing away from us it shrinks to a stub. Wind up sideways or diagonally.
- **No hold is ever still.** It creeps on the way it came (`held`), trembles when wound up, shakes out after a blow.
- **He leaps or he steps, he never glides.** Down into the knees, legs drawn up, landing. Short ways: one foot after the other.
- **A weapon comes back another way than it went,** or it reads as a second weak blow.
- **Both legs are to be seen in every pose,** also kneeling: the kneeling leg lies out to the side.
- **Every joint that bends gets its own part** (hinge, ring). Skin that is stretched there shows as torn shreds.
- **The face is painted on its own,** large, and laid over the rest (bake.py with BASE and the HEAD picture of views.gd).
- **The ink line pointed inward for hours** because PROJECTION_MATRIX[1][1] is negative here: always abs().
- **Effects through the siege only as guests.** Whatever is added from the squad's or the boss's own turn is wiped before it is drawn.
- **Rounds lead a moving boss,** or the hit sparks hang in the air where he was.

## What the last three fresh reviews of boss 1 taught (January 1, 5:30 AM)
- **A joint between two hard parts needs something soft in it.** A cylinder between shoulder and ring looked like a loose tin can in
  three reviews, whatever its colour. Nine rubber ribs on a curve from the upper arm into the ring (gaiter in body.gd) closed it in
  every pose at once.
- **Lift a whole limb before the fire, never half of it.** The blade alone in front of the blast looked like a loose piece.
- **A sheet of the model that is open behind gets a closed body** (spikes.py). Look at every part from behind before the first film.
- **In a charge the shoulders work against the hips.** Running legs under a still chest read as a statue that is pushed.
- **Several slow rhythms that never come to rest together** keep a standing figure alive. One breath alone reads as standing still.
- **Floor light belongs behind the feet.** The light walls of the red field shone through his shins.
- **Measure before mending.** The fire sat at the right place the whole time; the blade was drawn over it.
- **A change for one shot is looked at with the full volley as well.** Two places for two shells would have been two places for fourteen.

## A blow or a lift: few key pictures, more before and after them, never in between (January 2)
From Wren's research (Relay 1427: Dead Cells, animated by one man over a rough 3D figure). First the key pictures, as few as possible, until the movement reads. Then more time and more pictures BEFORE (she goes down and takes up the weight) and AFTER (she catches it, hair and cloth follow). Evenly spaced pictures in between make it stutter and weigh nothing: a fresh reviewer wrote exactly that about Nyx's lift with nine even pictures. It is different for running: there the way between IS the movement.

## The lift of the cannon (Nyx), before it is drawn
Read January 2, 2027, 7:40 AM:
- Dead Cells (Thomas Vasseur, gamedeveloper.com): attacks are made pose to pose, "timed with the least amount of frames possible", "Never in-between". The feeling of movement, impact and strength comes from EFFECTS laid on it, not from more pictures. He gives no numbers and says nothing about heavy things.
- AnimSchool, animating weight (playbook, Relay 1469): the middle of the body moves, the feet answer, up gets slower and down gets faster, never even spacing.
So for her: five or six key poses, no pictures in between. Down in the knees with the hips already under the cannon, one foot shifts, slow near the top, fast down, and where it lands on the other hip: dust at the boot, a short shake of the jacket, the light on the barrel. The time sits before and after, not in the way over.
