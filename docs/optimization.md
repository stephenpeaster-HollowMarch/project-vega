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

### The speed test on his phone (December 30, 3:29 PM, 18 takes, 60 pictures a second is the most his screen shows)
Longest picture in ms, first use / later uses:
| | first | later |
|---|---|---|
| overdrive begins | 575 | 23 to 31 |
| overdrive ends (0.4 s before the end) | 45 | 39 to 49, every time |
| black hole, charging | 110 | 24 to 28 |
| black hole, open | 66 | 29 to 43 |
Middle everywhere 16 to 17. Switched off one at a time: screen colours, lightning and bullets, fewer pixels: no difference. Sound off: the slowest 5 percent fall from 22-23 to 19-20 ms.
- CAUSE 2, first use: programs built one after the other. The page wrote down 11 of them in the half second of the first overdrive, 3 at the first black hole. Same cure as for the start, it works from the second session on. To be shown by the next recording.
- CAUSE 3, every start of a sound: the engine's web part copies the whole recording (index.js, _duplicateAudioBuffer), 40 MB for the 115 s of battle music, exactly when overdrive ends. Now they share it: 31 copies instead of 819 in the same scene, loudness unchanged. To be shown by the next recording.
- Not explained: one single gap of more than 655 ms in take vega/8, with hardly any work of our own in it. Seen once. Watch it.
- The old notes with 26 to 35 percent late in the black hole are from December 28 and 29. The test does not show that any more. Real fights will say.

### After an update
30 MB were loaded again although hardly anything had changed: code and pictures shared pieces. Code has its own small pieces now (53 pieces).

### After both cures, real fights on his phone (December 30, 4:29 to 4:33 PM)
- Start with programs built ahead: menus built -> first picture 833 ms, before 3,705. 171 of 178 ready. The whole start 8.8 s, of it about 4 s for 58.6 MB of the update. Without a download it should be under 5 s, to be shown by the next one.
- Overdrive, first use of the session: longest picture 115 ms, before 575. The 43 ms at its end are gone (3 uses, nothing at that place).
- What is left in a fight: single pictures of 250 to 580 ms, nearly all of it our own work, at moments where 72 programs were met for the first time (10, 5, 15, 21, 10 and 11 in the six pieces). They are remembered now. The next session must show them gone. An update that changes shaders brings some of them back once: think of a rehearsal behind the menu.
- Two pictures of 288 and 130 ms in overdrive with hardly any work of our own, just before the boss came. Not explained yet, the second riddle of this kind.
- Everyday: his screen runs at up to 100 pictures a second, middle 10 to 15 ms, the slowest 5 percent 17 to 24 ms, overdrive against the boss 34 ms with up to 322 things drawn. That is the next steady cost to look at.

