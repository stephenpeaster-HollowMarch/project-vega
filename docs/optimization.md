# Making the game fast: the request, written the way a professional would ask

Stephen, December 30: "I want a deeper version of this task, not a bigger one." This
is his request in its deep form. Queue 100, 101 and 98 are worked from it.

> Make Bullet Belles start fast and run without a visible hitch on Stephen's own
> phone, with every picture looking exactly as it does today. Do not guess.
> Record real starts and real fights on that phone first: every step of the
> loading, every frame. From these recordings name the few moments that cost the
> most, with the cause of each proven by switching it off and measuring again.
> Fix only those, the worst first, one at a time. After every fix record the same
> scene on the same phone and compare. Prove with pictures that nothing looks
> different. Finished when a start after the first takes at most 5 seconds, no
> frame during overdrive, black hole and boss takes longer than 33 ms, and none of
> it gets worse again, because a check runs with every update.

- Source: raw frame times and loading marks from his phone, never averages, never
  only the test machine (it has no graphics chip).
- Order: measure, name the cause, prove it, fix one, measure the same again.
- Codex measures and proves causes, I change the code, nobody touches the look.

## Log

### What his own notes already say (44 notes, December 28 and 29, read December 30)
Phone (1080x2235, inside the app 1101x1919), share of frames over 22 ms:
- black hole 6 to 35 percent, 48 to 53 frames a second in the long recordings: the worst by far
- overdrive 1 to 7 percent, 84 to 116 frames a second
- boss 0 to 3 percent, waves 1 to 8 percent (more after a black hole)
PC (1315x1908): 144 frames a second, almost nothing late, in every situation. The PC is not the problem.
These are shares, and the last 180 frames before a note. They do not name a cause. For that the recorder is needed.

### Cause 1, start: everything was loaded again every time (proven)
162.8 MB at every start. Same page, same machine, 50 Mbit: 33 s before; kept on the device 7 s and 0 bytes. On the phone: still to be recorded.

### First real start on his phone (December 30, 3:05 PM, the first one after the update, inside the Claude app)
Page open 0.1 s, engine compiled at 28.9, all 137 MB there at 70.3, game's own code begins 72.0, stage built 73.2, menus built 73.5, first picture 77.5.
- 70 s of 77 are the download, about 2 MB a second. Only the first time, if the app keeps the pieces: the next recording will say.
- Of the 7 s after it, 4.0 are the very first picture. That is the largest step of a second start.
A quiet piece of a wave: 163 frames, middle 16.7 ms, one frame of 51 ms.

### Second real start on his phone (3:08 PM): 7.2 s, 0 MB loaded (was 77 s)
Page 0.2, bytes from the device 0.2, engine compiled 0.55, game's own code begins 2.0, stage built 3.3, menus built 3.5, first picture 7.2.
The app keeps the pieces. Cause 1 is proven and fixed. Target 5 s: 2.2 s to go, the largest step is built -> drawn, 3.7 s.

### The first picture: a wrong suspect, then the cause
- Suspect: the 3D bridge drawn unseen behind the cabinet. Switched off: 5.2 s instead of 5.3. NOT the cause, taken out again.
- Every call to the graphics interface timed: 133 programs are built one after the other inside the first picture, 4.4 of 5.6 s. They are built whether anything uses them or not.
- Cure (tools/bridge3d/early_shaders.js): the device remembers the sources and hands them over all at once while the engine loads; those met later in fights follow while the menu stands. Test machine, taking turns: 8.9 and 8.4 s before, 7.2 and 7.3 s with it, 153 of 153 ready, same picture.
- On the phone: every third start goes the old way, the recordings will say.
