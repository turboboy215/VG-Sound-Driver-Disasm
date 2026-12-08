#!/usr/bin/env python3
"""Paragon 5 (rv6502 GB sound system V1.1) channel-3 PCM extractor.

Finds every song (and SFX) of a ROM, walks the patterns, decodes every channel-3
instrument that is actually triggered, and classifies it:
  PCM      - >=3 WAVE loads with ID $FF, mostly distinct, mostly held <=2 frames
  WAVESEQ  - multi-step wavetable sequence (single-cycle waves swapped over time)
PCM instruments are written as 8-bit unsigned mono WAV at 1920 Hz
(32 four-bit samples per 60 Hz frame; a wave held N frames is repeated N times).

python3 p5extract.py OUTDIR
"""
import os, re, sys, wave, hashlib, csv, collections
import p5parse as P

FT=[0x0020,0x0091,0x00FC,0x0160,0x01C0,0x0219,0x026E,0x02BE,0x030A,0x0351,0x0394,0x03D4,
    0x0410,0x0448,0x047E,0x04B0,0x04E0,0x050D,0x0537,0x055F,0x0585,0x05A8,0x05CA,0x05EA,
    0x0608,0x0624,0x063F,0x0658,0x0670,0x0686,0x069C,0x06B0,0x06C2,0x06D4,0x06E5,0x06F5,
    0x0704,0x0712,0x071F,0x072C,0x0738,0x0743,0x074E,0x0758,0x0761,0x076A,0x0773,0x077A,
    0x0782,0x0789,0x0790,0x0796,0x079C,0x07A2,0x07A7,0x07AC,0x07B1,0x07B5,0x07B9,0x07BD,
    0x07C1,0x07C5,0x07C8,0x07CB,0x07CE,0x07D1,0x07D3,0x07D6,0x07D8,0x07DB,0x07DD,0x07DF]
NOTE=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def nname(n): return f"{NOTE[n%12]}{n//12+1}" if n is not None else '?'
def srate(n): return 2097152/(2048-FT[n]) if n is not None and n<len(FT) else None

def ch3_notes(rom, s):
    """{inst: Counter(note)} for channel-3 triggers (note = last note set on ch3)."""
    res=collections.defaultdict(collections.Counter); last=None
    for pptr,pbank in s['orders']:
        p=pptr
        for _ in range(20000):
            c=rom.b(pbank,p); p+=1
            if c not in P.MCMD: break
            name,n=P.MCMD[c]; a=[rom.b(pbank,p+k) for k in range(n)]; p+=n
            ib=None
            if name=='PLAYINSTNOTE':
                if a[1]&3==2: last=a[0]
                ib=a[1]
            elif name=='PLAYINST': ib=a[0]
            if ib is not None and ib&3==2: res[ib>>2][last]+=1
            if name in('ENDOFPATTERN','ENDOFSONG'): break
    return res

