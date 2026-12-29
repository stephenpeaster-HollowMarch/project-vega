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
