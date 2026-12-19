import sys
sys.path.insert(0,'tools')
from sm83 import listing
f,bank,s,e=sys.argv[1],int(sys.argv[2],16),int(sys.argv[3],16),int(sys.argv[4],16)
d=open(f,'rb').read()
if bank==0: print(listing(d,s,e))
else: print(listing(d,s,e,base=0x4000,bank_off=bank*0x4000))