def analyse(cmds):
    steps=[]; cur=None; curid=None; vol=None; frames=0
    for name,a in cmds:
        if name=='WAVE': cur=a[1:]; curid=a[0]
        elif name in('ENVELOPEVOL','ENVELOPE'): vol=a[0]
        elif name=='FRAMEEND':
            n=a[0] or 256; frames+=n
            steps.append((bytes(cur) if cur else None, curid, n, vol))
    loads=[(n,c) for n,c in cmds if n=='WAVE']
    ff=[c for n,c in loads if c[0]==255]
    uniq=len(set(bytes(c[1:]) for c in ff))
    # hold per wave load: frames until the next wave load
    holds=[]; h=None
    for name,a in cmds:
        if name=='WAVE':
            if h is not None: holds.append(h)
            h=0
        elif name=='FRAMEEND' and h is not None: h+=a[0] or 256
    if h is not None: holds.append(h)
    short=sum(1 for x in holds if x<=2)
    kind='OTHER'
    hh=sorted(holds[:-1] or holds); mean=hh[len(hh)//2] if hh else 99
    if len(ff)>=6 and uniq>=0.75*len(ff) and mean<=2.5: kind='PCM'
    elif len(loads)>=2: kind='WAVESEQ'
    return dict(kind=kind,loads=len(loads),ff=len(ff),uniq=uniq,frames=frames,holds=holds,steps=steps)

def render(steps):
    out=[]
    for w,_,n,_ in steps:
        if w is None: out += [8]*32*n; continue
        nib=[]
        for b in w: nib += [b>>4, b&15]
        out += nib*n
    # trim trailing frames that only repeat the final wave after the sample ended (decay tail kept)
    return out

FRAME_HZ=4194304/70224
def hw_render(cmds, note, rate=32768, tail_frames=0):
    """Approximate CGB channel-3 output of the instrument at a given note."""
    f=FT[note] if note is not None else FT[11]
    wram=[0]*32; pos=0.0; on=False; nr32=0x20; out=[]; acc=0.0
    step=(2097152/(2048-f))/rate
    shifts={0:None,1:0,2:1,3:2}
    i=0; cmds=list(cmds)
    while i<len(cmds):
        name,a=cmds[i]; i+=1
        if name=='WAVE':
            on=False; wram=[]
            for b in a[1:]: wram += [b>>4,b&15]
        elif name in ('START','STARTFREQ','STARTENVVOLFREQ'):
            if name=='STARTFREQ': step=(2097152/(2048-(a[0]|(a[1]&7)<<8)))/rate
            if name=='STARTENVVOLFREQ': nr32=a[0]; step=(2097152/(2048-(a[1]|(a[2]&7)<<8)))/rate
            on=True; pos=0.0
        elif name in ('ENVELOPEVOL','ENVELOPE'): nr32=a[0]
        elif name=='END': on=False; break
        elif name=='FRAMEEND':
            n=a[0] or 256
            acc+=n*rate/FRAME_HZ; cnt=int(acc); acc-=cnt
            sh=shifts[(nr32>>5)&3]
            for _ in range(cnt):
                if on and sh is not None: v=(wram[int(pos)%32]>>sh)
                else: v=None
                out.append(128 if v is None else int((v-7.5)*16)+128 if sh==0 else int(((v)-(15>>sh)/2)*16)+128)
                if on: pos=(pos+step)%32
    out += [128]*int(rate*tail_frames/FRAME_HZ)
    return bytes(max(0,min(255,x)) for x in out)

def write_raw(path, data, rate):
    with wave.open(path,'wb') as wf:
        wf.setnchannels(1); wf.setsampwidth(1); wf.setframerate(rate); wf.writeframes(data)

def write_wav(path, nib, rate=1920):
    with wave.open(path,'wb') as wf:
        wf.setnchannels(1); wf.setsampwidth(1); wf.setframerate(rate)
        wf.writeframes(bytes(n*17 for n in nib))

def games():
    s11=P.ROM('s11.gbc'); tj=P.ROM('tj.gbc')
    G=[]
    # Project S-11: multi-bank player, Music table in HOME at $161E (8 bytes/song), SFX table 10:7343
    G.append(('Project S-11', s11, [('multibank',0x161E,None)], [(0x10,0x7343)]))
    banks=[]; sfx=[]
    for base in range(0,len(tj.d),0x4000):
        blk=tj.d[base:base+0x4000]
        if blk[0:3]!=b'\xC3' + blk[1:3] or blk.find(b'\x21\x30\xFF\xAF')<0: continue
        m=re.search(rb'\x87\x87\xC6(.)\x6F\x3E(.)\xCE\x00',blk,re.S)
        m2=re.search(rb'\xC6(.)\x6F\x78\xCE(.)',blk,re.S)
        if not m: continue
        b=base//0x4000
        banks.append(('compact',m.group(1)[0]|m.group(2)[0]<<8,b))
        sfx.append((b,m2.group(1)[0]|m2.group(2)[0]<<8))
    G.append(('Tom and Jerry - Mouse Hunt', tj, banks, sfx))
    return G

if __name__=='__main__':
    out=sys.argv[1]; rows=[]
    for gname,rom,tables,sfxt in games():
        gdir=os.path.join(out,gname.replace(' ','_')); os.makedirs(gdir,exist_ok=True)
        seen={}; seen_hw={}
        def handle(src, bank, ptr, notes, uses):
            cmds,end=P.decode_inst(rom,bank,ptr,2)
            A=analyse(cmds)
            if A['kind']=='PCM' and len([k for k in notes if k is not None])>=5: A['kind']='WAVESEQ'
            if A['kind'] not in('PCM','WAVESEQ'): return
            nib=render(A['steps'])
            h=hashlib.md5(bytes(nib)).hexdigest()[:8]
            top=notes.most_common(1)[0][0] if notes else None
            row=dict(game=gname,source=src,bank=f"{bank:02X}",addr=f"{ptr:04X}",end=f"{end-1:04X}",
                     rom_offset=f"{rom.off(bank,ptr):06X}",kind=A['kind'],wave_loads=A['loads'],ff_loads=A['ff'],
                     unique=A['uniq'],frames=A['frames'],samples=len(nib),seconds=round(len(nib)/1920,3),
                     uses=uses,main_note=nname(top),
                     main_note_rate=round(srate(top)) if top is not None else '',
                     notes=' '.join(f"{nname(k)}x{v}" for k,v in notes.most_common(6)),md5=h,file='',dup_of='')
            if A['kind']=='PCM':
                if h in seen: row['dup_of']=seen[h]
                else:
                    fn=f"{src.replace(' ','_')}_{bank:02X}-{ptr:04X}.wav"
                    write_wav(os.path.join(gdir,fn),nib); seen[h]=fn; row['file']=fn
            hk=(h,top)
            if hk not in seen_hw:
                hd=os.path.join(gdir,'hw_render_'+A['kind'].lower()); os.makedirs(hd,exist_ok=True)
                fn=f"{src.replace(' ','_')}_{bank:02X}-{ptr:04X}_{nname(top).replace('#','s')}.wav"
                write_raw(os.path.join(hd,fn),hw_render(cmds,top),32768); seen_hw[hk]=fn
            row['hw_file']=seen_hw[hk]
            rows.append(row)
        for mode,table,bank in tables:
            ss=P.songs(rom,table,mode,bank=bank or 1)
            for s in ss:
                used=P.walk_song(rom,s,mode); N=ch3_notes(rom,s)
                for (inst,ch),cnt in sorted(used.items()):
                    if ch!=2: continue
                    ib=s['inst_bank']; ip=rom.w(ib,s['inst_table']+inst*2)
                    tag=(f"bank{bank:02X}_" if bank else '')+f"song{s['index']:02d}_inst{inst:02d}"
                    handle(tag, ib, ip, N.get(inst,collections.Counter()), cnt)
        for b,t in sfxt:
            for i in range(64):
                ptrs=[rom.w(b,t+i*8+k*2) for k in range(4)]
                if any(p and not 0x4000<=p<0x8000 for p in ptrs): break
                if ptrs[2]: handle(f"bank{b:02X}_sfx{i:02d}", b, ptrs[2], collections.Counter(), 0)
    with open(os.path.join(out,'p5_ch3_instruments.csv'),'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
    c=collections.Counter((r['game'],r['kind'],bool(r['file'])) for r in rows)
    for k,v in sorted(c.items()): print(k,v)
