#!/usr/bin/env python3
"""Pure-Python CHM reader (ITSF/ITSP directory + MSCompressed LZX section).
Usage: python3 -I chmread.py FILE.chm OUTDIR
Extracts every file in the CHM into OUTDIR (paths kept)."""
import os, struct, sys, time

def encint(b, p):
    v = 0
    while True:
        c = b[p]; p += 1
        v = (v << 7) | (c & 0x7f)
        if not c & 0x80:
            return v, p

def read_dir(data):
    assert data[:4] == b'ITSF', 'not ITSF'
    ver = struct.unpack_from('<I', data, 4)[0]
    s0off, s0len, s1off, s1len = struct.unpack_from('<4Q', data, 0x38)
    content = struct.unpack_from('<Q', data, 0x58)[0] if ver >= 3 else s1off + s1len
    d = s1off
    assert data[d:d+4] == b'ITSP'
    hlen = struct.unpack_from('<I', data, d+8)[0]
    chunk = struct.unpack_from('<I', data, d+0x10)[0]
    first, last = struct.unpack_from('<ii', data, d+0x20)
    nchunks = struct.unpack_from('<I', data, d+0x2c)[0]
    base = d + hlen
    entries = {}
    for i in range(nchunks):
        c = base + i*chunk
        if data[c:c+4] != b'PMGL':
            continue
        free = struct.unpack_from('<I', data, c+4)[0]
        end = c + chunk - free
        p = c + 20
        while p < end:
            n, p = encint(data, p)
            name = data[p:p+n].decode('utf-8', 'replace'); p += n
            sec, p = encint(data, p)
            off, p = encint(data, p)
            ln, p = encint(data, p)
            entries[name] = (sec, off, ln)
    return content, entries

# ---------------- LZX ----------------
EXTRA = [0]*52; POSBASE = [0]*52
j = 0
for i in range(0, 51, 2):
    EXTRA[i] = j; EXTRA[i+1] = j
    if i != 0 and j < 17: j += 1
j = 0
for i in range(51):
    POSBASE[i] = j; j += 1 << EXTRA[i]
SLOTS = {15: 30, 16: 32, 17: 34, 18: 36, 19: 38, 20: 42, 21: 50}

def build(lens):
    maxl = max(lens) if lens else 0
    if maxl == 0:
        return None, 0
    tbl = [0] * (1 << maxl)
    code = 0
    for L in range(1, maxl+1):
        for s, l in enumerate(lens):
            if l == L:
                sh = maxl - L
                st = code << sh
                n = 1 << sh
                tbl[st:st+n] = [(s << 5) | L] * n
                code += 1
        code <<= 1
    return tbl, maxl

class Bits:
    def __init__(self, raw):
        self.raw = raw
        sw = bytearray(len(raw) + 16)
        n = len(raw) & ~1
        sw[0:n:2] = raw[1:n:2]
        sw[1:n:2] = raw[0:n:2]
        self.sw = bytes(sw)
        self.pos = 0

