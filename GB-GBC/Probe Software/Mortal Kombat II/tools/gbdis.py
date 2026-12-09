import sys; sys.path.insert(0,'tools')
from sm83 import fmt
d=open(sys.argv[1],'rb').read()
bank=int(sys.argv[2],16); start=int(sys.argv[3],16); end=int(sys.argv[4],16)
base=bank*0x4000 - (0x4000 if bank else 0)
pc=start
while pc<end:
    o=base+pc
    l,m,k,t=fmt(d,o,pc)
    print('%04X: %-9s %s'%(pc,d[o:o+l].hex(),m))
    pc+=l
