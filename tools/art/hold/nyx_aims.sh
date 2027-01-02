# nyx_aims.sh NAME json-extra : Nyx's stand-in, standing in seven directions, running in the ones named
S=/tmp/claude-0/s/083671405296/scratchpad; mkdir -p $S/stride3/$1; rm -f $S/stride3/$1/*; cd $S/hold; O="$(python3 - "$2" <<'P'
import json,sys
d={"twist":0.9,"out":0.3,"back":-2.0,"over_bar":1.2,"hy":-0.05,"hx":0.12,"hz":0.165,"rise":0.30,"lean":-0.06,"stands":1,"apart":0.2,"pitch":0.2,"size":0.48,"slant":0.0,"follow":0.8,"run_aims":[-40,0,15,40],"run":{"lean":-0.05}}; d.update(json.loads(sys.argv[1] or '{}')); print(json.dumps(d))
P
)"; WHO=nyx O="$O" OUT=$S/stride3/$1 JOB=aims T=280 bash go.sh 2>&1 | tail -3 | cut -c1-300
