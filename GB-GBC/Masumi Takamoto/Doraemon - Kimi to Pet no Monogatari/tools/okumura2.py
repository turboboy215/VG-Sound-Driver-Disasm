"""Okumura-style LZSS binary tree, N=32, F=9, THRESHOLD=1, position 0 used as NIL.
Positions are written to the data as they are (offset = position); the decoder's ring index is position - 1."""
N, F, TH = 32, 9, 1


def encode(data, r0=1, fill=0, ge=True, init_insert=True, init_mirror=False, cmp8=False):
    NIL = 0
    ROOT = N            # roots N .. N+255
    text = [fill] * (N + F - 1)
    lson = [NIL] * (N + 256); rson = [NIL] * (N + 256); dad = [NIL] * (N + 256)
    st = {'ml': 0, 'mp': 0}

    def insert(r):
        st['ml'] = 0
        if r == NIL: return
        cmp = 1
        p = ROOT + text[r]
        rson[r] = lson[r] = NIL
        while True:
            if cmp >= 0:
                if rson[p] != NIL: p = rson[p]
                else: rson[p] = r; dad[r] = p; return
            else:
                if lson[p] != NIL: p = lson[p]
                else: lson[p] = r; dad[r] = p; return
            i = 1
            while i < F:
                cmp = text[r + i] - text[p + i]
                if cmp8: cmp = ((cmp + 128) & 0xFF) - 128
                if cmp != 0: break
                i += 1
            if i > st['ml'] or (ge and i == st['ml']):
                st['mp'] = p; st['ml'] = i
                if i >= F: break
        dad[r] = dad[p]; lson[r] = lson[p]; rson[r] = rson[p]
        dad[lson[p]] = r; dad[rson[p]] = r
        if rson[dad[p]] == p: rson[dad[p]] = r
        else: lson[dad[p]] = r
        dad[p] = NIL

    def delete(p):
        if p == NIL or dad[p] == NIL: return
        if rson[p] == NIL: q = lson[p]
        elif lson[p] == NIL: q = rson[p]
        else:
            q = lson[p]
            if rson[q] != NIL:
                while True:
                    q = rson[q]
                    if rson[q] == NIL: break
                rson[dad[q]] = lson[q]; dad[lson[q]] = dad[q]
                lson[q] = lson[p]; dad[lson[p]] = q
            rson[q] = rson[p]; dad[rson[p]] = q
        dad[q] = dad[p]
        if rson[dad[p]] == p: rson[dad[p]] = q
        else: lson[dad[p]] = q
        dad[p] = NIL

    def put(pos, c):
        text[pos] = c
        if pos < F - 1: text[pos + N] = c

    toks = []
    src = iter(data)
    r = r0 & (N - 1); s = (r - (N - F)) & (N - 1)
    ln = 0
    for c in src:
        if init_mirror: put((r + ln) & (N - 1), c)
        else: text[r + ln] = c
        ln += 1
        if ln == F: break
    if ln == 0: return toks
    if init_insert:
        for i in range(1, F + 1): insert((r - i) & (N - 1))
    insert(r)
    while True:
        if st['ml'] > ln: st['ml'] = ln
        if st['ml'] <= TH:
            st['ml'] = 1
            toks.append(('lit', text[r]))
        else:
            toks.append(('copy', st['mp'], st['ml'] - 2))
        last = st['ml']
        i = 0
        while i < last:
            c = next(src, None)
            if c is None: break
            delete(s)
            put(s, c)
            s = (s + 1) & (N - 1); r = (r + 1) & (N - 1)
            insert(r)
            i += 1
        while i < last:
            i += 1
            delete(s)
            s = (s + 1) & (N - 1); r = (r + 1) & (N - 1)
            ln -= 1
            if ln: insert(r)
        if ln <= 0: break
    return toks
