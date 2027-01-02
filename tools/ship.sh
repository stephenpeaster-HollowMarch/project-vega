# Stage, compress, export, split and play the build. Prints the web folder.
bash /tmp/claude-0/s/083671405296/scratchpad/tidy.sh
S=/tmp/claude-0/s/083671405296/scratchpad; cd /home/user/project-vega; export  TEXTURE_MODE=4 PATH=$S/bin:$PATH XDG_DATA_HOME=$S/h3 XDG_CONFIG_HOME=$S/h3 XDG_CACHE_HOME=$S/h3
X=$(bash tools/bridge3d/prepare.sh | tail -1); W=$S/web$(date +%s); mkdir $W
timeout 100 godot --headless --path "$X" --import >/dev/null 2>&1 </dev/null; bash tools/bridge3d/compress.sh $X; rm -rf $X/.godot/imported
timeout 220 godot --headless --path "$X" --import 2>&1 </dev/null | grep 'SCRIPT\|SHADER'; L=$(cat $S/livedir); python3 tools/bridge3d/keep_imports.py $PWD/$(realpath --relative-to=$PWD $X) $L; timeout 80 godot --headless --path "$X" --export-release Web 2>&1 </dev/null | grep -i 'error' | head -3
O=$X/build/web; cp $O/index.js $O/index.html $W/
for f in tools/bridge3d/films/film_*.bin; do cp $f $W/$(basename $f .bin).mp4; done; cp $S/web2/engine*.bin $S/web2/*.png $S/web2/*.worklet.js $W/; cmp <(cat $W/engine0.bin $W/engine1.bin) $O/index.wasm && echo engine same; cmp $W/index.js $S/web2/index.js && echo js same
for f in music/*.ogg; do cp $f $W/music_$(basename $f .ogg).bin; done; cp tools/bridge3d/programs.bin $W/; python3 tools/bridge3d/split_pack.py $O $W; python3 tools/bridge3d/artifact_page.py $W/index.html
python3 tools/bridge3d/keep_imports.py note $X $W
rm -f $W/engine0.bin $W/engine1.bin; Z=$(du -sb $W | cut -f1); echo "size $Z of 268435456"; [ $Z -gt 258000000 ] && echo "SIZE: TOO NEAR THE LIMIT"; mkdir -p $S/shots/b6; cd $S; NODE_PATH=$(npm root -g) timeout 100 node notes_test.cjs $W $S/shots/b6 | cut -c1-1200 | tee $S/out_notes; grep -qE "Note from the game: build (January|February|March|April|May|June|July|August|September|October|November|December) " $S/out_notes && echo "LABEL ok" || echo "LABEL MISSING: the note does not say which build"; echo $W > $S/webdir; ls $W | tr '\n' ' '; echo $W
