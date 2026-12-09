import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ROMDIR = os.environ.get('PROBE_ROMS', '.')
from probefmt import parse_track
GAMES={'JB':(os.path.join(ROMDIR, 'Jelly Boy (U).gb'),2,0x7EE6,39,'jb'),'PM':(os.path.join(ROMDIR, 'Pagemaster, The (E) [S][!].gb'),10,0x7F76,37,'jb'),'MK2':(os.path.join(ROMDIR, 'Mortal Kombat II (U) [!].gb'),15,0x5E1D,29,'mk2')}
def build(tag):
    f,bank,tab,n,ver=GAMES[tag]
    d=open(f,'rb').read(); base=bank*0x4000-0x4000
    songs=[];events={};conf=[];starts={}
    for i in range(n):
        h=d[base+tab+2*i]|d[base+tab+2*i+1]<<8
        cnt=d[base+h]; trks=[]
        for t in range(cnt):
            off=d[base+h+1+2*t]|d[base+h+2+2*t]<<8
            a=(h+off)&0xFFFF; trks.append(a)
            ev,end=parse_track(d,base,a,ver)
            starts.setdefault(a,[]).append((i,t))
            for e in ev:
                k=e[0]
                if k in events and events[k][:4]!=e[:4]:
                    if not (events[k][2]=='start' or e[2]=='start'): conf.append((k,events[k],e))
                    else: conf.append((k,events[k],e))
                if k not in events or events[k][2]=='start': events[k]=e
        songs.append((h,cnt,trks))
    return d,base,songs,events,conf,starts
if __name__=='__main__':
    for tag in GAMES:
        d,base,songs,events,conf,starts=build(tag)
        print(tag,'conflicts',len(conf))
        for c in conf[:10]: print('  %04X'%c[0],c[1][:4],c[2][:4])
        # noncanonical vlq
        nc=[(k,e) for k,e in events.items() if e[5]==2 and e[4]<0x80]
        print(' noncanonical deltas',len(nc), nc[:3])
        nc2=[(k,e) for k,e in events.items() if e[2] in('tempo','tempo2') and e[3][2]==2 and e[3][1]<0x80]
        print(' noncanon tempo',len(nc2))
        # loop targets: FA delta position = k+2
        shared=[a for a,v in starts.items() if len(v)>1 or any(a!=s[2][v2[1]] for v2 in v for s in [songs[v2[0]]])]
        mid=[a for a in starts if any(a>e0 and a<e0+e[1]+(e[5] or 0) for e0,e in events.items() if e[2]!='start')]
        print(' track starts inside another event:',['%04X'%a for a in mid][:10])
