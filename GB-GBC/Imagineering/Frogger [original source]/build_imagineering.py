"""Rebuild the Imagineering sound bank (bank 2, $4000-) from the original sources and compare it to a ROM.

  python build_imagineering.py frogger   <Frogger dir>            "<Frogger ROM>"     [out.bin]
  python build_imagineering.py homealone <Frogger dir> <HA dir>   "<Home Alone ROM>"  [out.bin]

<Frogger dir> holds the original source files (MUS.AUD, AUDIO.INC, ...). <HA dir> holds the
Home Alone variant files (homealone_src), which are searched first.
The missing ..\\FROGDEF.SND is replaced by song1..song7 = 1.
"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from imasm import Asm,Err
import tempfile
def run(dirs,fmap,rom,outbin=None):
    tmp=tempfile.mkdtemp()
    open(os.path.join(tmp,'frogdef.snd'),'w').write(''.join(f'song{i}\tequ\t1\n' for i in range(1,8)))
    a=Asm(dirs+[tmp],{},fmap)
    try:a.run('MUS.AUD')
    except Err as e:print('ERROR',e,a.where);sys.exit(1)
    d=open(rom,'rb').read()[0x8000:0xC000]
    addrs=sorted(k for k in a.out if 0x4000<=k<0x8000)
    lo,hi=addrs[0],addrs[-1]+1
    diffs=[k for k in addrs if d[k-0x4000]!=a.out[k]]
    print(f'bank 2 ${lo:04X}-${hi-1:04X}: {len(addrs)} bytes, {len(diffs)} differ')
    for k in diffs[:20]:print(f'  ${k:04X}: source ${a.out[k]:02X}, ROM ${d[k-0x4000]:02X}')
    if outbin:open(outbin,'wb').write(bytes(a.out.get(k,0xFF) for k in range(lo,hi)))
    return a
if __name__=='__main__':
    mode=sys.argv[1].lower()
    if mode=='frogger':
        run([sys.argv[2]],{},sys.argv[3],sys.argv[4] if len(sys.argv)>4 else None)
    elif mode=='homealone':
        fmap={'frog_s1.sq1':'home_s1.sq1','frog_s2.sq1':'home_s2.sq1','frog_s5.sq1':'home_s5.sq1',
              'frog_s6.sq1':'home_s6.sq1','home_s3.sq1':'s3.sq1','home_s4.sq1':'s4.sq1',
              'home_s7.sq1':'s7.sq1','frog.snd':'home.snd'}
        run([sys.argv[3],sys.argv[2]],fmap,sys.argv[4],sys.argv[5] if len(sys.argv)>5 else None)
    else:print(__doc__)
