# wmirror.py FROM TO: her run to the right becomes the set for both ways (left is the mirror of right, as today)
import json,sys
from PIL import Image,ImageOps
S='/tmp/claude-0/s/083671405296/scratchpad/stride3/'; src,dst=sys.argv[1:3]
t=json.load(open(S+src+'/told.json')); L=[]
for k in range(16):
    im=Image.open(S+src+'/right_%02d.png'%k); im.save(S+dst+'/right_%02d.png'%k); ImageOps.mirror(im).save(S+dst+'/left_%02d.png'%k); m=json.loads(json.dumps(t['right'][k]))
    for q in ('floor','head','tip'): m[q][0]=900-m[q][0]
    L.append(m)
json.dump({'right':t['right'],'left':L},open(S+dst+'/told.json','w'))
