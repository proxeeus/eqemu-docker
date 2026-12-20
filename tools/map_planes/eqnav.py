"""Read EQEmu navmesh files (maps/nav/<zone>.nav), stdlib only.

Layout mirrors PathfinderNavmesh::Load in server/zone/pathfinder_nav_mesh.cpp:

    char[9] "EQNAVMESH", u32 version (2), u32 deflated_size, u32 inflated_size, zlib data
    inflated: u32 tile_count, dtNavMeshParams (28 bytes),
              tile_count * (u32 tile_ref, u32 data_size, Detour tile data)

Tile data is Detour's own (submodules/recastnavigation, DT_NAVMESH_VERSION 7): a 100-byte
dtMeshHeader, then verts (f32[3]), then dtPoly records (32 bytes each), then links etc.
Detour is y-up: the server hands it (x, z, y), so a nav vertex (a, b, c) is map (a, c, b).
"""

import struct
import zlib

DT_VERTS_PER_POLYGON = 6
HEADER = struct.Struct("<15i3f3f3ff")       # dtMeshHeader, 100 bytes
POLY = struct.Struct("<I6H6HHBB")           # dtPoly, 32 bytes
POLYTYPE_OFFMESH = 1


PATHING_DISABLED = 2048      # PathingPolyFlags in server/zone/pathfinder_interface.h


def read_nav(path, keep_data=False):
    """Return a list of tiles; each is a dict with header fields and 'polys'.

    A poly is a dict: verts [(x, y, z) in map coordinates], flags, area, offmesh, and
    flags_at (offset of its u16 flags in the inflated data). With keep_data, returns
    (tiles, bytearray of the inflated data) for write_nav.
    """
    with open(path, "rb") as f:
        raw = f.read()
    if raw[:9] != b"EQNAVMESH":
        raise ValueError(f"{path}: not an EQNAVMESH file")
    version, dsize, isize = struct.unpack_from("<III", raw, 9)
    if version != 2:
        raise ValueError(f"{path}: nav version {version}, expected 2")
    data = zlib.decompress(raw[21:21 + dsize])
    if len(data) != isize:
        raise ValueError(f"{path}: inflated {len(data)} bytes, header says {isize}")

    (tile_count,) = struct.unpack_from("<I", data, 0)
    off = 4 + 28
    tiles = []
    for _ in range(tile_count):
        ref, size = struct.unpack_from("<II", data, off)
        off += 8
        base = off
        td = data[off:off + size]
        off += size
        h = HEADER.unpack_from(td, 0)
        hdr = dict(magic=h[0], version=h[1], x=h[2], y=h[3], layer=h[4],
                   polyCount=h[6], vertCount=h[7])
        vc, pc = hdr["vertCount"], hdr["polyCount"]
        p = HEADER.size
        flat = struct.unpack_from(f"<{vc * 3}f", td, p)
        verts = [(flat[k], flat[k + 2], flat[k + 1]) for k in range(0, len(flat), 3)]
        p += (vc * 12 + 3) & ~3
        polys = []
        for _ in range(pc):
            rec = POLY.unpack_from(td, p)
            nv = rec[14]
            at = rec[15]
            polys.append(dict(verts=[verts[i] for i in rec[1:1 + nv]], flags=rec[13],
                              area=at & 0x3F, offmesh=(at >> 6) == POLYTYPE_OFFMESH,
                              flags_at=base + p + 28))
            p += POLY.size
        hdr["ref"] = ref
        hdr["polys"] = polys
        tiles.append(hdr)
    if off != len(data):
        raise ValueError(f"{path}: {len(data) - off} trailing bytes after the last tile")
    if keep_data:
        return tiles, bytearray(data)
    return tiles


def write_nav(data, path):
    """Write inflated nav data (as returned by read_nav(keep_data=True), edited) to path."""
    comp = zlib.compress(bytes(data), 9)
    with open(path, "wb") as f:
        f.write(b"EQNAVMESH")
        f.write(struct.pack("<III", 2, len(comp), len(data)))
        f.write(comp)


def set_flags(data, poly, flags):
    struct.pack_into("<H", data, poly["flags_at"], flags)


def poly_area_xy(verts):
    a = 0.0
    for i in range(len(verts)):
        x1, y1, _ = verts[i]
        x2, y2, _ = verts[(i + 1) % len(verts)]
        a += x1 * y2 - x2 * y1
    return abs(a) / 2
