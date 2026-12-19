"""Recursive code tracer for one bank window."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sm83 import dis


class Rom:
    def __init__(self, path):
        self.d = open(path, 'rb').read()

    def rd(self, bank, a):
        if a < 0x4000:
            return self.d[a]
        return self.d[bank * 0x4000 + a - 0x4000]

    def w(self, bank, a):
        return self.rd(bank, a) | self.rd(bank, a + 1) << 8


def trace(rom, bank, entries, lo, hi):
    """returns dict addr->(len,text,kind,target) for code reached inside [lo,hi)"""
    code = {}
    todo = list(entries)
    rd = lambda a: rom.rd(bank, a)
    while todo:
        pc = todo.pop()
        while lo <= pc < hi and pc not in code:
            n, txt, k, t = dis(None, pc, rd)
            code[pc] = (n, txt, k, t)
            if k == 'bad':
                raise Exception('bad opcode at %04X' % pc)
            if k in ('jp', 'jr'):
                todo.append(t)
                break
            if k in ('jpcc', 'jrcc', 'call', 'callcc'):
                todo.append(t)
            if k in ('ret', 'reti', 'jphl'):
                break
            pc += n
    return code


if __name__ == '__main__':
    rom = Rom(sys.argv[1])
    bank = int(sys.argv[2], 16)
    lo, hi = int(sys.argv[3], 16), int(sys.argv[4], 16)
    ents = [int(x, 16) for x in sys.argv[5:]]
    code = trace(rom, bank, ents, lo, hi)
    pc = lo
    while pc < hi:
        if pc in code:
            n, txt, k, t = code[pc]
            print('%04X  %s' % (pc, txt))
            pc += n
        else:
            s = pc
            while pc < hi and pc not in code:
                pc += 1
            print('%04X  db %d bytes: %s' % (s, pc - s, ' '.join('%02X' % rom.rd(bank, a) for a in range(s, min(pc, s + 24)))))
