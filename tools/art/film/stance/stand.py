# Every drawing of the falls stands on the same line of the road (the look check found them 3 to 8 pixels up and down, January 1).
# Run after fall.py, nyx.py fall and slice.py. Nothing is drawn: each finished drawing is only laid down where the road is.
import json
P='/home/user/project-vega/tools/bridge3d/'
for who,last,line in (('vega',9,1.0),('nyx',11,3.0)): # Vega's last three drawings lie on the road and stretch toward us
    f=P+who+'_fall.json'; d=json.load(open(f))
    for i,c in enumerate(d['fall'][:last]): c[5]=round(line-c[3],1)
    json.dump(d,open(f,'w')); print(who,[round(c[5]+c[3],1) for c in d['fall']])
