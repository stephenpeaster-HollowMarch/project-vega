# the same flamethrower fight with the code that is live (commit $1) and with today's, new fire switched off: every picture must be the same
S=/tmp/claude-0/s/083671405296/scratchpad; P=/home/user/project-vega; G=$S/godot/Godot_v4.7.2-stable_linux.x86_64; cd /dev/shm/kit
for w in live now; do N=/dev/shm/kit/Cmp; rm -rf $N; cp -r PodLook $N; rm -rf /dev/shm/src_$w; mkdir -p /dev/shm/src_$w
if [ $w = live ]; then git -C $P archive $1 src tools/bridge3d | tar -x -C /dev/shm/src_$w; else git -C $P archive HEAD src tools/bridge3d | tar -x -C /dev/shm/src_$w; fi
cp /dev/shm/src_$w/src/*.gd $N/src/; cp /dev/shm/src_$w/tools/bridge3d/*.gd /dev/shm/src_$w/tools/bridge3d/*.gdshader /dev/shm/src_$w/tools/bridge3d/*.gdshaderinc $N/stage/; cp $S/dc/firelook.gd $N/tests/
grep -q 'var why' $N/stage/jet.gd || sed -i 's/^  if i%2==0 and i>=22 and g.battlefield.jet.shut>0.*$//' $N/tests/firelook.gd
export XDG_DATA_HOME=/dev/shm/hcmp XDG_CONFIG_HOME=/dev/shm/hcmp XDG_CACHE_HOME=/dev/shm/hcmp; rm -rf /dev/shm/shots/cmp_$w
FLOWS=0 OUT=/dev/shm/shots/cmp_$w timeout -s KILL 420 xvfb-run -a -s "-screen 0 800x1300x24" $G --path $N --audio-driver Dummy --fixed-fps 60 --resolution 720x1280 -s tests/firelook.gd 2>&1 | grep "^done\|SCRIPT\|ERROR" | head -6; done; rm -rf /dev/shm/kit/Cmp; echo end
