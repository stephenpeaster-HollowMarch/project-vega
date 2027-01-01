# The world around the gate is alive (178)

Stephen, December 31, 9:51 PM: "This looks good I also would like if the water was actually moving around a little clouds are
moving in the background smoke was moving around the far distance in the hills and mountains surrounding the gate and so on
basically I wish the environment was more dynamic alive and moving well not looking stretched copy and pasted or like
resolutions are being obviously manipulated all the animations should look polished complete original no shortcuts and very
clean"

## What is wrong today (looked at in 1080 by 1920, December 31, 10:34 PM)
- Sky, hills and sea are ONE painting (`tools/bridge3d/island.png`, 941 by 1672). On his phone it is enlarged about one and a half
  times, so it is softer than the gate in front of it. That is the "resolution" he sees.
- `surf.gdshader` only bends that painting. Waves do not roll, they wobble in place. That is the "stretched" he sees.
- Nothing in the sky or on the hills moves: clouds, mist and wind turbines stand still.

## What it becomes: layers, each drawn new and sharp, each with its own clock
From back to front. Every picture is generated whole in our style with the painting of today as the approved view. Nothing cut, pasted or bent.
1. **Sky**: clean blue with light, no clouds in it.
2. **Clouds**: two rows of complete clouds on their own, far ones small and slow, near ones larger. They drift.
3. **Far hills** and **near hills** apart, without mist and without turbines.
4. **Mist and smoke** between the two rows of hills: complete drawn wisps that rise, drift and dissolve. A film of them, cut free, on a loop.
5. **Wind turbines**: mast still, the three blades really turn.
6. **Sea**: a drawn surface of waves, filmed as a loop that closes, laid on the real flat sea in perspective: waves roll toward the
   rocks, crests catch the sun, small and dense far away, large near us.
7. **Surf at the cliffs**: as now (166), fitted to the new waves.

## Rules
- At most three things move at once in the background, two in boss fights and dense waves (Muse 818 to 820). Nothing crosses or opposes
  the direction of the road. Nothing grows toward us. Clocks that never meet: clouds 23 s, mist 29 s, waves 17 s.
- Every layer at least as sharp on a phone 1080 wide as the gate.
- Costs on a weak phone: measured by Codex before it goes live. No film decoder may run all the time: waves and mist are picture sheets.
- Overdrive, Nyx's night and the black hole tint the whole world: every layer takes part.
- He sees a picture of the layers first, then the running game, then it goes live.

## Order of work
1. One picture of the finished view (sky, hills, sea, no gate) at double size, approved view attached. Fresh reviewer. He sees it.
2. The layers from that picture, one by one.
3. Waves and mist as films from exact first picture to the same last picture, so the loop closes.
4. Into the game, measured, reviewed picture by picture, shown to him, live.

## The sea (December 31, 10:55 PM)
A picture of the sea from straight above was tried once (`art/places/island/sea-above.jpg`): beautiful, but it is painted at a slant all the same and its edges do not meet. Not used. Next: a film of the sea in the game's own painting, with the painting as exact first and last picture, so that the slant, the colours and the edge at the shore are right by themselves. From it a small sheet of drawings that runs as a loop, no film player.

## Built (December 31, 11:49 PM), switched off until Stephen has seen it
- `tools/bridge3d/world.gdshader`: one quad, from far to near: sky, far clouds (once round in 310 s), near clouds (190 s), three wind turbines (24 drawings, 20, 18.9 and 17.6 a second; at 8 a second they ticked like a clock, a fresh reviewer), hills, shadows of the near clouds on the hills, four banks of mist (29 and 23 s) behind the traced front ridge, surf, sea.
- The sea: two films (left and right of the bridge, the bridge hides the middle), 40 drawings each, 8 a second, faded from one to the next, the right half runs half a round behind the left one, so the whole never swells in one beat.
- The shore: the sharp painting stays, only the movement of the film is added to it.
- `tools/art/film/world/layers.py` cuts and bakes all sheets. Nothing is painted there.
- Loading: one sheet per picture, each looked at once by a single point (Codex), the old painting stays until all eleven are in.
- Sizes: sea 4 x 2040 x 1664, clouds and land 2048 x 880 each, mist 1920 x 600, turbines 960 x 640, sky 1024 x 440, ridge 472 x 202.
- Still open: fresh reviewer, real browser, weak phones (if it costs too much there, they keep the still painting), his yes.
