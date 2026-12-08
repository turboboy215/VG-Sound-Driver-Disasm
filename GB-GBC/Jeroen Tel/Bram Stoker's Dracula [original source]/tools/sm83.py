# Minimal SM83 (Game Boy CPU) disassembler.
R=['b','c','d','e','h','l','(hl)','a']
RP=['bc','de','hl','sp']; RP2=['bc','de','hl','af']
CC=['nz','z','nc','c']
ALU=['add a,','adc a,','sub ','sbc a,','and ','xor ','or ','cp ']
def dis1(mem, pc):
    """mem: callable addr->byte. returns (text, length, target or None)"""
    op=mem(pc)
    b1=lambda: mem(pc+1)
    w=lambda: mem(pc+1)|(mem(pc+2)<<8)
    x,y,z=op>>6,(op>>3)&7,op&7
    if op==0xCB:
        o=b1(); x2,y2,z2=o>>6,(o>>3)&7,o&7
        names=['rlc','rrc','rl','rr','sla','sra','swap','srl']
        if x2==0: return f'{names[y2]} {R[z2]}',2,None
        return f"{['','bit','res','set'][x2]} {y2},{R[z2]}",2,None
    if x==1:
        if op==0x76: return 'halt',1,None
        return f'ld {R[y]},{R[z]}',1,None
    if x==2: return f'{ALU[y]}{R[z]}',1,None
    T={0x00:('nop',1),0x07:('rlca',1),0x0F:('rrca',1),0x17:('rla',1),0x1F:('rra',1),0x27:('daa',1),
       0x2F:('cpl',1),0x37:('scf',1),0x3F:('ccf',1),0x10:('stop',2),0xF3:('di',1),0xFB:('ei',1),
       0xC9:('ret',1),0xD9:('reti',1),0xE9:('jp hl',1),0xF9:('ld sp,hl',1),
       0x02:('ld (bc),a',1),0x12:('ld (de),a',1),0x22:('ld (hli),a',1),0x32:('ld (hld),a',1),
       0x0A:('ld a,(bc)',1),0x1A:('ld a,(de)',1),0x2A:('ld a,(hli)',1),0x3A:('ld a,(hld)',1),
       0xE2:('ld (c),a',1),0xF2:('ld a,(c)',1)}
    if op in T: return T[op][0],T[op][1],None
    if x==0:
        if z==1:
            if y&1: return f'add hl,{RP[y>>1]}',1,None
            return f'ld {RP[y>>1]},${w():04X}',3,None
        if z==3: return (f'dec {RP[y>>1]}' if y&1 else f'inc {RP[y>>1]}'),1,None
        if z==4: return f'inc {R[y]}',1,None
        if z==5: return f'dec {R[y]}',1,None
        if z==6: return f'ld {R[y]},${b1():02X}',2,None
        if op==0x08: return f'ld (${w():04X}),sp',3,None
        if op==0x18 or (op&0xE7)==0x20:
            d=b1(); d=d-256 if d>127 else d; t=(pc+2+d)&0xFFFF
            return (f'jr ${t:04X}' if op==0x18 else f'jr {CC[y-4]},${t:04X}'),2,t
    if x==3:
        if z==0:
            if y<4: return f'ret {CC[y]}',1,None
            if y==4: return f'ldh ($FF{b1():02X}),a',2,None
            if y==6: return f'ldh a,($FF{b1():02X})',2,None
            if y==5: d=b1(); return f'add sp,{d-256 if d>127 else d}',2,None
            if y==7: d=b1(); return f'ld hl,sp{d-256 if d>127 else d:+d}',2,None
        if z==1 and not y&1: return f'pop {RP2[y>>1]}',1,None
        if z==5 and not y&1: return f'push {RP2[y>>1]}',1,None
        if z==2:
            if y<4: return f'jp {CC[y]},${w():04X}',3,w()
            if y==5: return f'ld (${w():04X}),a',3,None
            if y==7: return f'ld a,(${w():04X})',3,None
        if op==0xC3: return f'jp ${w():04X}',3,w()
        if z==4 and y<4: return f'call {CC[y]},${w():04X}',3,w()
        if op==0xCD: return f'call ${w():04X}',3,w()
        if z==6: return f'{ALU[y]}${b1():02X}',2,None
        if z==7: return f'rst ${y*8:02X}',1,None
    return f'db ${op:02X}',1,None
def disasm(data, base, start, end, labels=None):
    out=[];pc=start
    m=lambda a: data[a-base] if 0<=a-base<len(data) else 0
    while pc<end:
        t,l,_=dis1(m,pc)
        hb=' '.join(f'{m(pc+i):02X}' for i in range(l))
        lab=(labels or {}).get(pc,'')
        out.append(f'{pc:04X}: {hb:<9} {lab+":" if lab else "":<12}{t}')
        pc+=l
    return out
