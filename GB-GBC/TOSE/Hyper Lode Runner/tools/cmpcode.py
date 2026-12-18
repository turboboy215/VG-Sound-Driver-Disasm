import sys,re,difflib,os
MASKALL=os.environ.get('MASKALL')=='1'
sys.path.insert(0,'tools')
from sm83 import dis
def seq(rom,start,end,bank):
    a=start;out=[]
    while a<end:
        l,t,tg,k=dis(rom,a,bank)
        if MASKALL:
            n=re.sub(r'\$(?!FF[123][0-9A-F]\b)[0-9A-F]{4}','$X',t)
        else:
            n=re.sub(r'\$(?!FF[0-9A-F]{2}\b|DD[0-9A-F]{2}\b)[0-9A-F]{4}','$X',t)
        out.append((a,n,t))
        a+=l
    return out
def main(f1,s1,e1,f2,s2,e2,b1=1,b2=1):
    r1=open(f1,'rb').read();r2=open(f2,'rb').read()
    A=seq(r1,s1,e1,b1);B=seq(r2,s2,e2,b2)
    sm=difflib.SequenceMatcher(None,[x[1] for x in A],[x[1] for x in B],autojunk=False)
    for tag,i1,i2,j1,j2 in sm.get_opcodes():
        if tag=='equal':
            print(f'== {A[i1][0]:04X}-{A[i2-1][0]:04X}  {B[j1][0]:04X}-{B[j2-1][0]:04X} ({i2-i1})')
        else:
            print(f'-- {tag}')
            for x in A[i1:i2]: print(f'   < {x[0]:04X} {x[2]}')
            for x in B[j1:j2]: print(f'   > {x[0]:04X} {x[2]}')
a=sys.argv
main(a[1],int(a[2],16),int(a[3],16),a[4],int(a[5],16),int(a[6],16),*(int(x,0) for x in a[7:9]))
