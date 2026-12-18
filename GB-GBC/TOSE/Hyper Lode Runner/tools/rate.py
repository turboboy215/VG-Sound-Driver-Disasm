"""Measure how often the game calls SoundUpdate: python tools/rate.py GAME FRAMES"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import warnings
warnings.filterwarnings('ignore')
from pyboy import PyBoy
from collections import Counter
import tosefmt as F
cfg={'HLR':(0x3E78,0x3E4B),'YC':(0x2E96,0x2E41),'CS4':(0x0F9D,0x0F3B),'KBB':(0x3592,0x3533),'LRK':(0x4117,0x40B5),'BRM':(0x3695,0x3611),'STK':(0x28C2,0x2843),'GMR':(0x2365,0x22D2),'DWM':(0x3473,0x33D2),'HKB':(0x0B66,0x0AE2),'LK2':(0x2E4D,0x2DC9),'MGS':(0x1E3B,0x1D79),'GBH':(0x2FEA,0x2E7D)}
BANK={'LRK':0x18}
g=sys.argv[1];N=int(sys.argv[2])
upd,play=cfg[g]
f=F.GAMES[g]['rom']
pb=PyBoy(f,window='null',sound_emulated=False)
cnt=[0];plays=[]
fr=[0]
def h(ctx): cnt[0]+=1
def hp(ctx): plays.append((fr[0],pb.register_file.A))
pb.hook_register(BANK.get(g,0),upd,h,None)
pb.hook_register(BANK.get(g,0),play,hp,None)
per=Counter()
import random
random.seed(1)
for i in range(N):
    fr[0]=i
    c0=cnt[0]
    if i%120==60: pb.button('start')
    if i%37==5: pb.button(random.choice(['a','left','right','up','down']))
    pb.tick(1,False)
    per[cnt[0]-c0]+=1
print(g,'updates',cnt[0],'frames',N,dict(per))
print('plays',plays[:60])
