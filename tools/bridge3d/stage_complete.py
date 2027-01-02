#!/usr/bin/env python3
"""Is everything in the build that the stage asks for? The list in prepare.sh is kept by hand. On January 2 the new shader of the see-through soldiers was missing there:
every test passed (they copy all files), and in the browser the whole 3D stage did not load and the old flat game was shown. stage_complete.py <staged project> | --prove"""
import os, re, sys, tempfile
def missing(out):
    bad = []
    for d, _, files in os.walk(out):
        if '/.godot' in d: continue
        for f in files:
            if not f.endswith(('.gd', '.gdshader', '.gdshaderinc')): continue
            text = '\n'.join(l.split('#')[0] if f.endswith('.gd') and not re.search(r'["\'][^"\']*#', l) else l for l in open(os.path.join(d, f), encoding='utf8').read().split('\n'))
            need = re.findall(r'preload\(\s*"(res://[^"%]+)"\s*\)', text)
            if not f.endswith('.gd'): need += ['res://' + os.path.relpath(os.path.join(d, n), out) if not n.startswith('res://') else n for n in re.findall(r'#include\s+"([^"]+)"', text)]
            bad += ['%s asks for %s' % (os.path.relpath(os.path.join(d, f), out), n) for n in need if not os.path.exists(os.path.join(out, n[6:]))]
    return sorted(set(bad))
if __name__ == '__main__':
    if sys.argv[1:] == ['--prove']:
        t = tempfile.mkdtemp(); os.mkdir(t + '/stage'); put = lambda n, s: open(t + '/stage/' + n, 'w').write(s)
        put('a.gd', 'var x=preload("res://stage/there.gdshader")\n# preload("res://stage/only_a_comment.png")\n'); put('there.gdshader', '#include "light.gdshaderinc"\n'); put('light.gdshaderinc', '')
        ok = missing(t) == []; os.remove(t + '/stage/there.gdshader'); one = len(missing(t)) == 1
        put('there.gdshader', '#include "light.gdshaderinc"\n'); os.remove(t + '/stage/light.gdshaderinc'); two = len(missing(t)) == 1
        sys.exit(print('a complete stage passes, a missing shader and a missing include are found') if ok and one and two else 'THE CHECK FAILS: %s %s %s' % (ok, one, two))
    bad = missing(sys.argv[1]); print('\n'.join('MISSING IN THE BUILD: ' + b for b in bad) or 'stage complete', file=sys.stderr); sys.exit(bool(bad))
