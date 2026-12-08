"""Python model of the Imagineering music driver as documented (music part only, no SFX)."""
import struct
class Model:
    def __init__(s,bank,sym):
        s.r=bank;s.S=sym  # bank: bytes for $4000-$7FFF
    def b(s,a):return s.r[a-0x4000]
    def w(s,a):return struct.unpack('<H',s.r[a-0x4000:a-0x3FFE])[0]
    def wr(s,reg,v):
        v&=255
        if reg==0xFF25:s.nr51=v;v&=[0x11,0x22,0x44,0x88][s.cur]
        s.log.append((s.frame,reg,v))
    def setseq(s,n):
        S=s.S;s.sngnum=n
        if n==0:
            for c in (3,2,1,0):s.gen_off(c)
            return
        s.sngpt=[s.w(S['sngtab']+8*n+2*c) for c in range(4)]
        s.seqnum=[0]*4;s.mesnum=[0]*4;s.evtnum=[0]*4
        s.insnum=[0]*4;s.pitch=[0]*4;s.vol=[0]*4;s.envcnt=[0]*3+[0];s.freq=[0]*4
        s.mentron=[1,0]
        s.stereo=s.b(S['sngpan']+n)
        s.wr(0xFF1A,0)
        for i in range(16):s.wr(0xFF30+i,s.b(S['waveform']+i))
        s.wr(0xFF1A,0x80)
        s.mtime=[1]*4;s.stflag=0xFF;s.tfract=0xFF;s.tflag=0
        s.tempo=s.b(S['tempos']+n)
    def music(s):
        if s.sngnum==0:return
        t=s.tfract+s.tempo;s.tfract=t&255;carry=t>>8
        s.tflag=(s.tflag>>1)|(carry<<7)
        tick=carry
        if tick:
            s.mentron[1]+=1
            if s.mentron[1]>=97:s.mentron[1]=1;s.mentron[0]+=1
        for c in (3,2,1,0):
            s.cur=c
            if s.b(s.S['mute']+s.sngnum*4+c)&0x80:continue
            if not tick:continue
            s.mtime[c]=(s.mtime[c]-1)&255
            if s.mtime[c]==0:
                if s.next_event(c):return
            s.current_event(c)
        s.stflag>>=1
    def next_event(s,c):
        ie=s.stflag&0x80;seqi=s.seqnum[c];mesi=s.mesnum[c];evti=s.evtnum[c]
        sp=s.sngpt[c]
        while True:  # nsire
            v=s.w(sp+2*seqi)
            if v>>8==0:
                if v&0x80:s.setseq(0);return True
                seqi=v;continue
            ml=v
            while True:  # mire
                m=s.w(ml+2*mesi)
                if m>>8==0:mesi=0;seqi+=1;break
                if not ie:evti=(evti+3)&255;ie=0x80
                while True:  # eire
                    a=m+evti;t=s.b(a)
                    if t==0:evti=0;mesi+=1;break
                    if t==0xFF:
                        x=s.b(s.S['instyp']+s.b(a+1))
                        s.insnum[c]=x&15;s.vol[c]=x&0xF0;evti=(evti+3)&255;continue
                    s.mtime[c]=t;s.pitch[c]=s.b(a+1)&63;d=s.b(a+2)
                    if c<3:s.envcnt[c]=d
                    s.inst_init(c)
                    s.seqnum[c]=seqi;s.mesnum[c]=mesi;s.evtnum[c]=evti
                    return False
                continue
            # measure list ended -> next sequence entry
    # instruments
    def inst_init(s,c):
        i=s.insnum[c]
        if i==0:return s.drum(c)
        if i in(1,7,8,9):s.duty(c,0x80);s.setpitch(c);s.stuffvol(c,s.vol[c]);s.set_stereo(c);s.note_on(c)
        elif i in(2,3):
            (s.note4_pan if i==3 else s.set_stereo)(c);s.duty(c,0x80);s.setpitch(c);s.stuffvol(c,s.vol[c]|1);s.note_on(c)
        elif i in(4,5,6):
            (s.note4_pan if i==6 else s.set_stereo)(c);s.duty(c,{4:0xC0,5:0x00,6:0xC0}[i]);s.setpitch(c);s.stuffvol(c,s.vol[c]|2);s.note_on(c)
    def current_event(s,c):
        if s.insnum[c]==1:
            if s.envcnt[c]==0:return
            s.envcnt[c]-=1
            if s.envcnt[c]==0:s.gen_off(c)
    def duty(s,c,v):
        if c<2:s.wr(0xFF11+5*c,v)
    def setpitch(s,c):s.freq[c]=s.w(s.S['ptctab']+2*s.pitch[c])
    def stuffvol(s,c,v):
        if c==0:s.wr(0xFF12,v);s.wr(0xFF10,0)
        elif c==1:s.wr(0xFF17,v)
        elif c==2:s.wr(0xFF1C,s.b(s.S['vol2nr3']+((v>>4)&15)))
    def set_stereo(s,c):
        pos=[0x11,0x22,0x44,0x88][c];s.wr(0xFF25,(s.nr51&~pos)|(s.stereo&pos))
    def note4_pan(s,c):
        x=s.mentron[1]>>3;e=0 if x<3 else 1 if x<6 else 2 if x<9 else 3
        pos=[0x11,0x22,0x44,0x88][c];s.wr(0xFF25,(s.nr51&~pos)|([0xff,0x0f,0xff,0xf0][e]&pos))
    def note_on(s,c):
        if c<3:
            base=[0xFF13,0xFF18,0xFF1D][c];s.wr(base,s.freq[c]&255);s.wr(base+1,(s.freq[c]>>8)|0x80)
    def gen_off(s,c):
        if c==0:s.wr(0xFF10,0)
        if c<3:base=[0xFF13,0xFF18,0xFF1D][c];s.wr(base,0xFF);s.wr(base+1,7)
        else:s.wr(0xFF21,0)
    def drum(s,c):
        s.set_stereo(c)
        p=s.pitch[c]
        if p==63:return
        a=s.S['drumtab']+4*p
        for i in range(4):s.wr(0xFF20+i,s.b(a+i))
