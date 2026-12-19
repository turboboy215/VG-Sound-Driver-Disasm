import sys
sys.path.insert(0,'tools')
from natsufmt import *
for g in GAMES:
    G=GAMES[g]; rom=rom_of(g); bank=G['data_bank']
    cov={}
    hdrs=song_headers(g)
    for i,p in enumerate(hdrs):
        if p<0x4000: continue
        for k in range(9): cov[p+k]=('h',i)
        hdr,streams=parse_song(g,p)
        kinds={}
        for c,(s,evs) in enumerate(streams):
            for a,e in evs.items():
                for k in range(len(e.raw)): 
                    if (a+k) in cov and cov[a+k][1]!=i: print(g,'shared',hex(a+k),cov[a+k],i)
                    cov[a+k]=('s',i)
                kinds[e.kind]=kinds.get(e.kind,0)+1
        print(g,i,'%04X'%p,'tma %02X'%hdr[0],['%04X'%s for s,_ in streams],kinds)
    lo=min(cov);hi=max(cov)
    gaps=[];a=lo
    while a<=hi:
        if a not in cov:
            s=a
            while a not in cov: a+=1
            gaps.append((s,a))
        a+=1
    print(g,'data %04X-%04X'%(lo,hi),'gaps',['%04X-%04X'%x for x in gaps])
    # sfx
    sc={}
    for i,p in enumerate(sfx_list(g)):
        for a,v in parse_sfx(g,p).items():
            for k in range(len(v[1])): sc[a+k]=i
    lo=min(sc);hi=max(sc); gaps=[a for a in range(lo,hi+1) if a not in sc]
    print(g,'sfx %04X-%04X'%(lo,hi),'gaps',len(gaps), gaps[:5])

def gapbytes(g):
    G=GAMES[g]; rom=rom_of(g); bank=G['data_bank']
    cov=set()
    for i,p in enumerate(song_headers(g)):
        if p<0x4000: continue
        cov.update(range(p,p+9))
        hdr,streams=parse_song(g,p)
        for s,evs in streams:
            for a,e in evs.items(): cov.update(range(a,a+len(e.raw)))
    lo,hi=min(cov),max(cov);a=lo;out=[]
    while a<=hi:
        if a not in cov:
            s=a
            while a not in cov:a+=1
            out.append('%04X:%s'%(s,' '.join('%02X'%rom.rd(bank,x) for x in range(s,a))))
        a+=1
    print(g,out)
for g in GAMES: gapbytes(g)
