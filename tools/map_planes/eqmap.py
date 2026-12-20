"""Read and write EQEmu v2 zone maps (maps/base/<zone>.map), stdlib only.

Layout mirrors Map::LoadV2 in server/zone/map.cpp:

    u32 version (0x02000000), u32 deflated_size, u32 inflated_size, zlib data
    inflated:
        u32 vert_count, ind_count, nc_vert_count, nc_ind_count,
            model_count, plac_count, plac_group_count, tile_count, quads_per_tile
        f32 units_per_vertex
        vert_count * (f32 x, y, z)          collidable main mesh
        ind_count  * u32                    triangles of the main mesh
        nc_vert_count * f32[3]              non-collidable mesh (skipped by the server)
        nc_ind_count  * u32
        models, placeables, placeable groups, terrain tiles

Only the main mesh is rewritten here. Everything after it is kept as raw bytes, so a file
that goes through read/write without edits comes back byte for byte (after recompression).
"""

import struct
import zlib

V2 = 0x02000000


class MapV2:
    def __init__(self):
        self.header = None          # the 10 header fields as read
        self.verts = []             # list of (x, y, z), main mesh
        self.indices = []           # flat list, 3 per triangle
        self.tail = b""             # nc mesh + models + placeables + tiles, untouched
        self.tail_info = {}         # counts of what the tail holds

    @property
    def tri_count(self):
        return len(self.indices) // 3

    def triangle(self, t):
        v = self.verts
        i = self.indices
        return v[i[3 * t]], v[i[3 * t + 1]], v[i[3 * t + 2]]


def read_map(path):
    with open(path, "rb") as f:
        raw = f.read()
    version, dsize, isize = struct.unpack_from("<III", raw, 0)
    if version != V2:
        raise ValueError(f"{path}: not a v2 map (version 0x{version:08x})")
    data = zlib.decompress(raw[12:12 + dsize])
    if len(data) != isize:
        raise ValueError(f"{path}: inflated {len(data)} bytes, header says {isize}")

    m = MapV2()
    hdr = struct.unpack_from("<9If", data, 0)
    m.header = list(hdr)
    vc, ic, ncv, nci, mc, pc, pgc, tc, qpt, upv = hdr
    off = 40
    flat = struct.unpack_from(f"<{vc * 3}f", data, off)
    m.verts = [flat[k:k + 3] for k in range(0, len(flat), 3)]
    off += vc * 12
    m.indices = list(struct.unpack_from(f"<{ic}I", data, off))
    off += ic * 4
    m.tail = data[off:]
    m.tail_info = dict(nc_verts=ncv, nc_inds=nci, models=mc, placeables=pc,
                       placeable_groups=pgc, tiles=tc, quads_per_tile=qpt,
                       units_per_vertex=upv)
    return m


def write_map(m, path, original_indices=None):
    """Write m. Vertices that only removed triangles used are dropped; any vertex that no
    triangle used in the original (original_indices) is kept, so an unedited map round-trips."""
    used = set(m.indices)
    if original_indices is not None:
        orig_used = set(original_indices)
        used |= {k for k in range(len(m.verts)) if k not in orig_used}
    else:
        used = set(range(len(m.verts)))
    used = sorted(used)
    remap = {old: new for new, old in enumerate(used)}
    verts = [m.verts[k] for k in used]
    inds = [remap[k] for k in m.indices]
    hdr = list(m.header)
    hdr[0] = len(verts)
    hdr[1] = len(inds)
    body = bytearray(struct.pack("<9If", *hdr))
    body += struct.pack(f"<{len(verts) * 3}f", *[c for v in verts for c in v])
    body += struct.pack(f"<{len(inds)}I", *inds)
    body += m.tail
    comp = zlib.compress(bytes(body), 9)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", V2, len(comp), len(body)))
        f.write(comp)


