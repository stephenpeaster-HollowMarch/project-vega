# ingame.sh <mode...>
S=/tmp/claude-0/s/083671405296/scratchpad; P=/home/user/project-vega; cd $S/kit; rm -rf Vis3/src; cp -r $P/src Vis3/src; cp $P/tools/bridge3d/{siege,bridge,sword,film,heavies,chest,thrown,wreck}.gd $P/tools/bridge3d/crowd_body.gdshaderinc $P/tools/bridge3d/{thrown,sword}.gdshader Vis3/stage/; cp $S/a3/{moves,ingame}.gd Vis3/tests/; [ "$1" = old ] || sed -i 's/return Vector2(0,.29) if keen/return Vector2(0,.10) if keen/' Vis3/src/battle.gd
export STILL=1 OUT=$S/shots/out XDG_DATA_HOME=$S/h3 XDG_CONFIG_HOME=$S/h3 XDG_CACHE_HOME=$S/h3; G=$S/godot/Godot_v4.7.2-stable_linux.x86_64
timeout 90 $G --headless --path Vis3 --import 2>&1 | grep "SCRIPT"
for m in "$@"; do rm -rf $S/shots/outm3_$m; (timeout -s KILL 600 xvfb-run -a -s "-screen 0 700x1100x24" $G --path Vis3 --audio-driver Dummy --fixed-fps 60 --resolution 540x960 -s tests/ingame.gd -- $m 2>&1 | grep --line-buffered "^sweep\|^done\|SCRIPT\|SHADER\|at: .*res:\|Parse" | head -20) & done; wait; echo end
