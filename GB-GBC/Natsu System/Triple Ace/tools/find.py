import sys
d=open(sys.argv[1],'rb').read()
# find writes to NR52 (E0 26), NR51 (E0 25), NR50 (E0 24) and ld [$FF1x]
for pat,name in [(b'\xe0\x26','ldh NR52'),(b'\xe0\x25','ldh NR51'),(b'\xe0\x24','ldh NR50'),(b'\xea\x26\xff','ld NR52'),(b'\xea\x25\xff','ld NR51'),(b'\x30\xff','$FF30 ref'),(b'\x26\xff','$FF26 any')]:
    i=0;hits=[]
    while True:
        i=d.find(pat,i)
        if i<0:break
        hits.append(i);i+=1
    print(name, ' '.join('%X:%04X'%(h//0x4000,(h%0x4000)+(0x4000 if h>=0x4000 else 0)) for h in hits[:40]))
