# Voices

One fixed voice per character, so every new line sounds like the same person.
Made with RFab text to speech (`text_to_speech`). Always send the same voice id
and start the direction with the same character sentence, then add the mood.

| Character | Voice id | Character sentence | State |
|---|---|---|---|
| Vega | **gem-zephyr** | Young adult anime action heroine, confident and cheeky, bright, loud, quick | chosen by Stephen 2026-12-29 |
| Dreadnought | **gem-algenib** | Extremely deep, gravelly, dark robotic villain; then lowered and roughened with `tools/audio/robot_voice.py` | in the approved phase 2 preview, 2026-12-29 |
| Nyx | **gem-pulcherrima** | Adult anime cyberpunk heroine, mischievous troublemaker, playful, fast, electric energy, laughing at danger | chosen by Stephen 2026-12-29 |
| Arcade announcer | **gem-alnilam** | Announcer of a giant crossover fighting game tournament in a packed arena. Deep, powerful baritone from the chest, crisp and clean, heroic, every word punched out, vowels held long and proud; then `tools/audio/announcer.py <in> <out> 3.5` | chosen by Stephen 2026-12-31, "C: Commanding" (before: gem-algenib) |

There are no win lines after a boss and no "Woohoo" at the coins (Stephen, December 29).

Vega's lines so far: cheer_vega "Yes!", vega_ready
"Overdrive, ready!".

vega_pick "Ha-ha! Let's do this!" (cheeky, high laugh) and nyx_pick "This will be too easy!" on the select
screen, both his words.

vega_back "Yes! Let's do it!" (his words), vega_nofair "Hmph! No fair!".

Nyx's lines so far: nyx_back "Ha! Round two, baby!", nyx_nofair "Tch! No fair!", nyx_ready "Black hole, ready!",
cheer_nyx "Yes!".
nyx.ogg is her gun, not a voice.

Announcer lines so far: a_continue "Continue?", a_9 to a_0, a_over "Game over!", a_broke "Not enough coins!",
p_barricade "Barricade!", p_spread "Spread shot!", p_orbital "Orbital strike!", p_armor "Ally armor!", p_breaker "Boss breaker!",
p_reinforce "Reinforcement!", p_overcharge "Overcharge!", p_traps "Fewer traps!" (Stephen, January 1, 204: he names each power-up at its gate;
one take with tools/audio/announcer_names.py).

Dreadnought: dread_over "This isn't over."
