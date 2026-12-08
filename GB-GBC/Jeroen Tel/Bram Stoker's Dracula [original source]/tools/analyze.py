"""Walk every audio number of a driver image and summarise it."""
import os,sys,re,pickle; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from model import Data
NOTE=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def walk(D, n, ch4=False, cport=False):
    """returns dict: ticks_to_end_or_loop, loop_ticks, end ('loop'/'stop'), notes, pauses, sounds used, arps, min/max note, glides, steps"""
    aud=D.w(D.t['AUDIOTAB']+2*n)
    seq=aud; trans=0; sfx=0; leng=0
    ticks=0; looptick=None; info=dict(notes=0,pauses=0,glides=0,sounds=set(),arps=set(),lo=999,hi=-1,steps=[],seqlen=0,trans=set())
    visited=0
    while True:
        b=D.b(seq); seq+=1; visited+=1
        if visited>600: info['end']='?'; break
        if b==0xFF:
            off=D.b(seq); info['end']='loop'; info['loopoff']=off
            # compute ticks to loop point: replay sequence to offset
            info['ticks']=ticks; info['looptick']=info['_offs'].get(off,None)
            break
        if b==0xFE:
            info['end']='stop'; info['ticks']=ticks; break
        info.setdefault('_offs',{})[seq-1-aud]=ticks
        if not ch4:
            if b>=0x80: trans=b&0x7F; info['trans'].add(trans); info['_offs'][seq-aud]=ticks; b=D.b(seq); seq+=1
            if b>=0x70: sfx=b&0x0F; info['_offs'][seq-aud]=ticks; b=D.b(seq); seq+=1
        info['steps'].append(b)
        st=D.w(D.t['STEPTAB']+((2*b) if cport else (2*b)&0xFF))
        while True:
            a=D.b(st); st+=1
            if a==0xFF: break
            if not ch4 and a==0xFD:
                st+=1; nt=D.b(st)+trans; st+=2; info['glides']+=1; info['notes']+=1
                info['lo']=min(info['lo'],nt); info['hi']=max(info['hi'],nt)
                ticks+= leng if leng else (0 if cport else 256); continue
            if a>=0xE0:
                l=a&0x1F; leng=l; info['pauses']+=1; ticks+= l if l else (0 if cport else 256); continue
            note=True
            if a>=0xC0:
                info['sounds'].add(((a&0x1F)+(0 if ch4 else sfx))&0xFF); a=D.b(st); st+=1
                if not ch4 and a==0xFD:
                    st-=1; continue
                if a>=0xC0: st-=1; note=False
            if note and a>=0x80:
                leng=a&0x7F; a=D.b(st); st+=1
                if not ch4 and a==0xFD: st-=1; continue
                if a>=0x80: st-=1; note=False
            if note and a>=0x60:
                info['arps'].add(a&0x1F); a=D.b(st); st+=1
                if a>=0x60: st-=1; note=False
            if note:
                nt=a+(0 if ch4 else trans); info['lo']=min(info['lo'],nt); info['hi']=max(info['hi'],nt)
            info['notes']+=1
            ticks+= leng if leng else (0 if cport else 256)
    return info
def notename(i, base_midi):
    m=i+base_midi; return '%s%d'%(NOTE[m%12],m//12-1)
