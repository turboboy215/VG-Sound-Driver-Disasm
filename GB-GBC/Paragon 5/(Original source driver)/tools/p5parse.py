#!/usr/bin/env python3
"""Paragon 5 / rv6502 GB sound system V1.1 data walker + channel-3 PCM extractor.

Usage: p5parse.py ROM --table ADDR --mode {compact,multibank} [--out DIR] [--dump]
"""
import argparse, os, struct, wave, json

MCMD = {0:('ENDOFFRAME',1),1:('PLAYINSTNOTE',2),2:('PLAYINST',1),3:('SETVOLUME',1),
        4:('VIBRATO_ON',1),5:('EFFECT_OFF',1),6:('SYNCFLAG',1),7:('ENDOFPATTERN',0),
        8:('GOTOORDER',2),9:('ENDOFSONG',0),10:('SETSPEED',1),11:('ENDOFFRAME1X',0),
        12:('ENDOFFRAME2X',0),13:('ENDOFFRAME3X',0),14:('ENDOFFRAME4X',0),
        15:('PITCHUP_ON',1),16:('PITCHDOWN_ON',1),17:('TRIPLENOTE_ON',2),18:('EXTRA',1)}
ICOMMON = {0:('FRAMEEND',1),1:('START',1),2:('END',0),3:('ENVELOPE',1),4:('STARTFREQ',2),
           5:('ENVELOPEVOL',1),6:('STARTENVVOLFREQ',3),7:('PANMID',0),8:('PANRIGHT',0),9:('PANLEFT',0)}
ISPEC = {0:{10:('PULSELEN',1),11:('SWEEP',1)},1:{10:('PULSELEN',1),11:('SWEEP',1)},
         2:{10:('WAVE',17),11:('LEN',1)},3:{10:('POLYLOAD',1),11:('LEN',1)}}

class ROM:
    def __init__(s, path): s.d = open(path,'rb').read()
    def off(s, bank, a): return a if a < 0x4000 else bank*0x4000 + (a-0x4000)
    def b(s, bank, a): return s.d[s.off(bank,a)]
    def w(s, bank, a): o=s.off(bank,a); return s.d[o]|s.d[o+1]<<8

def songs(rom, table, mode, maxsongs=64, bank=1):
    out=[]
    for i in range(maxsongs):
        if mode=='compact':
            ib, ip, ob, op = bank, rom.w(bank,table+i*4), bank, rom.w(bank,table+i*4+2)
        else:
            e=table+i*8
            ib, ip, ob, op = rom.w(0,e), rom.w(0,e+2), rom.w(0,e+4), rom.w(0,e+6)
        if not (0x4000<=ip<0x8000 and 0x4000<=op<0x8000) or ib>0x1FF or ob>0x1FF: break
        out.append(dict(index=i, inst_bank=ib, inst_table=ip, order_bank=ob, order_ptr=op))
    return out

def walk_song(rom, s, mode):
    """Walk order list & patterns; return instrument usage {(inst,chan): count} and order info."""
    used={}; orders=[]; ob=s['order_bank']; optr=s['order_ptr']; seen=set()
    idx=0
    while idx<256:
        e=optr+idx*4
        pptr=rom.w(ob,e); pbank=rom.w(ob,e+2) if mode=='multibank' else ob
        if not (0x4000<=pptr<0x8000): break
        orders.append((pptr,pbank))
        p=pptr; stop=False; jump=None
        for _ in range(20000):
            c=rom.b(pbank,p); p+=1
            if c not in MCMD: stop=True; break
            name,n=MCMD[c]; args=[rom.b(pbank,p+k) for k in range(n)]; p+=n
            if name=='PLAYINSTNOTE':
                ib=args[1]; used[(ib>>2, ib&3)]=used.get((ib>>2, ib&3),0)+1
            elif name=='PLAYINST':
                ib=args[0]; used[(ib>>2, ib&3)]=used.get((ib>>2, ib&3),0)+1
            elif name=='GOTOORDER':
                rel=args[0]|args[1]<<8
                if rel>=0x8000: rel-=0x10000
                jump=idx+1+rel//4
            elif name=='ENDOFSONG': stop=True; break
            elif name=='ENDOFPATTERN': break
        if stop: break
        if jump is not None:
            orders_loop=jump; s['loop_order']=jump
            if jump<=idx: break
            idx=jump; continue
        idx+=1
    s['orders']=orders
    return used

