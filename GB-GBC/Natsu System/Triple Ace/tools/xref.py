import sys
d=open(sys.argv[1],'rb').read()
for t in sys.argv[2:]:
    a=int(t,16)
    res=[]
    for op in (0xCD,0xC3,0xCA,0xC2,0xDA,0xD2,0xCC,0xC4):
        p=bytes([op,a&255,a>>8]);i=0
        while True:
            i=d.find(p,i)
            if i<0:break
            res.append('%s%X:%04X'%('call ' if op==0xCD else 'jp ',i//0x4000,i%0x4000+(0x4000 if i>=0x4000 else 0)));i+=1
    # also ld hl/de/bc,addr
    for op in (0x21,0x11,0x01):
        p=bytes([op,a&255,a>>8]);i=0
        while True:
            i=d.find(p,i)
            if i<0:break
            res.append('ld %X:%04X'%(i//0x4000,i%0x4000+(0x4000 if i>=0x4000 else 0)));i+=1
    print(t,res[:30])