### His phone, December 30, 4:52 and 5:21 PM: the comparison is decided
- Menus built -> first picture: programs ahead 1,375 ms (153 of 178 known, right after an update) and 833 ms, the old way 5,458 ms. Whole start with an update 9.7 s and 8.8 s, the old way 11.9 s although nothing had to be loaded.
- In the fight the old way also has the long pictures again: 634, 586 and more than 655 ms.
- So the comparison is over: from the next update EVERY start builds ahead (#plain still forces the old way for tests).
- Open: from "loaded" to "stage" takes 3.3 to 5.6 s on his phone now, 1.8 to 2.4 s earlier. That is the next thing to look at, together with engine -> code (Codex: A and B).

### The bridge comes after the first picture (December 30, 7:20 PM, not yet measured on his phone)
- Measured without a browser: from "ready" to "stage" 1.5 s, of it 1.28 s loading 133 files and 0.23 s building. Nothing of it is seen behind the arcade cabinet. The largest: turns.png 190 ms, allies.png 89, siege 44, goods 39.
- Also found: the five still pictures of the duel, added this very day, cost 130 ms at EVERY start. They are fetched now when a duel can come.
- Now: cabinet first, then the files one after the other in small bites (fetch_stage in src/main.gd, list stage/parts.json made by stage_parts.py). Pressing start earlier loads the rest at once. Tests and films still build everything at once.
- Test machine, same page, second and third start: first picture 7,214 and 6,545 ms before, 3,079 and 2,903 ms now. Longest picture afterwards 417 ms (building the bridge, behind the cabinet).
- The check tests/start_weight.gd fails if somebody loads more pictures before the first one.

### His phone, December 31, 1:38 and 2:42 AM (after the bridge came after the first picture)
- START: first picture after 7.9 s (44 MB of the update loaded) and 3.5 s (24 MB loaded). The goal of 5 s is reached.
- BUT the stutter came back: only 30 instead of 153 programs were handed over ahead. "First" ended with the first picture, and the 120 of the bridge now come after it. They were built one by one behind the menu (2.1 s), the rest followed at one per 120 ms, 20 s for all, too slow for somebody who starts at once.
- And programs this device had never met: 39 at the start of the duel or boss of wave 1 to 2 (128 to 140 s), 25 in wave 2 (160 to 175 s), each 5 to 60 ms, one after the other: pictures of 300 to 460 ms.
- Codex measured the same on the test machine: 22 programs at the start of overdrive, 10 while Nyx charges.
- CURE (December 31): three waves, first picture, bridge, fights. The first two are handed over while the engine loads, the rest two per 60 ms as soon as the bridge stands. And every update brings a list of ALL programs (programs.bin), learned by playing every scene once on the test machine (tools/bridge3d/learn_programs.cjs). Whether his phone's texts are the same as the test machine's, the next recording says: programs.shared_hits.

### The cure on the test machine (December 31, night)
- Learned by playing every scene with both heroines (learn_programs.cjs, invincible, 20 minutes): 347 programs, 30 for the menu, 128 for the bridge, the rest for fights.
- Shipped as programs.bin: 40 million letters of text, but only 4,988 different lines. Line by line it is 0.15 MB instead of 9.3 MB. It lies in tools/bridge3d/programs.bin and goes into every build. Learn again when shaders changed.
- first_meet.cjs, a fresh device, new programs without the list -> with it: wave 18 -> 0, first overdrive 11 -> 0, chest 20 -> 0, coins 30 -> 0, boss 15 -> 0.
- Codex: the "stage" mark comes before the bridge is really drawn, so its 128 programs were filed as fight programs. With that corrected, 158 of 158 are ready at the first fight picture, before 30.
- Handed over before the menu they hold it up (1.6 s on the test machine), so they go out right after it is drawn, 16 at a time.
- If a device writes its programs differently, none of the shipped ones is used. It notices, remembers it ("alien") and leaves the list out.
- Still to be proven: his phone. Look for programs.shared_hits and late in the next recordings.

## How large the page may be (December 31)
One version of the page may hold 256 MiB (268,435,456 bytes). The update with the music of level 3 was
0.3 MB over it and was refused. The unpacked spare engine for browsers before 2023 (39.5 MB) is gone, a small
unpacker (tools/bridge3d/inflate.js) reads the packed one instead: 229 MB now. The build script warns from
258 MB on. Next candidates when it gets tight: the 26 music tracks (47 MB), the three films (32 MB).

## His phone, a whole run (December 31, 9:55 to 10:02 AM, the build of 9:52)
7.2 minutes, 28,900 pictures, all three levels, Vega. Time per picture in ms.
| Where | middle | 95 of 100 | 99 of 100 | longest | over 33 ms |
|---|---|---|---|---|---|
| Level 1 road / boss / sword / Overdrive | 10.9 / 12.2 / 16.5 / 10.6 | 20 / 21 / 22 / 21 | 30 / 31 / 34 / 43 | 630 / 203 / 53 / 475 | 0.8 to 1.4% |
| Level 2 road / boss / gates / Overdrive | 16.2 / 16.1 / 16.3 / 15.1 | 26 / 23 / 20 / 23 | 41 / 33 / 44 / 35 | 181 / 169 / 258 / 47 | 0.9 to 2.8% |
| Level 3 road / boss / gates / Overdrive | 14.3 / 16.3 / 16.6 / 15.8 | 22 / 33 / 19 / 22 | 34 / 50 / 26 / 39 | 378 / 191 / 176 / 49 | 0.3 to 4.8% |
| Level 3 Overdrive against the boss | 26.6 | 54 | 71 | 84 | 30% |
- Start: loaded 0.3 s, first picture 2.0 s, stage 6.5 s. Everything was on the phone already.
- Graphics programs in the whole run: 15 late ones, 342 ms together. The night before: 244, 3,958 ms.
- What is left, longest first: first Overdrive 503 ms of our own work in one picture, of that 138 ms five late programs;
  once in level 3 340 ms, of that 173 ms programs (both before the list learned again at 10:19); opening the gates in
  level 2 and 3, 264 and 202 ms of our own; the first boss coming, 75 to 158 ms three times.
- The one of 630 ms has 7 ms of our own before and 14 after: not our work, the phone itself.
- The boss death film runs at 24 pictures a second, its 41 ms are the film.

## Songs froze the picture (December 31)
The engine unpacks a whole song the first time it plays, in one go, in the middle of a picture. Measured in the browser on the
build of 2:42 PM: the song of level 1 (115 s long) 266 ms, the boss song (121 s) 289 ms, exactly as the boss arrives. On his
phone the first boss had three pictures of 75 to 158 ms.
Now the page does it: `decodeAudioData` works beside the game, the browser loops and plays the song through our limiter
(tools/bridge3d/web_music.js, src/web_tune.gd). Same test on the new build: no picture stands still for a song any more. The songs
menu, battle, boss, overdrive and well have left the game package (4.5 MB less) and lie beside it like the others. What the
fight wants next is fetched ahead (Tunes.at_hand), what nobody needs leaves the memory. A browser that cannot unpack Ogg falls
back to the engine.
Still open: each sound effect is unpacked at its first use too, but they are short (measure on the phone).


## The shader list learned from scratch, old against new (January 2, 4:04 AM)
Same build (47ead78 plus 7faae7c), same route, fresh browser each time, first start, SwiftShader, tools/bridge3d/first_meet.cjs with ONCE=1.
| | old list (8bc70d8, 619 programs, 223,293 bytes) | new list (420 programs, 175,772 bytes) |
|---|---|---|
| late while the bridge is built | 11, 45 ms | 5, 36 ms |
| late in the first wave | 5, 19 ms | 0 |
| late in Overdrive, chest, coins | 0 | 0 |
| whole list handed over | not by the end of the route (592 of 619) | in the first wave |
The five that are left ARE in the list. They are StandardMaterial programs the engine links a second time, and only one copy of each is handed over. The device notes that itself and has it from
the second start on. They fall behind the menu. Not worth a change. One run each, a test computer, no phone.
And sounds: in the browser each sound is unpacked completely at its first play, 22.95 ms more than later for od_start (Codex, Relay 1368; suspicion from Kestrel, 1336).
