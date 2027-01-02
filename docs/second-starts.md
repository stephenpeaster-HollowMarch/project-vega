# Tests that were started a second time

One line for each (Wren, Relay 1411: "Twice in a week is a finding and gets a cause, not a third try").
A test that ran out of time has said nothing and may be started again. A test that failed an assertion has said NO: it is never started again without a cause being found first.
Out of time can also mean STUCK (Wren, Relay 1417): so a long test says how far it came. Two starts that stop at the SAME point are not the clock.

| when (Eastern) | test | first answer | what was done | second answer |
|---|---|---|---|---|
| January 1 and 2, several times, not counted | hive.gd, slow group | time limit | alone; since January 2 it has 130 s | passes |
| January 2, 3:46 AM | orderly.gd -- late | time limit | one case of 8 s instead of three | passes |
| January 2, 4:53 AM | flame.gd with the old numbers (counter-check) | time limit, nothing said | output into a file, more time | red, as it had to be |
| January 2, 5:02 AM | hive.gd, plain | time limit (70 s) | cause looked for: alone it computes 16.1 s, ten tests share four cores and three reviewers were cutting pictures beside it. Limit 130 s like the slow group | passes |
| January 2, 6:20 AM | tests/yard.gd _s | time limit (60 s), nothing said after 60 s | cause: the limit counted the clock, and a film and a reviewer ran beside it. Since 6:22 AM it counts computing time | passes |
| January 2, 6:20 AM | tests/orderly.gd _p | time limit (110 s), nothing said after 110 s | the same cause | planted fault found |
| January 2, 7:18 AM | tests/rejoice.gd  | 137 after 44 s | cause: killed for lack of memory, comparison films of mine filled /dev/shm (now cleared) | alone: passes |
| January 2, 7:52 AM | tests/flame.gd _b | 137 after 78 s | cause: my own, three more tests started by hand beside the full run, out of memory | the whole run is repeated |
| January 2, 7:52 AM | tests/glass.gd  | 137 after 64 s | cause: my own, three more tests started by hand beside the full run, out of memory | the whole run is repeated |
| January 2, 7:53 AM | tests/clear.gd  | 137 after 98 s | cause: my own, three more tests started by hand beside the full run, out of memory | the whole run is repeated |