def parse_tail(m):
    """Walk the tail the way Map::LoadV2 does, and return placed triangles by source.

    Returns {"placeables": [...], "groups": [...], "terrain": [...]}, each a list of
    triangles ((x,y,z),(x,y,z),(x,y,z)) in map coordinates. Used only to answer where
    geometry comes from; the strip tool doesn't edit the tail.
    """
    import math
    d = m.tail
    ti = m.tail_info
    off = ti["nc_verts"] * 12 + ti["nc_inds"] * 4

    def cstr():
        nonlocal off
        end = d.index(b"\0", off)
        s = d[off:end].decode("latin-1")
        off = end + 1
        return s

    def f32(n):
        nonlocal off
        v = struct.unpack_from(f"<{n}f", d, off)
        off += 4 * n
        return v

    def u32():
        nonlocal off
        v = struct.unpack_from("<I", d, off)[0]
        off += 4
        return v

    def rot(v, rx, ry, rz):
        x, y, z = v
        # Map::RotateVertex: x, then y, then z (radians)
        y, z = y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx)
        x, z = x * math.cos(ry) + z * math.sin(ry), -x * math.sin(ry) + z * math.cos(ry)
        x, y = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz)
        return (x, y, z)

    models = {}
    for _ in range(ti["models"]):
        name = cstr()
        vc = u32()
        pc = u32()
        flat = f32(vc * 3)
        verts = [flat[k:k + 3] for k in range(0, len(flat), 3)]
        polys = []
        for _ in range(pc):
            a, b, c = struct.unpack_from("<III", d, off)
            vis = d[off + 12]
            off += 13
            polys.append((a, b, c, vis))
        models[name] = (verts, polys)

    out = {"placeables": [], "groups": [], "terrain": []}
    for _ in range(ti["placeables"]):
        name = cstr()
        x, y, z, rx, ry, rz, sx, sy, sz = f32(9)
        if name not in models:
            continue
        verts, polys = models[name]
        for a, b, c, vis in polys:
            if not vis:
                continue
            tri = []
            for k in (a, b, c):
                v = rot(verts[k], rx, ry, rz)
                v = (v[0] * sx + x, v[1] * sy + y, v[2] * sz + z)
                tri.append((v[1], v[0], v[2]))
            out["placeables"].append((name, tuple(tri)))

    # Placeable groups only appear in later-era (EQG) zones; their transform isn't
    # reproduced here. Callers that need all geometry must refuse maps that have any.
    for _ in range(ti["placeable_groups"]):
        f32(12)
        n = u32()
        for _ in range(n):
            name = cstr()
            f32(9)
            if name in models:
                out["groups"].append((name, None))

    qpt = ti["quads_per_tile"]
    upv = ti["units_per_vertex"]
    for _ in range(ti["tiles"]):
        is_flat = d[off]
        off += 1
        x, y = f32(2)
        if is_flat:
            (z,) = f32(1)
            w = qpt * upv
            out["terrain"].append(("flat", ((x, y, z), (x + w, y, z), (x + w, y + w, z))))
            out["terrain"].append(("flat", ((x, y, z), (x + w, y + w, z), (x, y + w, z))))
        else:
            flags = d[off:off + qpt * qpt]
            off += qpt * qpt
            fl = f32((qpt + 1) * (qpt + 1))
            for q in range(qpt * qpt):
                if flags[q] & 1:
                    continue
                r = q // qpt
                x1 = x + r * upv
                y1 = y + (q % qpt) * upv
                z1 = fl[q + r]
                z2 = fl[q + r + qpt + 1]
                z3 = fl[q + r + qpt + 2]
                z4 = fl[q + r + 1]
                out["terrain"].append(("quad", ((x1, y1, z1), (x1 + upv, y1, z2), (x1 + upv, y1 + upv, z3))))
                out["terrain"].append(("quad", ((x1, y1, z1), (x1 + upv, y1 + upv, z3), (x1, y1 + upv, z4))))
    out["_end"] = off
    out["_len"] = len(d)
    return out
