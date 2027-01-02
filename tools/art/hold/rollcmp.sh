S=/tmp/claude-0/s/083671405296/scratchpad; P=/home/user/project-vega; G=$S/godot/Godot_v4.7.2-stable_linux.x86_64
while pgrep -f "bash .*firelook2.sh" >/dev/null; do sleep 1; done
for w in old new; do N=/dev/shm/kit/PodLook; cp $S/dc/rollcmp.gd $N/tests/; cp $P/src/*.gd $N/src/; cp $P/tools/bridge3d/*.gd $P/tools/bridge3d/*.gdshader $P/tools/bridge3d/*.gdshaderinc $N/stage/
[ $w = new ] && { git -C $P show origin/codex/roller-bounds:tools/bridge3d/thresher.gd > $N/stage/thresher.gd; python3 - $N/stage/bridge.gd <<'PY'
import sys
p=sys.argv[1]; s=open(p).read(); a="lift-5.0*(1-(rise if not road else smoothstep(.95,1.4,age))))\n"; assert s.count(a)==1; open(p,'w').write(s.replace(a,a[:-2]+",cam)\n"))
PY
}
export OUT=/dev/shm/shots/roll_$w XDG_DATA_HOME=/dev/shm/hroll XDG_CONFIG_HOME=/dev/shm/hroll XDG_CACHE_HOME=/dev/shm/hroll; rm -rf $OUT
timeout -s KILL 400 xvfb-run -a -s "-screen 0 800x1300x24" $G --path $N --audio-driver Dummy --fixed-fps 60 --resolution 540x960 -s tests/rollcmp.gd 2>&1 | grep "^done\|SCRIPT\|ERROR\|at: .*res:" | head -6; done; echo end