def decode_inst(rom, bank, ptr, chan, limit=4000):
    cmds=[]; p=ptr
    spec=dict(ICOMMON); spec.update(ISPEC[chan])
    for _ in range(limit):
        c=rom.b(bank,p); p+=1
        if c not in spec: cmds.append(('BAD',c)); break
        name,n=spec[c]
        args=[rom.b(bank,p+k) for k in range(n)]; p+=n
        cmds.append((name,args))
        if name=='END': break
    return cmds, p

def ch3_pcm(cmds):
    """Render the channel-3 instrument as a 4-bit sample stream at 32 samples/frame.
    Returns (samples, frames, waveloads, freqs, vols)."""
    frames=[]; cur=None; waveloads=0; freqs=set(); vols=set()
    for name,a in cmds:
        if name=='WAVE':
            waveloads+=1
            nib=[]
            for byte in a[1:]: nib += [byte>>4, byte&15]
            cur=nib
        elif name in('START',):
            freqs.add(('rel',a[0]))
        elif name=='STARTFREQ': freqs.add(a[0]|(a[1]&7)<<8)
        elif name=='STARTENVVOLFREQ': freqs.add(a[1]|(a[2]&7)<<8); vols.add(a[0])
        elif name in ('ENVELOPEVOL','ENVELOPE'): vols.add(a[0])
        elif name=='FRAMEEND':
            n=a[0] or 256
            frames.append((cur, n, frozenset(vols)))
    return frames, waveloads, freqs, vols

def write_wav(path, nibbles, rate):
    with wave.open(path,'wb') as wf:
        wf.setnchannels(1); wf.setsampwidth(1); wf.setframerate(rate)
        wf.writeframes(bytes((n*17) for n in nibbles))   # 0..15 -> 0..255 unsigned 8-bit

if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('rom'); ap.add_argument('--table',type=lambda x:int(x,0),required=True)
    ap.add_argument('--mode',choices=['compact','multibank'],required=True)
    ap.add_argument('--out'); ap.add_argument('--prefix',default='')
    ap.add_argument('--dump',action='store_true')
    a=ap.parse_args(); rom=ROM(a.rom)
    report=[]
    for s in songs(rom,a.table,a.mode):
        used=walk_song(rom,s,a.mode)
        print(f"Song {s['index']}: inst table {s['inst_bank']:02X}:{s['inst_table']:04X}  orders {s['order_bank']:02X}:{s['order_ptr']:04X}  ({len(s['orders'])} orders, loop->{s.get('loop_order')})")
        for (inst,ch),cnt in sorted(used.items()):
            ip=rom.w(s['inst_bank'], s['inst_table']+inst*2)
            cmds,end=decode_inst(rom,s['inst_bank'],ip,ch)
            nw=sum(1 for c in cmds if c[0]=='WAVE')
            fe=sum(1 for c in cmds if c[0]=='FRAMEEND')
            tag=''
            if ch==2 and nw>=4: tag='  <-- PCM'
            print(f"  inst {inst:2d} ch{ch+1} @{s['inst_bank']:02X}:{ip:04X}-{end-1:04X} uses={cnt:4d} cmds={len(cmds)} waves={nw} frames={fe}{tag}")
            if a.dump: print('     ', cmds[:40])
            if tag and a.out:
                frames,wl,freqs,vols=ch3_pcm(cmds)
                nib=[]
                for f,n,_ in frames:
                    if f is None: nib += [8]*32*n
                    else: nib += f*n
                os.makedirs(a.out,exist_ok=True)
                fn=f"{a.prefix}song{s['index']:02d}_inst{inst:02d}_{s['inst_bank']:02X}-{ip:04X}.wav"
                write_wav(os.path.join(a.out,fn),nib,1920)
                report.append(dict(file=fn,song=s['index'],inst=inst,bank=s['inst_bank'],addr=ip,end=end-1,
                    rom_offset=rom.off(s['inst_bank'],ip),waveloads=wl,frames=sum(n for _,n,_ in frames),
                    samples=len(nib),freqs=[str(x) for x in freqs],vols=[hex(v) for v in vols],uses=cnt))
    if a.out:
        json.dump(report,open(os.path.join(a.out,a.prefix+'report.json'),'w'),indent=1)
