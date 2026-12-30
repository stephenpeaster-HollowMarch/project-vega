"""Read-only static review of the 4c464cf all_resources Web pack."""
from collections import Counter
from pathlib import Path
import re
import subprocess
import sys
from pck import entries_of

def source(name):
    return subprocess.check_output(['git','show','4c464cf:'+name],text=True)

paths = subprocess.check_output(['git','ls-tree','-r','--name-only','4c464cf','src','tools/bridge3d'],text=True)
code = '\n'.join(line.split('#')[0] for path in paths.splitlines() if path.endswith('.gd')
                 for line in source(path).splitlines() if not line.startswith(('const TRIM:', 'const GAPS:')))
sound = source('src/sound.gd')
assert 'load(DIR+"m_"+name+".ogg")' in sound
assert 'static var venom:=1' in source('tools/bridge3d/siege.gd')
assert not re.search(r'\.venom\s*=[^=]',code)
assert 'preload("res://stage/hive.png")' in source('tools/bridge3d/hive.gd')
# Dynamic sound names in sound.gd and arcade.gd.
dynamic = {'hall', *('step'+str(i) for i in range(1,9)), *('a_'+str(i) for i in range(10)),
           *('m_'+k for k in ('menu','battle','boss','overdrive','well')),
           *(h+'_'+k for h in ('nyx','vega') for k in ('back','nofair'))}
clips = {h+'_'+k for h in ('nyx','vega') for k in ('idle','rise','pant','sulk')}
shield = re.search(r'const SHIELDED:=\[(.*?)\]',source('tools/bridge3d/sword.gd'))[1]
clips.update('sword_'+k for k in re.findall(r'"(\w+)"',shield))
totals, counts = Counter(), Counter()
candidates = {}
for name,data in entries_of(sys.argv[1]).items():
    stem = Path(name).name.split('.')[0]
    kind = Path(name).suffix
    if kind not in ('.oggvorbisstr','.ogv','.ctex'): continue
    totals[kind]+=len(data)
    counts[kind]+=1
    status = 'reviewed'
    if kind=='.ogv':
        clips.remove(stem)
        status='arcade or shield'
    if kind=='.oggvorbisstr':
        # "overdrive" is also a track identifier and a feedback label.
        if stem not in dynamic and ('"'+stem+'"' not in code or stem=='overdrive'):
            candidates[stem]=len(data)
            status='no effect call found'
    if kind=='.ctex' and stem=='hive':
        status='fallback preload'
    print(kind, len(data), status, name, sep='\t')
assert not clips
assert set(candidates)=={'click','crunch','defeat','defeated','milestone','overdrive','pickup','stage_clear'}
print('effect candidates',sum(candidates.values()),file=sys.stderr)
print(counts,totals,file=sys.stderr)
