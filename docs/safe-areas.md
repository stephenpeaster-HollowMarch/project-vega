# Where she is told to run

Stephen, December 31: "Can you create some sort of rule to check the logical safe
area for any attack that we add or tweak to make sure that where the character is told
to move to safety is visually and logically consistent with reality?" And: "You should
never dodge forward into it. You should always be dodging back to get away from it."

## The rule, for every attack, old, new or changed
Ask where the blow comes from, then stand in the green spot and look at him.

1. **The blow does not reach it.** Not on paper and not in the picture: the drawn beam,
   blade, flame or shadow ends before the green begins.
2. **Never toward him.** Out of a laser, a sweep, a flame or a charge she goes back
   or to the side. Forward is only right when something falls from above.
3. **No danger behind her, seen from him.** If red lies behind the green, the beam has
   to pass through the green to get there. Then she stands in it.
4. **She gets there in time,** walking, while the warning runs.
5. **The red shape is the shape of the blow.** A lane for a charge, a strip for a sweep,
   a circle for what falls.

## The check
- `src/attack_cycle.gd`, FROM: every attack says where it comes from. Without an entry
  the check fails, so no new attack slips through.
- `tests/shelter.gd`: rules 1 to 4 for every attack the game plays today, from
  504 places and dice each. `OLD_WAY=1` switches the fix of December 31 off, then the
  check has to find the laser and the sweep.
- `tests/haven.gd`: the same against the green that is really drawn in the 3D game.
- Both run with the full checks before every update. Rule 5 and the drawn effect are
  looked at by eye, in a picture at the moment of the blow, before it goes live.
