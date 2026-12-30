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
