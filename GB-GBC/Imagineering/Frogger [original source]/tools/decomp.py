"""Decompile songs of the Imagineering GB driver from a ROM bank into .SQ1-style source."""
import struct,sys
NOTES=['an1','as1','bn1']+[n+str(o) for o in range(2,7) for n in ['cn','cs','dn','ds','en','fn','fs','gn','gs','an','as','bn']]+['.rst']
DRUMS=['?0','bassd1','bassd2','bassd3','clshi1','clshi2','cowbl1','cymbl1','cymbl2','cymbl3','cymbl4','cymbl5','cymbl6','cymbl7','lcong1','lcong2','lcong3','lcong4','snare1','hitom1','hicng1','lotom1','mitom1','timba1','handcl']
class Rom:
    def __init__(s,fn,bank):
        s.d=open(fn,'rb').read()[bank*0x4000:(bank+1)*0x4000]
    def b(s,a):return s.d[a-0x4000]
    def w(s,a):return struct.unpack('<H',s.d[a-0x4000:a-0x3FFE])[0]
def song(rom,sngtab,instyp,songnum,insbase):
    """returns dict addr->(kind,lines,size) for a song's blocks and the seq-list info"""
    blocks={};info=[]
    for drv in range(4):
        sl=rom.w(sngtab+8*songnum+2*drv)
        seq=[];a=sl
        while True:
            v=rom.w(a);a+=2;seq.append(v)
            if v>>8==0:break
        info.append((sl,seq))
        for i,ml in enumerate(seq[:-1]):
            if ml in blocks:continue
            ms=[];a=ml
            while True:
                v=rom.w(a);a+=2;ms.append(v)
                if v>>8==0:break
            blocks[ml]=('ml',(drv,i),ms,a-ml)
            for m in ms[:-1]:
                if m in blocks:continue
                ev=[];a=m
                while True:
                    t=rom.b(a)
                    if t==0:a+=1;break
                    ev.append((t,rom.b(a+1),rom.b(a+2)));a+=3
                blocks[m]=('m',drv,ev,a-m)
    return blocks,info
def note(p,drv):
    base=p&0x3f;s=DRUMS[base] if drv==3 and base<len(DRUMS) else NOTES[base]
    ex=''.join(['+tt' if p&0x80 else '','+ss' if p&0x40 else ''])
    return s+(ex or '+00')
def emit_sq1(rom,sngtab,sn,tempo,insfirst,title):
    blocks,info=song(rom,sngtab,0,sn,0)
    names={};cnt={}
    for drv,(sl,seq) in enumerate(info):
        names[seq[0]]=f'ml{sn}1{drv+1}'
    for a in sorted(blocks):
        k=blocks[a]
        if k[0]=='m':
            d=k[1]+1;cnt[d]=cnt.get(d,0)+1
            names[a]=f'm{cnt[d]:02x}{sn}1{d}'
    L=[f';{title} - reconstructed from the Home Alone (U) ROM by decomp.py','',
       f';instrument list','',f's{sn}ins\tequ\thome{sn}ins-instyp','',f'tempo{sn}\t\tequ\t{tempo}','']
    for a in sorted(blocks):
        k=blocks[a]
        if k[0]=='ml':
            L.append(f';Driver #{k[1][0]+1}');L.append('');L.append(names[a])
            for m in k[2][:-1]:L.append(f'\tdw\t{names[m]}')
            L.append('\tdw\tmend');L.append('')
        else:
            L.append(names[a])
            for t,p,du in k[2]:
                if t==0xff:L.append(f'\tdb\tprgcng,s{sn}ins+{p-insfirst},{["normal","sweep1","vibrat1","vibrat2","sweep2","vibrat3","tremo1","pbend1","pbend2"][du] if du<9 else du}')
                else:L.append(f'\tdb\t{t:03d},{note(p,k[1])},{du:03d}')
            L.append('\tdb\tmend');L.append('')
    return '\n'.join(L)+'\n'
