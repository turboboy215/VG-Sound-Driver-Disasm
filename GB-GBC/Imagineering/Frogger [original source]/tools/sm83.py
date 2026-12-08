import struct,sys
R=['b','c','d','e','h','l','(hl)','a']
RP=['bc','de','hl','sp'];RP2=['bc','de','hl','af'];CC=['nz','z','nc','c']
ALU=['add a,','adc a,','sub ','sbc a,','and ','xor ','or ','cp ']
ROT=['rlc','rrc','rl','rr','sla','sra','swap','srl']
def dis(d,pc,base):
    o=pc-base;op=d[o];n=d[o+1] if o+1<len(d) else 0;nn=n|(d[o+2]<<8) if o+2<len(d) else 0
    def rel(): return pc+2+((n^0x80)-0x80)
    x,y,z=op>>6,(op>>3)&7,op&7
    if op==0xCB:
        b=n;xx,yy,zz=b>>6,(b>>3)&7,b&7
        s=f'{ROT[yy]} {R[zz]}' if xx==0 else f"{['','bit','res','set'][xx]} {yy},{R[zz]}"
        return s,2
    T={0x00:('nop',1),0x08:(f'ld (${nn:04X}),sp',3),0x10:('stop',2),0x18:(f'jr ${rel():04X}',2),
       0x22:('ld (hli),a',1),0x2A:('ld a,(hli)',1),0x32:('ld (hld),a',1),0x3A:('ld a,(hld)',1),
       0x07:('rlca',1),0x0F:('rrca',1),0x17:('rla',1),0x1F:('rra',1),0x27:('daa',1),0x2F:('cpl',1),0x37:('scf',1),0x3F:('ccf',1),
       0x76:('halt',1),0xC9:('ret',1),0xD9:('reti',1),0xE9:('jp (hl)',1),0xF9:('ld sp,hl',1),
       0xC3:(f'jp ${nn:04X}',3),0xCD:(f'call ${nn:04X}',3),0xE0:(f'ldh ($FF{n:02X}),a',2),0xF0:(f'ldh a,($FF{n:02X})',2),
       0xE2:('ld ($FF00+c),a',1),0xF2:('ld a,($FF00+c)',1),0xEA:(f'ld (${nn:04X}),a',3),0xFA:(f'ld a,(${nn:04X})',3),
       0xE8:(f'add sp,{n}',2),0xF8:(f'ld hl,sp+{n}',2),0xF3:('di',1),0xFB:('ei',1),
       0x02:('ld (bc),a',1),0x12:('ld (de),a',1),0x0A:('ld a,(bc)',1),0x1A:('ld a,(de)',1)}
    if op in T: return T[op]
    if x==0:
        if z==0 and y>=4: return f'jr {CC[y-4]},${rel():04X}',2
        if z==1: return (f'ld {RP[y>>1]},${nn:04X}',3) if y%2==0 else (f'add hl,{RP[y>>1]}',1)
        if z==3: return (f"{'inc' if y%2==0 else 'dec'} {RP[y>>1]}",1)
        if z==4: return f'inc {R[y]}',1
        if z==5: return f'dec {R[y]}',1
        if z==6: return f'ld {R[y]},${n:02X}',2
    if x==1: return f'ld {R[y]},{R[z]}',1
    if x==2: return f'{ALU[y]}{R[z]}',1
    if z==0 and y<4: return f'ret {CC[y]}',1
    if z==1 and y%2==0: return f'pop {RP2[y>>1]}',1
    if z==2 and y<4: return f'jp {CC[y]},${nn:04X}',3
    if z==4 and y<4: return f'call {CC[y]},${nn:04X}',3
    if z==5 and y%2==0: return f'push {RP2[y>>1]}',1
    if z==6: return f'{ALU[y]}${n:02X}',2
    if z==7: return f'rst ${y*8:02X}',1
    return f'db ${op:02X}',1
def listing(d,start,end,base):
    pc=start;out=[]
    while pc<end:
        s,l=dis(d,pc,base)
        out.append(f'{pc:04X}: {d[pc-base:pc-base+l].hex(" "):9s} {s}');pc+=l
    return out
if __name__=='__main__':
    f=sys.argv[1];bank=int(sys.argv[2],16);a=int(sys.argv[3],16);b=int(sys.argv[4],16)
    d=open(f,'rb').read()
    base=0 if bank==0 else 0x4000; blk=d[bank*0x4000:(bank+1)*0x4000] if bank else d[:0x4000]
    print('\n'.join(listing(blk,a,b,base)))
