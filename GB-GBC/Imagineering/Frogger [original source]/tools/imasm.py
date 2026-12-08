"""imasm.py - small assembler for the Imagineering / New Potato Technologies GB audio sources
(Z80-style SM83 syntax: ld (hli),a, ld a,(nn) -> ldh for $FF00-$FFFF, local labels l0-l9, case-insensitive symbols)."""
import re,os,sys
class Err(Exception):pass
R8={'b':0,'c':1,'d':2,'e':3,'h':4,'l':5,'(hl)':6,'a':7}
RP={'bc':0,'de':1,'hl':2,'sp':3}; RP2={'bc':0,'de':1,'hl':2,'af':3}
CC={'nz':0,'z':1,'nc':2,'c':3}
ALU={'add':0,'adc':1,'sub':2,'sbc':3,'and':4,'xor':5,'or':6,'cp':7}
ROT={'rlc':0,'rrc':1,'rl':2,'rr':3,'sla':4,'sra':5,'swap':6,'srl':7}
LOCAL=re.compile(r'^l\d$')
class Asm:
    def __init__(s,srcdirs,defs,fmap):
        if isinstance(srcdirs,str):srcdirs=[srcdirs]
        s.defs=defs;s.fmap={k.lower():v for k,v in fmap.items()}
        s.files={}
        for d in reversed(srcdirs):   # first directory wins
            for f in os.listdir(d):s.files[f.lower()]=os.path.join(d,f)
    def read(s,name):
        base=name.replace('"','').split('\\')[-1].lower()
        base=s.fmap.get(base,base)
        if base not in s.files: raise Err('missing include '+name)
        return [(base,i+1,l) for i,l in enumerate(open(s.files[base],encoding='latin1').read().replace('\r','').split('\n'))]
    def run(s,main):
        s.sym=dict(s.defs);s.locals={}
        for p in (1,2):
            s.p=p;s.pc=0;s.out={};s.ldefs=[];s.lcount={};s.rows=[]
            s.lines(s.read(main))
        return s
    # ---- expressions
    def val(s,e):
        e=e.strip()
        toks=re.findall(r"\$[0-9a-fA-F]+|%[01]+|\d+|[A-Za-z_.][\w.]*|\$|<<|>>|\S",e)
        py=[]
        i=0
        while i<len(toks):
            t=toks[i]
            if t=='$':py.append(str(s.pc))
            elif t.startswith('$'):py.append(str(int(t[1:],16)))
            elif t.startswith('%'):py.append(str(int(t[1:],2)))
            elif t[0].isdigit():py.append(str(int(t,10)))
            elif t.lower() in('low','high'):
                py.append('LOW' if t.lower()=='low' else 'HIGH')
            elif t=='/':py.append('//')
            elif re.match(r'[A-Za-z_.]',t):
                k=t.lower()
                if LOCAL.match(k):py.append(str(s.local(k)))
                elif k in s.sym:py.append(str(s.sym[k]))
                elif s.p==1:py.append('0')
                else: raise Err('undefined '+t)
            else:py.append(t)
            i+=1
        src=' '.join(py)
        src=re.sub(r'LOW\s*(\S+)',r'((\1)&255)',src);src=re.sub(r'HIGH\s*(\S+)',r'((\1)>>8&255)',src)
        return int(eval(src))
    def local(s,k):
        # nearest definition by address (backward preferred on tie)
        if s.p==1:return 0
        c=[a for a in s.locals.get(k,[])]
        if not c:raise Err('undefined local '+k)
        here=s.pc
        return min(c,key=lambda a:(abs(a-here),a>here))
    # ---- line processing
    def lines(s,L):
        stack=[True]
        for f,n,raw in L:
            s.where=(f,n)
            line=raw.split(';')[0].rstrip()
            if not line.strip():continue
            m=re.match(r'^(\S+)?\s*(.*)$',line)
            lab=None
            if not line[0].isspace():
                lab=m.group(1);rest=m.group(2)
            else: rest=line.strip()
            parts=rest.split(None,1);op=parts[0].lower() if parts else '';arg=parts[1].strip() if len(parts)>1 else ''
            # label-only lines where label is a directive keyword at col 0
            if lab and lab.lower() in('if','ifdef','ifndef','else','endif','include','org','end','thisbank','dumpsym','pseudwarn'):
                op,arg=lab.lower(),rest;lab=None
            if op in('if','ifdef','ifndef'):
                if not all(stack):stack.append(False);continue
                if op=='if':
                    try:v=s.val(arg)!=0
                    except Err:v=False
                elif op=='ifdef':v=arg.lower() in s.sym
                else:v=arg.lower() not in s.sym
                stack.append(v);continue
            if op=='else':
                if all(stack[:-1]):stack[-1]=not stack[-1]
                continue
            if op=='endif':stack.pop();continue
            if not all(stack):continue
            if lab:lab=lab.lstrip(':').lower()
            if op in('equ','.set','set'):
                s.sym[lab]=s.val(arg);continue
            if lab:
                if LOCAL.match(lab):
                    if s.p==1:s.locals.setdefault(lab,[]).append(s.pc)
                else:
                    if s.p==1 and lab in s.sym and lab not in s.defs and s.sym[lab]!=s.pc:pass
                    s.sym[lab]=s.pc
            if not op:continue
            if op=='include':s.lines(s.read(arg));continue
            if op=='org':s.pc=s.val(arg);continue
            if op in('thisbank','dumpsym','pseudwarn','end'):continue
            if op=='ds':s.pc+=s.val(arg);continue
            if op=='db':
                for a in s.split(arg):
                    if a.startswith('"'):
                        for ch in a[1:-1]:s.emit([ord(ch)])
                    else:s.emit([s.val(a)&255])
                continue
            if op=='dw':
                for a in s.split(arg):v=s.val(a)&0xffff;s.emit([v&255,v>>8])
                continue
            start=s.pc
            s.emit(s.ins(op,[a.strip() for a in s.split(arg)] if arg else []))
    def split(s,a):
        out=[];cur='';q=False;d=0
        for ch in a:
            if ch=='"':q=not q
            if ch==',' and not q and d==0:out.append(cur.strip());cur='';continue
            cur+=ch
        if cur.strip():out.append(cur.strip())
        return out
    def emit(s,b):
        for x in b:
            s.out[s.pc]=x&255;s.pc+=1
    def mem(s,a):
        m=re.match(r'^\((.*)\)$',a);return m.group(1).strip() if m else None
    def ins(s,op,a):
        A=[x.lower().replace(' ','') for x in a]
        def n8(x):return s.val(x)&255
        def n16(x):v=s.val(x)&0xffff;return [v&255,v>>8]
        simple={'nop':0,'halt':0x76,'di':0xf3,'ei':0xfb,'rla':0x17,'rra':0x1f,'rlca':7,'rrca':0xf,'cpl':0x2f,'scf':0x37,'ccf':0x3f,'daa':0x27,'reti':0xd9}
        if op in simple:return [simple[op]]
        if op=='ret':return [0xc9] if not a else [0xc0|CC[A[0]]<<3]
        if op in('jp','call','jr'):
            if op=='jp' and A[0]=='(hl)':return [0xe9]
            cc=None;t=a[0]
            if len(a)==2:cc=CC[A[0]];t=a[1]
            if op=='jr':
                d=s.val(t)-(s.pc+2)
                if s.p==2 and not -128<=d<=127:raise Err('jr range')
                return [0x18 if cc is None else 0x20|cc<<3,d&255]
            base={'jp':(0xc3,0xc2),'call':(0xcd,0xc4)}[op]
            return [base[0] if cc is None else base[1]|cc<<3]+n16(t)
        if op in('push','pop'):return [(0xc5 if op=='push' else 0xc1)|RP2[A[0]]<<4]
        if op in('inc','dec'):
            if A[0] in RP:return [(0x03 if op=='inc' else 0x0b)|RP[A[0]]<<4]
            return [(0x04 if op=='inc' else 0x05)|R8[A[0]]<<3]
        if op in ROT:return [0xcb,ROT[op]<<3|R8[A[0]]]
        if op in('bit','res','set'):return [0xcb,{'bit':0x40,'res':0x80,'set':0xc0}[op]|s.val(a[0])<<3|R8[A[1]]]
        if op=='rst':return [0xc7|s.val(a[0])]
        if op in ALU:
            if op=='add' and A[0]=='hl':return [0x09|RP[A[1]]<<4]
            src=A[-1];srcr=a[-1]
            if len(A)==2 and A[0]!='a':raise Err('alu')
            if src in R8:return [0x80|ALU[op]<<3|R8[src]]
            return [0xc6|ALU[op]<<3,n8(srcr)]
        if op=='ldh':
            pass
        if op=='ld':
            d,sr=A;dr,srr=a
            if d in R8 and sr in R8:return [0x40|R8[d]<<3|R8[sr]]
            if d=='(hli)':return[0x22]
            if d=='(hld)':return[0x32]
            if sr=='(hli)':return[0x2a]
            if sr=='(hld)':return[0x3a]
            if d=='(bc)':return[0x02]
            if d=='(de)':return[0x12]
            if sr=='(bc)':return[0x0a]
            if sr=='(de)':return[0x1a]
            if d=='sp' and sr=='hl':return[0xf9]
            if d in RP:return [0x01|RP[d]<<4]+n16(srr)
            if d in R8:
                m=s.mem(srr)
                if d=='a' and m is not None and srr.strip().startswith('(') :
                    v=s.val(m)&0xffff
                    if v>=0xff00:return[0xf0,v&255]
                    return [0xfa,v&255,v>>8]
                return [0x06|R8[d]<<3,n8(srr)]
            m=s.mem(dr)
            if m is not None and sr=='a':
                v=s.val(m)&0xffff
                if v>=0xff00:return[0xe0,v&255]
                return[0xea,v&255,v>>8]
        raise Err(f'cannot encode {op} {a}')
if False:
    srcdir,main,outp=sys.argv[1:4]
    defs={};fmap={}
    for x in sys.argv[4:]:
        if x.startswith('map:'):k,v=x[4:].split('=');fmap[k]=v
        else:k,v=x.split('=');defs[k.lower()]=int(v,0)
    try:
        a=Asm(srcdir,defs,fmap).run(main)
    except Err as e:
        print('ERROR',e,getattr(a if 'a' in dir() else None,'where',''));raise
