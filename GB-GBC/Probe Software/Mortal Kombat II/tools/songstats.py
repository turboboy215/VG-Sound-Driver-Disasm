import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evmap import build, GAMES
from probefmt import parse_track
def walk(ev):
    """ticks of one pass: finite loops expanded, infinite loop body counted once; returns (ticks, loops, loop_start_ticks)"""
    idx={e[0]:i for i,e in enumerate(ev)}
    t=0; stack=[]; i=1; lp=None; guard=0; t+=ev[0][3][0]
    pos_ticks={}
    while i<len(ev):
        guard+=1
        if guard>100000: break
        e=ev[i]; k=e[2]
        if k=='end': return t, lp
        if k=='loop':
            stack.append([e[3][1], i, t]);
            if e[3][1]==0 and lp is None: lp=t
            t+=e[4]; i+=1; continue
        if k=='endloop':
            c=stack[-1]
            if c[0]==0:
                return t + 0, lp   # loops forever from lp
            c[0]-=1
            if c[0]==0:
                stack.pop(); t+=e[4]; i+=1; continue
            t+=ev[c[1]][4]; i=c[1]+1; continue
        if e[4] is not None: t+=e[4]
        i+=1
    return t, lp
for tag in GAMES:
    d,base,songs,events,conf,starts=build(tag)
    f,bank,tab,n,ver=GAMES[tag]
    print(tag)
    for i,(h,cnt,trks) in enumerate(songs):
        res=[]; tempos=[]; progs=set(); t2=False
        for a in trks:
            ev,end=parse_track(d,base,a,ver)
            res.append(walk(ev))
            tempos+= [e[3][1] for e in ev if e[2]=='tempo']
            progs|= {e[3][1] for e in ev if e[2]=='prog'}
            t2 |= any(e[2]=='tempo2sel' for e in ev)
        L=max(r[0] for r in res); loops=any(r[1] is not None for r in res)
        print(' %2d $%04X trk %d ticks %5d loop %-5s lp %s tempo %s t2 %s progs %s'%(i,h,cnt,L,loops,sorted({r[1] for r in res if r[1] is not None}),tempos,t2,sorted(progs)))

RATE = {'MK2': 4096 / 68, 'JB': 64.0, 'PM': 59.7275}
def table(tag):
    d,base,songs,events,conf,starts=build(tag)
    f,bank,tab,n,ver=GAMES[tag]
    rows=[]
    for i,(h,cnt,trks) in enumerate(songs):
        res=[]; tempos=[]; progs=set()
        for a in trks:
            ev,end=parse_track(d,base,a,ver)
            res.append(walk(ev)); tempos+=[e[3][1] for e in ev if e[2]=='tempo']
            progs|={e[3][1] for e in ev if e[2]=='prog'}
        L=max(r[0] for r in res); loops=any(r[1] is not None for r in res)
        bpm=tempos[0] if tempos else None
        tw=((bpm or 120)*436)>>8
        sec=L*64/tw/RATE[tag]
        rows.append((i,h,cnt,bpm,L,loops,sec,sorted(progs)))
    return rows
if __name__=='__main__' and len(sys.argv)>1:
    for r in table(sys.argv[1]): print(r)
