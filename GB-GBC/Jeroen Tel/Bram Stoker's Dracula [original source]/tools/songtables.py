"""Print the audio-number tables of the documentation (python tools\\songtables.py drac|mk|rhino)."""
import os,sys,re,pickle; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from paths import *
from analyze import walk
from model import Data
FPS=59.7275
def audiotab_names(path, dialect):
    names=[]; inside=False
    for l in lines(path):
        if re.match(r'^AUDIOTAB',l): inside=True; continue
        if inside:
            if re.match(r'^AUDIOSPDA',l): break
            m=re.match(r'\s+\.?[dD][wW]\s+([\w#$]+)\s*(;.*)?',l)
            if m:
                c=m.group(2) or ''
                cm=re.findall(r'[#$]([0-9a-fA-F]{2})',c)
                names.append((m.group(1), int(cm[1],16)+1 if len(cm)>1 else None))
    return names
def table(D, names, cport=False, speedB=False, title='', labch=False, chmap=None):
    rows=[]
    for n,(nm,ch) in enumerate(names):
        if n==0: continue
        if D.w(D.t['AUDIOTAB']+2*n)<0x4000: rows.append('| %02X | %s | – | – | – | null pointer | | |'%(n,nm)); continue
        lab_ch={'0':1,'1':2,'2':3,'3':4}.get(nm[-1]) if labch else None
        if lab_ch: ch=lab_ch
        ids=''
        if chmap and n in chmap: ch=chmap[n][0][0]; ids=','.join(str(x[1]) for x in chmap[n])
        i=walk(D,n,ch4=(ch==4),cport=cport)
        sa=D.b(D.t['AUDIOSPDA']+2*n); sb=D.b(D.t['AUDIOSPDA']+2*n+1)
        spd=('%d'%sa) if not speedB or sa==sb else '%d/%d'%(sa,sb)
        fr=i['ticks']*(sa if not speedB else (sa+sb)/2)
        if i['end']=='loop':
            lt=i.get('looptick')
            end='loop → tick %d'%lt if lt else 'loop → start'
        else: end='stops'
        ch_s='%d'%ch if ch else '?'
        rows.append(('| %02X | `%s` | '+('%s | '%ids if chmap is not None else '')+'%s | %s | %d | %.1f s | %s | %d |')%(n,nm,ch_s,spd,i['ticks'],fr/FPS,end,i['notes']))
    hdr=['| No. | Label | '+('Game ID | ' if chmap is not None else '')+'Ch | Speed | Ticks | Time | End | Notes |','|---|---|'+('---|' if chmap is not None else '')+'---|---|---|---|---|---|']
    return '\n'.join(hdr+rows)
if __name__=='__main__':
    g=sys.argv[1]
    if g=='drac':
        out,sym,l=pickle.load(open(REBUILD/'drac_build.pkl','rb'))
        rom=DRAC_ROM.read_bytes(); bank=rom[0x8000:0xC000]
        T={k:sym[k] for k in ['FRQTABLE','STEPTAB','AMPTAB','VIBTAB','PULTAB','ARPTAB','AUDIOTAB','AUDIOSPDA','SOUNDFIX','SEX']}
        D=Data(bank,T,rom[:0x4000]); names=audiotab_names(DRAC_SRC,'zsm')
        print(table(D,audiotab_names(DRAC_SRC,'zsm'),labch=True))
    elif g=='mk':
        out,sym,l=pickle.load(open(REBUILD/'mk_build.pkl','rb'))
        rom=MK_ROM.read_bytes(); bank=rom[0x8000:0xC000]
        T={k:sym[k] for k in ['FRQTABLE','STEPTAB','AMPTAB','VIBTAB','PULTAB','ARPTAB','AUDIOTAB','AUDIOSPDA','SOUNDFIX','SEX']}
        D=Data(bank,T,rom[:0x4000])
        n=sym['SFXTAB1']-sym['SFXTAB0']; use={}
        for c in range(4):
            for i in range(n):
                a=out[sym['SFXTAB%d'%c]+i]
                if a: use.setdefault(a,[]).append((c+1,i))
        print(table(D,audiotab_names(MK_SRC,'zsm'),chmap=use))
    else:
        rom=RHINO_ROM.read_bytes(); bank=rom[23*0x4000:24*0x4000]
        T=dict(STEPTAB=0x779B,AMPTAB=0x785B,VIBTAB=0x788F,PULTAB=0x7897,ARPTAB=0x78A7,AUDIOTAB=0x791B,FRQTABLE=0x797E,FRQNOISE=0x7A3E,AUDIOSPDA=0x596F,SOUNDFIX=0x601A,SEX=0x778A)
        D=Data(bank,T,rom[:0x4000])
        print(table(D,audiotab_names(RHINO_SRC,'tasm'),cport=True))