def lzx_decompress(raw, out_len, window, reset_blocks, reset_table, frame=0x8000):
    wbits = window.bit_length() - 1
    nslots = SLOTS[wbits]
    nmain = 256 + nslots * 8
    B = Bits(raw); sw = B.sw
    fb = int.from_bytes
    out = bytearray()
    pos = 0
    nframes = (out_len + frame - 1) // frame
    intel = False
    for fi in range(nframes):
        if fi % reset_blocks == 0:
            want = reset_table[fi] * 8 if fi < len(reset_table) else pos
            if fi and want != pos:
                print('warn: frame %d bitpos %d != reset %d' % (fi, pos, want), file=sys.stderr)
            pos = want
            mainlens = [0] * nmain; lenlens = [0] * 249
            R0 = R1 = R2 = 1
            block_rem = 0
            gstart = len(out)
            # intel header
            v = (fb(sw[pos>>3:(pos>>3)+4], 'big') >> (31 - (pos & 7))) & 1; pos += 1
            if v:
                intel = True
                pos += 32
                print('warn: intel E8 flag set at frame', fi, file=sys.stderr)
        fend = min(len(out) + frame, out_len)
        while len(out) < fend:
            if block_rem == 0:
                def rb(n):
                    nonlocal pos
                    v = (fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - n)) & ((1 << n) - 1)
                    pos += n
                    return v
                btype = rb(3)
                block_rem = (rb(16) << 8) | rb(8)
                def readlens(lens, a, b):
                    nonlocal pos
                    pl = [rb(4) for _ in range(20)]
                    pt, pm = build(pl)
                    def ps():
                        nonlocal pos
                        e = pt[(fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - pm)) & ((1 << pm) - 1)]
                        pos += e & 31
                        return e >> 5
                    x = a
                    while x < b:
                        z = ps()
                        if z == 17:
                            y = rb(4) + 4
                            for k in range(y): lens[x+k] = 0
                            x += y
                        elif z == 18:
                            y = rb(5) + 20
                            for k in range(y): lens[x+k] = 0
                            x += y
                        elif z == 19:
                            y = rb(1) + 4
                            z = ps()
                            z = (lens[x] - z) % 17
                            for k in range(y): lens[x+k] = z
                            x += y
                        else:
                            lens[x] = (lens[x] - z) % 17
                            x += 1
                if btype == 2:
                    al = [rb(3) for _ in range(8)]
                    at, am = build(al)
                if btype in (1, 2):
                    readlens(mainlens, 0, 256)
                    readlens(mainlens, 256, nmain)
                    mt, mm = build(mainlens)
                    readlens(lenlens, 0, 249)
                    lt, lm = build(lenlens)
                elif btype == 3:
                    if pos & 15 == 0:
                        pos += 16
                    else:
                        pos = (pos + 15) & ~15
                    bp = pos >> 3
                    R0, R1, R2 = struct.unpack_from('<3I', raw, bp)
                    bp += 12
                    pos = bp * 8
                else:
                    raise ValueError('bad block type %d at frame %d' % (btype, fi))
            run = min(block_rem, fend - len(out))
            if btype == 3:
                bp = pos >> 3
                out += raw[bp:bp+run]
                bp += run
                block_rem -= run
                if block_rem == 0 and (bp & 1):
                    bp += 1
                pos = bp * 8
                continue
            target = len(out) + run
            aligned = btype == 2
            while len(out) < target:
                e = mt[(fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - mm)) & ((1 << mm) - 1)]
                pos += e & 31
                s = e >> 5
                if s < 256:
                    out.append(s)
                    continue
                s -= 256
                ml = s & 7
                if ml == 7:
                    e = lt[(fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - lm)) & ((1 << lm) - 1)]
                    pos += e & 31
                    ml += e >> 5
                ml += 2
                slot = s >> 3
                if slot == 0:
                    off = R0
                elif slot == 1:
                    off = R1; R1 = R0; R0 = off
                elif slot == 2:
                    off = R2; R2 = R0; R0 = off
                else:
                    ex = EXTRA[slot]
                    off = POSBASE[slot] - 2
                    if aligned:
                        if ex > 3:
                            n = ex - 3
                            off += ((fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - n)) & ((1 << n) - 1)) << 3
                            pos += n
                            e = at[(fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - am)) & ((1 << am) - 1)]
                            pos += e & 31; off += e >> 5
                        elif ex == 3:
                            e = at[(fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - am)) & ((1 << am) - 1)]
                            pos += e & 31; off += e >> 5
                        elif ex > 0:
                            off += (fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - ex)) & ((1 << ex) - 1)
                            pos += ex
                        else:
                            off = 1
                    else:
                        if ex:
                            if ex > 24:
                                hi = (fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - 16)) & 0xffff; pos += 16
                                lo = (fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - (ex-16))) & ((1 << (ex-16)) - 1); pos += ex - 16
                                off += (hi << (ex-16)) | lo
                            else:
                                off += (fb(sw[pos>>3:(pos>>3)+4], 'big') >> (32 - (pos & 7) - ex)) & ((1 << ex) - 1)
                                pos += ex
                    R2 = R1; R1 = R0; R0 = off
                st = len(out) - off
                if st < gstart:
                    raise ValueError('offset before reset at frame %d' % fi)
                if off >= ml:
                    out += out[st:st+ml]
                else:
                    for k in range(ml):
                        out.append(out[st+k])
            over = len(out) - target
            block_rem -= run
            if over > 0:
                block_rem -= over
        if len(out) != fend:
            raise ValueError('frame %d overrun %d' % (fi, len(out) - fend))
        # realign to 16 bits at end of frame
        pos = (pos + 15) & ~15
    if intel:
        print('warn: E8 translation not applied', file=sys.stderr)
    return bytes(out)

def main():
    src, outdir = sys.argv[1], sys.argv[2]
    t = time.time()
    data = open(src, 'rb').read()
    content, ent = read_dir(data)
    def sec0(name):
        s, o, l = ent[name]
        return data[content+o:content+o+l]
    cd = sec0('::DataSpace/Storage/MSCompressed/ControlData')
    _, sig, ver, rint, wsize, wpr = struct.unpack_from('<I4s4I', cd, 0)
    assert sig == b'LZXC'
    if ver == 2:
        rint *= 0x8000; wsize *= 0x8000
    rt = sec0('::DataSpace/Storage/MSCompressed/Transform/{7FC28940-9D31-11D0-9B27-00A0C91E9C7C}/InstanceData/ResetTable')
    rver, nent, esz, rhdr, ulen, clen, blen = struct.unpack_from('<4I3Q', rt, 0)
    table = list(struct.unpack_from('<%dQ' % nent, rt, rhdr))
    reset_blocks = max(1, rint // blen) if rint >= blen else 1
    print('window=%#x resetint=%#x wpr=%d ulen=%d clen=%d blen=%#x entries=%d reset_blocks=%d' %
          (wsize, rint, wpr, ulen, clen, blen, nent, reset_blocks), file=sys.stderr)
    comp = sec0('::DataSpace/Storage/MSCompressed/Content')
    unc = lzx_decompress(comp, ulen, wsize, reset_blocks, table, blen)
    n = 0
    for name, (s, o, l) in ent.items():
        if name.endswith('/') or not name.startswith('/'):
            continue
        blob = data[content+o:content+o+l] if s == 0 else unc[o:o+l]
        p = os.path.join(outdir, name.lstrip('/'))
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, 'wb') as f:
            f.write(blob)
        n += 1
    print('extracted %d files in %.1fs' % (n, time.time() - t), file=sys.stderr)

if __name__ == '__main__':
    main()
