"""Emulator check (PyBoy): runs each song through the ROM's own setseq/music code once per frame and
compares every sound-register write with model.py.
  python verify_emu.py <Frogger dir> <homealone_src dir> [frames]
NR51 is compared only on the bits of the channel being set (PyBoy reads NR51 back as 0)."""
import sys,os,struct,tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
os.environ['SDL_VIDEODRIVER']='dummy'
from pyboy import PyBoy
from sm83 import dis
from model import Model
from build_imagineering import run
def harness(rom,song,out):
    d=bytearray(open(rom,'rb').read())
    H=0x0150  # game start code is overwritten (the game itself never runs)
    code=bytes([0xF3,0x31,0xF0,0xDF,0x3E,0x02,0xEA,0x00,0x20,
        0x3E,0x80,0xE0,0x26,0x3E,0x77,0xE0,0x24,0x3E,0xFF,0xE0,0x25,
        0x3E,song,0xCD,0x03,0x40,
        # loop: wait LY==144
        0xF0,0x44,0xFE,0x90,0x20,0xFA, 0xCD,0x00,0x40,
        0xF0,0x44,0xFE,0x90,0x28,0xFA, 0x18,0xF0])
    d[H:H+len(code)]=code
    d[0x100:0x104]=bytes([0x00,0xC3,H&255,H>>8])
    # header checksum
    x=0
    for i in range(0x134,0x14D):x=(x-d[i]-1)&255
    d[0x14D]=x
    open(out,'wb').write(d)
    return H
def go(rom,dirs,fmap,frames,songs,label):
    a=run(dirs,fmap,rom)
    S={k:v for k,v in a.sym.items()}
    bank=open(rom,'rb').read()[0x8000:0xC000]
    d0=open(rom,'rb').read()

    # store instructions in music code (music .. end of setseq/alloff)
    data=[(S['inst_init'],S['null_inst']),(S['nrx3tab'],S['set_stereo']),(S['pospanmsk'],S['note4_pan']),(S['pantab4'],S['set_pitch']),(S['ptctab'],S['stuff_duty']),(S['vol2nr3'],S['note_on']),(S['drum0'],S['setsnd']),(S['snd_init_tab'],S['setseq'])]
    stores=[];pc=0x4000
    while pc<S['waveform']:
        skip=[e for a,e in data if a<=pc<e]
        if skip:pc=skip[0];continue
        txt,l=dis(bank,pc,0x4000)
        op=bank[pc-0x4000]
        if op in(0xE0,0xEA,0x22,0x77,0x12,0x32,0x70,0x71,0x72,0x73) and not (S['setsnd']<=pc<S['setseq']):stores.append((pc,op,txt))
        pc+=l
    tot=0
    for song in songs:
        H=harness(rom,song,os.path.join(tempfile.gettempdir(),'imag_harness.gb'))
        pb=PyBoy(os.path.join(tempfile.gettempdir(),'imag_harness.gb'),window='null',sound_emulated=True,cgb=None)
        log=[];fr=[0]
        def cb(ctx):
            pc,op,txt=ctx;rf=pb.register_file
            if op==0xE0:addr=0xFF00+bank[pc-0x4000+1]
            elif op==0xEA:addr=bank[pc-0x4000+1]|bank[pc-0x4000+2]<<8
            elif op==0x12:addr=rf.D<<8|rf.E
            else:addr=rf.HL
            if 0xFF10<=addr<=0xFF3F:
                v={0x70:rf.B,0x71:rf.C,0x72:rf.D,0x73:rf.E}.get(op,rf.A)
                if addr==0xFF25:v&=[0x11,0x22,0x44,0x88][rf.C&3]
                log.append((fr[0],addr,v))
        for st in stores:pb.hook_register(2,st[0],cb,st)
        # frame counter: hook the call to music in harness
        def fcb(ctx):fr[0]+=1
        pb.hook_register(0,H+len(bytes(30))+0,fcb,None) if False else None
        musicpc=S['music']
        pb.hook_register(2,musicpc,fcb,None)
        for i in range(frames):pb.tick()
        pb.stop(save=False)
        m=Model(bank,S);m.log=[];m.frame=0;m.nr51=0xFF
        m.setseq(song)
        for f in range(1,max(x[0] for x in log)+1):
            m.frame=f;m.music()
        ml=m.log;el=log
        # compare per frame
        from collections import defaultdict
        A=defaultdict(list);B=defaultdict(list)
        for f,r,v in el:A[f].append((r,v))
        for f,r,v in ml:B[f].append((r,v))
        bad=[f for f in sorted(set(A)|set(B)) if A[f]!=B[f]]
        nf=max(A) if A else 0
        tot+=len(bad)
        print(f'{label} song {song}: {nf} frames, {len(el)} writes (model {len(ml)}), {len(bad)} frames differ')
        for f in bad[:3]:print('   frame',f,'emu',[(hex(r),hex(v)) for r,v in A[f]],'model',[(hex(r),hex(v)) for r,v in B[f]])
    return tot
if __name__=='__main__':
    U=sys.argv[1];HA=sys.argv[2];n=int(sys.argv[3]) if len(sys.argv)>3 else 2400
    go(os.path.join(U,'Frogger (E) (M6) [C][!].gbc'),[U],{},n,range(1,8),'Frogger')
    fmap={'frog_s1.sq1':'home_s1.sq1','frog_s2.sq1':'home_s2.sq1','frog_s5.sq1':'home_s5.sq1','frog_s6.sq1':'home_s6.sq1','home_s3.sq1':'s3.sq1','home_s4.sq1':'s4.sq1','home_s7.sq1':'s7.sq1','frog.snd':'home.snd'}
    go(os.path.join(U,'Home Alone (U) [!].gb'),[HA,U],fmap,n,range(1,8),'Home Alone')
