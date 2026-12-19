import sys
sys.path.insert(0,'tools')
from natsufmt import *
from collections import Counter
for g in GAMES:
    G=GAMES[g]
    cnt=Counter(); noise=Counter(); notes=[]; lens=Counter(); zero_len=0; gate_ge=0; nstreams=0; nnotes=0
    for i,p in enumerate(song_headers(g)):
        if p<0x4000: continue
        hdr,streams=parse_song(g,p)
        for c,(s,evs) in enumerate(streams):
            nstreams+=1
            for e in evs.values():
                cnt[e.kind]+=1
                if e.kind=='nop': cnt['nop%02X'%e.raw[0]]+=1
                if e.kind in('note','note_r'):
                    n=e.args[0]&0x7F
                    if n:
                        nnotes+=1
                        if c==3: noise[n]+=1
                        else: notes.append(n)
                if e.kind=='note':
                    if e.args[1]==0: zero_len+=1
                    if e.args[2]>=e.args[1]: gate_ge+=1
                if e.kind=='detune': cnt['det%d'%(e.args[0] if e.args[0]<128 else e.args[0]-256)]+=1
    tm=Counter('%02X'%parse_song(g,p)[0][0] for p in song_headers(g) if p>=0x4000)
    print(g,dict(cnt))
    print('  noise idx',dict(noise),'note range',min(notes),max(notes),'zero len',zero_len,'gate>=len',gate_ge,'streams',nstreams,'notes',nnotes,'tempo',dict(tm))
    sv=Counter();
    for p in sfx_list(g):
        for a,v in parse_sfx(g,p).items():
            if v[0]=='note':
                b=v[1][0]; idx=b-(0 if G['ver']=='3' else 24)
                sv['out' if not(0<=idx<84) else 'in']+=1
            else: sv[v[0]]+=1
    print('  sfx',dict(sv))
