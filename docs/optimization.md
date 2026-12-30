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
