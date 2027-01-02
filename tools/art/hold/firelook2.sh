# firelook.sh: the canister in three ways -> /dev/shm/shots/pod0..2
S=/tmp/claude-0/s/083671405296/scratchpad; P=/home/user/project-vega; cd /dev/shm/kit; N=Fire$WHICH; exec 9> /dev/shm/firelook_$WHICH.lock; flock -n 9 || { echo ALREADY RUNNING; exit 1; }; rm -rf /dev/shm/shots/fire$WHICH; rm -rf $N; cp -r PodLook $N; [ -d $N ] || cp -r VegaRun $N
cp $P/src/*.gd $N/src/; cp $P/tools/bridge3d/*.gd $P/tools/bridge3d/*.gdshader $P/tools/bridge3d/*.gdshaderinc $N/stage/; cp $S/dc/firelook.gd $N/tests/; G=$S/godot/Godot_v4.7.2-stable_linux.x86_64
export XDG_DATA_HOME=/dev/shm/h6vr XDG_CONFIG_HOME=/dev/shm/h6vr XDG_CACHE_HOME=/dev/shm/h6vr

for a in ${WHICH:-0 1}; do FLOWS=$a OUT=/dev/shm/shots/fire$a timeout -s KILL 200 xvfb-run -a -s "-screen 0 800x1300x24" $G --path $N --audio-driver Dummy --fixed-fps 60 --resolution 720x1280 -s tests/firelook.gd 2>&1 | grep "^WHY\|^done\|SCRIPT\|SHADER\|ERROR\|at: .*res:" | head -90; done; echo end
