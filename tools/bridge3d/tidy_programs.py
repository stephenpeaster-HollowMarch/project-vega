"""Keeps programs.bin in the order in which a fight needs its graphics programs.
Every build plays only a few scenes again and used to ADD what was new at the end: a changed shader waited behind 600 others although
the soldiers need it in the first seconds, and its dead predecessor stayed for ever (619 in the list, 420 needed, January 2).
Now a new program takes the place and the moment of the one it replaces. What has no predecessor stays at the end.
  tidy_programs.py <before> <after> [--write]      --prove: on two made-up lists
"""
import sys,json,gzip
def load(p): return json.loads(gzip.open(p).read())
def whole(d): L=d['lines']; return ['\n'.join(L[i] for i in t) for t in d['texts']]
def near(a,b): return len(a&b)/max(1,len(a|b))
def tidy(old,new):
    To,Tn=whole(old),whole(new); key=lambda T,p:(T[p[0]],T[p[1]]); had={key(To,p) for p in old['list']}; out=list(new['list']); fresh=[p for p in out if key(Tn,p) not in had]; rest=[p for p in out if key(Tn,p) in had]
    lines={}; L=lambda t:lines.setdefault(t,frozenset(t.split('\n'))); taken=set(); swaps=0; at_end=[]
    for p in fresh:
        v,f=key(Tn,p); best=(.80,None)
        for i,q in enumerate(rest):
            if i in taken or q in fresh: continue
            a,b=key(Tn,q); s=min(near(L(v),L(a)),near(L(f),L(b)))
            if s>best[0]: best=(s,i)
        if best[1] is None: at_end.append(p); continue
        taken.add(best[1]); q=rest[best[1]]; p=list(p); p[4]=q[4] or p[4]; rest[best[1]]=p; swaps+=1
    rest+=at_end; new=dict(new); used=sorted({i for p in rest for i in p[:2]}); no={t:n for n,t in enumerate(used)}
    new['texts']=[new['texts'][i] for i in used]; new['list']=[[no[p[0]],no[p[1]]]+list(p[2:]) for p in rest]; return new,swaps,len(at_end)
def prove():
    T=lambda *t:{'lines':sorted({l for x in t for l in x.split('\n')}),'t':t}
    def make(progs):
        ls=sorted({l for v,f,_ in progs for l in (v+'\n'+f).split('\n')}); tx=[]; li=[]
        for v,f,k in progs:
            for x in (v,f): tx.append([ls.index(l) for l in x.split('\n')])
            li.append([len(tx)-2,len(tx)-1,[],None,k])
        return {'lines':ls,'texts':tx,'list':li}
    body=lambda n:'\n'.join('%s line %d'%(n,i) for i in range(40)); sol,sky,sea=body('soldier'),body('sky'),body('sea'); a=make([(sky,sky,1),(sol,sol,2),(sea,sea,0)]); sol2=sol.replace('soldier line 7','soldier line seven'); b=make([(sky,sky,1),(sol,sol,2),(sea,sea,0),(sol2,sol2,0),(body('new'),body('new'),0)])
    c,s,e=tidy(a,b); t=whole(c); order=[t[p[1]].split(' ')[0] for p in c['list']]; kinds=[p[4] for p in c['list']]
    assert order==['sky','soldier','sea','new'] and 'seven' in t[c['list'][1][1]] and kinds==[1,2,0,0] and s==1 and e==1,(order,kinds,s,e)
    same=tidy(a,a)[0]; t=whole(same); assert [set(t[p[1]].split('\n')) for p in same['list']]==[set(x.split('\n')) for x in (sky,sol,sea)]; print('proved: the changed soldier keeps his place and his moment, the old one is gone, the new one waits at the end')
if __name__=='__main__':
    if '--prove' in sys.argv: prove(); sys.exit()
    o,n=load(sys.argv[1]),load(sys.argv[2]); r,s,e=tidy(o,n); print('programs',len(n['list']),'->',len(r['list']),'replaced in place',s,'new at the end',e)
    if '--write' in sys.argv: open(sys.argv[2],'wb').write(gzip.compress(json.dumps(r,separators=(',',':')).encode(),9))
