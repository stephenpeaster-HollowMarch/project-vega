# The payout after a boss: what Vampire Survivors does, and what we take from it

Stephen, December 30 (queue 104): "I still feel this aspect of the game doesn't feel exciting enough."

## What is known about their chest (read December 30)
- Everything pauses, lights swirl in and out of the chest, possible prizes race past, a gold counter ticks up below, then one, three or five things come out (TheXboxHub).
- One jingle for finding it, then another one for each size: A, B, C (wiki).
- Five things are rare: at one early boss 3 percent, three things 10 percent. Luck raises it. The first chests follow a fixed order, 1-1-3-1-1-5 in the wiki, so a new player sees a big one early.
- One and three can be skipped after the first six chests, five only later (wiki).
- The maker says his years with gambling software shaped only the chest, not the rest of the game (Game Developer, retelling an interview).
- What gets old: the long version, seen a hundred times (a player on Steam).
- Not found in writing: exact seconds, and whether the music gives the size away early. Muse is looking at footage.

## Ours today (src/jackpot.gd)
Counter 2.0 s, shaking 1.0 s, burst 1.35 s, coins fly 1.65 s. About 6 s, one peak.
1. Nothing is hidden: rank and score are readable before the burst, so the burst tells nothing new.
2. One peak and it is over. No "is there more?".
3. The burst sounds the same for every rank, only louder or softer.
4. It pays a number. Nothing to look at and be glad about.

## REJECTED December 30 (his words in the queue, 104): the score that cracks in steps
He wants a real chest, close to Vampire Survivors.

### The rejected proposal
1. The score races up as today, but the rank stays hidden.
2. The golden score cracks open once: a first wave of coins, bronze light, first tune. For a C that is the end.
3. Silence, it shakes again. Second crack: silver light, the tune climbs, twice the coins (B).
4. Third crack: gold light, full tune (A). Fourth: the whole bridge in gold (S), the rank slams down last.
5. Now and then something is inside: later the special soldiers (queue 96).
Rules: the amount still follows the rank, luck only decides what is inside. A tap jumps to the result. Nothing red. No real money.
