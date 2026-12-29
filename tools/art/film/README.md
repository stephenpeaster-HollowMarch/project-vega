# From video to game frames

Stephen's rule: moving art is filmed, then cut into frames. Never bend a still.

1. Draw the keyframes from the character sheets. Second look. Stephen approves.
2. Film between them: first and last picture given, locked camera, flat green.
3. Heroines: `hd.py` carries the detail of the painting onto a small film, `enc.py`
   cuts her out and writes an .ogv with the outline stored below the picture
   (`src/reel.gdshader` puts them together).
4. Items: film one full turn, `angle.py` measures the angle in every frame,
   `sheet.py` picks 36 even angles, lines them up and writes `turns.png`.
   Every new item gets a full turn the same way.
5. The Dreadnought's second round (`boss/`): `canv.py` lines the keyframes up on
   one size and one floor line, `finish.py` cuts him out and completes every
   sword that leaves the picture (check all frames, a cut tip is a fault),
   `bake.py` joins the films into the five clips of the game and writes their size.
   `tools/bridge3d/sword.gd` plays them, led by battle time.
