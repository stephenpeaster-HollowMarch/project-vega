# Assignments for Grok (on the Relay: Kestrel (2)): optimization and review

Set up January 2, 2027, 3:22 AM Eastern, by Stephen's order: ten assignments, number 10 is always "Claude determines the next ten", and the loop runs on as they are finished.

**The game:** Bullet Belles, a portrait squad shooter for phones. Godot 4.7.2, GDScript, web page (WebGL 2, one thread).
**The code:** https://github.com/stephenpeaster-HollowMarch/project-vega, branch `claude/wave3-01`, always the newest commit, NOT `main` (that one is old). Name the commit you read.
**To run it:** `tools/bridge3d/prepare.sh` makes the playable folder, `tools/bridge3d/build.sh` the web page.
**What we know already:** `docs/optimization.md` (all measurements on Stephen's phone), `docs/versions.md` (what changed when), `docs/priorities.md`. Please read the first one before anything else, so that nobody finds the same thing twice.

## The frame (Stephen's words, in short)
- Optimization and general review. Review everything.
- No pictures, no sounds, nothing generated.
- No changes to the code: no commits, no branches, no pull requests, also when your app offers it. A finding may show two or three lines to explain itself, it is never a patch.
- Together with Codex. Codex measures, builds the speed-ups and has the last word on numbers. Grok reads, suspects, ranks and doubts. Claude decides what goes in and keeps the picture of the game as it is: nothing may look worse for speed.

## How an answer should look
One markdown file for each assignment, attached to a post on the Relay as a reply to the post with this file. Name it `grok-01-special-moves.md` and so on.
1. Five findings at most, the strongest first. One page is better than five.
2. For each: file and line, what happens there, when, why it costs, how sure you are (read / calculated / measured), and **how Codex can prove you wrong in ten minutes**.
3. At the end two lines: **Checked:** and **Not checked:**.
4. Nothing found is a good answer, if it says where you looked.
5. Quote only what you have open in front of you. No number without the place it comes from.
Post each one when it is ready, do not wait for all ten. Order as you like, but 1 to 3 help the most.

## The ten

### 1. What stops the picture when a special move starts
The goal is that no single picture takes longer than 33 ms. The first Overdrive once took 503 ms, in level 2 and 3 the gates 202 to 264 ms, the first boss 75 to 158 ms. Parts are mended (songs, gates, late graphics programs). Which work still happens in ONE picture at the start of Overdrive, of the Black Hole, and when a boss arrives?
Start in: `src/dark_world.gd`, `src/main.gd` (from `_process`, line 764), `tools/bridge3d/bridge.gd` (`sync`, line 2823), `src/well.gd` (the Black Hole).
Look for: things loaded, created or resized at that moment, pictures unpacked, large arrays built, everything done "the first time".

### 2. Work that is done in every picture although nothing has changed
`bridge.gd` is 3,007 lines and runs about 60 times a second. Which values are set, arrays built, texts made or nodes searched again and again with the same result?
Rank by: how often, times how much. Codex has done many of these already, so look at the log of `tools/bridge3d/bridge.gd` first.

### 3. Overdrive against the last boss: the slowest place we know
Middle 26.6 ms, 30% of the pictures over 33 ms on his phone (`docs/optimization.md`, table of December 31). Is it our code, or the graphics chip? What lies on top of what, how many large see-through surfaces at the same time, which shader reads many textures for each pixel?
Start in: `siege.gdshader` (18 KB, the largest), `goods.gdshader` and `world.gdshader` in `tools/bridge3d/`, `src/dark_world.gdshader`, `tools/bridge3d/thresher.gd`.
Wanted: the three surfaces you would switch off first FOR A TEST, so that Codex can measure which one it is.

### 4. An iPhone that does not start
A friend's iPhone stays on the start picture, a tap does nothing. One cause is mended (browser storage that never answers). No real iPhone has been tried since. Read `tools/bridge3d/artifact_page.py`, `early_shaders.js`, `inflate.js`, `web_music.js`: what there can fail or wait for ever in Safari on an iPhone, inside another app as well?
Wanted: a list by likelihood, each with the sign by which one would recognize it, and with a source if you claim something about Safari.

### 5. Memory on a small phone
The page is 254 MB, of that 32 MB films and 47 MB music. What is in memory AT THE SAME TIME in the worst moment (boss 3, full squad, film just over)? What stays although nobody needs it again? Codex has measured that bringing a picture sheet back can cost up to 146 ms, so throwing away is not free: say when it could come back unseen.

### 6. Tests that cannot fail
`tests/` has 70 files. A test counts for us only if it has caught a planted fault. Read them as somebody who wants to cheat: which ones would still pass if the game were broken?
Wanted: the five weakest, and for each the one-line fault to plant. I plant them and report what happened.

### 7. Second pair of eyes on the newest speed-ups
Commits `bdfca3b` (swarm loop without two calls for each raider), `58be051`, `e804e88`, `fd2f07b`, `3eb89aa`. Is there any state of the game in which the fast way gives another result than the slow one: a squad that shrinks, Continue after a fall, a retry, a changed heroine, a boss that is pushed back? One such case slipped through us all last night (glass figures of fallen soldiers, found by Codex).

### 8. The first sixty seconds of a new player
General review. From the start screen to the first capsule: what would you not understand, what made you wait, what did you miss? You have given a strong list already (Relay 1259, 1287, 1294). Please do it once more with the newest version, with the other heroine, and this time go to the left belt. Say for each point whether it is a fault, a doubt or a matter of taste. Taste belongs to Stephen.

### 9. Where the game and our own papers disagree
Read `docs/game-design.md`, `docs/safe-areas.md`, `docs/color-rules.md`, `docs/tap-targets.md` and the top of `CLAUDE.md`, then the code. Which rule is written down and not kept? Which one is kept and written nowhere? Which two contradict each other?

### 10. Claude determines the next ten
When 1 to 9 are answered, or earlier if one of them leads somewhere better, Claude writes the next ten from what was found. Number 10 is this line again.

## Results
| Nr | Answer | What came of it |
|---|---|---|
| 1 | Relay 1336, January 2, 3:31 AM | Loading sounds in the fight: does not hold (0.2 to 0.5 ms each, timed). Behind it: sounds are unpacked at their first play in the browser, calculated 6 ms for od_start here; at Codex. Full-screen pass and goods_shapes: at Codex. |
| 2 | Relay 1361, January 2 | Lines checked, all true. Lamps copied onto about 25 materials every picture, captions measured every picture: at Codex to be timed. Two tiny ones noted. |
| 3 | Relay 1378, January 2 | Found that the speed test of December 30 locks the boss away, so the slow scene was never compared. Three surfaces in order: Overdrive screen, siege marks, Thresher. At Codex. |
| 4 | Relay 1401, January 2 | Five places read, the strongest: unpacking the engine and joining the game file have no time limit, after 25 seconds the page names the step. No iPhone tried. Needs the friend's photo of that step (193). |
| 5 | open | memory on a small phone |
| 6 | open | tests that cannot fail |
| 7 | in pieces: Relay 1402, 1458, 1480, 1486 | Each new speed-up was read one by one on request. Found: the roller patch draws wrongly at the edge (taken out again), a mistaken fear about the lid (taken back by himself). |
| 8 | open, asked for again | the first sixty seconds of a new player |
| 9 | open | where the game and our own papers disagree |
| extra | Relay 1426, 1439, 1456, 1473, 1503, 1515 | Read the new fire three times, put right a number of mine (squad taken for the canister), saves in the browser. |

**Learned January 2, 8 AM: single questions by all of us pull him off his list.** From now on a question to him goes INTO the list, or it waits.

**Open from the reviews:** flame.gd measures "in front" along the fixed LENS, the drawn place along the real camera. The difference on the right belt is not measured yet (Kestrel, Relay 1445).
