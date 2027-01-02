# nyxfilm.sh today|A|B NAME : Nyx on the real bridge -> /dev/shm/shots/nyx_<which>
S=/tmp/claude-0/s/083671405296/scratchpad; P=/home/user/project-vega; N=/dev/shm/kit/Nyx_$1; exec 9> /dev/shm/nyxfilm_$1.lock; flock -n 9 || { echo "ALREADY RUNNING"; exit 1; }; rm -rf $N; cp -r /dev/shm/kit/PodLook $N
[ -d $N/.godot/imported ] || { echo "NOT IMPORTED: run kit/setup.sh first"; exit 1; }
cp $P/src/*.gd $N/src/; cp $P/tools/bridge3d/*.gd $P/tools/bridge3d/*.gdshader $P/tools/bridge3d/*.gdshaderinc $P/tools/bridge3d/*.json $N/stage/; cp $S/dc/nyxstand.gd $N/tests/nyxstand.gd
sed -i 's/^static var nyx_sharp:=.*/static var nyx_sharp:=true/' $N/stage/film.gd; [ $1 = today ] || python3 $S/dc/nyx_patch.py $N $1 $2 || exit 1
G=$S/godot/Godot_v4.7.2-stable_linux.x86_64; export XDG_DATA_HOME=/dev/shm/hn$1 XDG_CONFIG_HOME=/dev/shm/hn$1 XDG_CACHE_HOME=/dev/shm/hn$1; rm -rf /dev/shm/shots/nyx_$1
for c in film bridge; do timeout 60 $G --headless --path $N --check-only -s stage/$c.gd 2>&1 | grep -m2 "Parse Error" && { echo "DOES NOT PARSE: $c"; exit 1; }; done
OUT=/dev/shm/shots/nyx_$1 timeout -s KILL 300 xvfb-run -a -s "-screen 0 800x1300x24" $G --path $N --audio-driver Dummy --fixed-fps 60 --resolution 720x1280 -s tests/nyxstand.gd 2>&1 | grep "^done\|^PICK\|^SHOT\|SCRIPT\|SHADER\|ERROR\|at: .*res:" | head -90; echo end
