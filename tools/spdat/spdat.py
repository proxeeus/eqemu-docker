"""The Trilogy client's spdat.eff record, mapped against spells_new.

    python3 tools/spdat/spdat.py check [SPDAT]      rebuild every filled record from spells_new and compare
    python3 tools/spdat/spdat.py fit ID[,ID...]     say whether those spells_new rows fit a client record
    python3 tools/spdat/spdat.py build ID[,ID...] OUT   write a copy of the client file with those records
                                                    filled from spells_new, and OUT.txt listing them

Each takes the client file to read as a last argument; the default is the 2001 original archived in
backups/client/ (the install's copy may already be a patched one).

spdat.eff is 3000 records of 608 (0x260) bytes. eqgame.exe 0x48760d seeks record id * 0x260 and reads it
straight into the spell object, so every offset below is also the offset in the client's spell object.
Only one field is turned into something else on load: SpellAffectIndex (0x25c) must be 0..255 and
becomes the pointer at 0x258 into the 256 spells.eff visual entries (0x48a06b reads 0x100 * 0xae8 bytes);
any other value leaves that pointer null. Class levels are read as spell + 0x234 + class (class 1..15,
e.g. 0x41f0e7, 0x457617), so byte 0x234 is the unused class 0.

Only SELECT queries are run against the database.
"""
import csv
import hashlib
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_SPDAT = str(ROOT / "backups/client/spdat.eff.2001-08-22")   # copy of the Trilogy install's file
RECORD = 0x260
SLOTS = 3000
CANT_USE = 61          # class level the client file uses for "this class can't use it"; spells_new has 255
ENCODING = "cp1252"    # the client's text; spells_new turned one \x92 into U+FFFD (spell 1104)

# (offset, struct format or sN for a zero-padded string of N bytes, spells_new column)
LAYOUT = [
    (0x000, "s32", "name"),
    (0x020, "s32", "player_1"),
    (0x040, "s32", "teleport_zone"),
    (0x060, "s64", "you_cast"),
    (0x0a0, "s64", "other_casts"),
    (0x0e0, "s64", "cast_on_you"),
    (0x120, "s64", "cast_on_other"),
    (0x160, "s64", "spell_fades"),
    (0x1a0, "f", "range"),
    (0x1a4, "f", "aoerange"),
    (0x1a8, "f", "pushback"),
    (0x1ac, "f", "pushup"),
    (0x1b0, "i", "cast_time"),
    (0x1b4, "i", "recovery_time"),
    (0x1b8, "i", "recast_time"),
    (0x1bc, "i", "buffdurationformula"),
    (0x1c0, "i", "buffduration"),
    (0x1c4, "i", "AEDuration"),
    (0x1c8, "h", "mana"),
] + [(0x1ca + 2 * k, "h", f"effect_base_value{k + 1}") for k in range(12)] \
  + [(0x1e2 + 2 * k, "h", f"max{k + 1}") for k in range(12)] + [
    (0x1fa, "h", "icon"),
    (0x1fc, "h", "memicon"),
] + [(0x1fe + 2 * k, "h", f"components{k + 1}") for k in range(4)] \
  + [(0x206 + 2 * k, "h", f"component_counts{k + 1}") for k in range(4)] \
  + [(0x20e + 2 * k, "h", f"NoexpendReagent{k + 1}") for k in range(2)] \
  + [(0x212 + k, "B", f"formula{k + 1}") for k in range(12)] + [
    (0x21e, "B", "LightType"),
    (0x21f, "B", "goodEffect"),
    (0x220, "B", "Activated"),
    (0x221, "B", "resisttype"),
] + [(0x222 + k, "B", f"effectid{k + 1}") for k in range(12)] + [
    (0x22e, "B", "targettype"),
    (0x22f, "B", "basediff"),
    (0x230, "B", "skill"),
    (0x231, "B", "zonetype"),
    (0x232, "B", "EnvironmentType"),
    (0x233, "B", "TimeOfDay"),
] + [(0x235 + k, "B", f"classes{k + 1}") for k in range(15)] + [
    (0x254, "B", "CastingAnim"),
    (0x255, "B", "TargetAnim"),
    (0x256, "B", "TravelType"),
    (0x25c, "i", "SpellAffectIndex"),
]
# Zero in every record of the August 2001 file, never filled: 0x234 (class 0), 0x244-0x253, 0x257.
# 0x258-0x25b is the spells.eff pointer the client sets on load.


def query(sql):
    out = subprocess.run(
        ["docker", "compose", "exec", "-T", "db", "sh", "-c",
         'exec mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" -B "$MARIADB_DATABASE"'],
        input=sql, capture_output=True, text=True, cwd=ROOT, check=True).stdout
    csv.field_size_limit(10 ** 9)
    rd = csv.reader(out.splitlines(), delimiter="\t", quoting=csv.QUOTE_NONE)
    hdr = next(rd)
    return {int(r[0]): dict(zip(hdr, r)) for r in rd}


def text(v):
    return "" if v == "NULL" else v.replace("\\t", "\t").replace("\\n", "\n").replace("\\\\", "\\")


def value(row, col, fmt):
    v = row[col]
    if fmt[0] == "s":
        return text(v)
    if col.startswith("classes"):
        return CANT_USE if int(v) > 60 else int(v)
    if col == "SpellAffectIndex":
        # The 2001 file writes -1 where spells_new has 255: no spells.eff visual.
        return int(v) if 0 <= int(v) < 255 else -1
    return float(v) if fmt == "f" else int(float(v))


def encode(row, full_width=False):
    """608-byte record for one spells_new row, and the list of fields that did not fit.

    The 2001 file fills some texts to the field's full width with no terminating zero (spell 760's
    cast_on_you is 64 characters). full_width=True does the same, to rebuild that file; new records
    keep a terminating zero so no text runs into the next field."""
    rec = bytearray(RECORD)
    lost = []
    for off, fmt, col in LAYOUT:
        v = value(row, col, fmt)
        if fmt[0] == "s":
            n = int(fmt[1:])
            b = v.encode(ENCODING, "replace")
            room = n if full_width else n - 1
            if len(b) > room:
                lost.append(f"{col} is {len(b)} characters, the client holds {room}")
                b = b[:room]
            rec[off:off + len(b)] = b
            continue
        if fmt == "B" and -128 <= v < 0:
            v += 256    # one byte, -1 is 255 (zonetype -1 = any zone)
        lo, hi = {"B": (0, 255), "h": (-32768, 32767), "i": (-2 ** 31, 2 ** 31 - 1)}.get(fmt, (None, None))
        if lo is not None and not lo <= v <= hi:
            lost.append(f"{col} = {v} doesn't fit a {fmt}")
            v = max(lo, min(hi, v))
        struct.pack_into("<" + fmt, rec, off, v)
    for k in (3, 4):
        if int(row.get(f"NoexpendReagent{k}", "-1")) not in (-1, 0):
            lost.append(f"NoexpendReagent{k} = {row[f'NoexpendReagent{k}']}: the client has room for 2")
    if int(row.get("classes16", "255")) <= 60:
        lost.append("classes16 (Beastlord): the client has 15 classes")
    return bytes(rec), lost


def decode(rec):
    out = {}
    for off, fmt, col in LAYOUT:
        if fmt[0] == "s":
            out[col] = rec[off:off + int(fmt[1:])].split(b"\0")[0].decode(ENCODING, "replace")
        else:
            out[col] = struct.unpack_from("<" + fmt, rec, off)[0]
    return out


def read_spdat(path):
    data = Path(path).read_bytes()
    assert len(data) == RECORD * SLOTS, f"{path} is {len(data)} bytes, expected {RECORD * SLOTS}"
    return {i: data[i * RECORD:(i + 1) * RECORD] for i in range(SLOTS) if any(data[i * RECORD:(i + 1) * RECORD])}


def check(path):
    recs = read_spdat(path)
    rows = query(f"SELECT * FROM spells_new WHERE id IN ({','.join(map(str, recs))})")
    same, differ = 0, {}
    for i, rec in recs.items():
        built, _ = encode(rows[i], full_width=True)
        if built == rec:
            same += 1
            continue
        a, b = decode(rec), decode(built)
        for col in a:
            if a[col] != b[col]:
                differ.setdefault(col, []).append((i, rows[i]["name"], a[col], b[col]))
    print(f"{len(recs)} filled records; {same} rebuilt byte for byte from spells_new.")
    print("Fields where spells_new disagrees with the client file (id, name, client, spells_new):")
    for col, lst in sorted(differ.items(), key=lambda x: -len(x[1])):
        print(f"  {col}: {len(lst)}  e.g. {lst[:3]}")


def assess(ids, recs):
    """For each id: (spells_new row or None, slot, record, problems). Empty problems = fits a record
    using only values some 2001 spell already uses."""
    known = {k: set() for k in ("effectid", "SpellAffectIndex", "CastingAnim", "TargetAnim", "icon", "memicon",
                                "targettype", "skill", "resisttype", "buffdurationformula", "formula")}
    for rec in recs.values():
        d = decode(rec)
        for k in known:
            if k in ("effectid", "formula"):
                known[k] |= {d[f"{k}{n}"] for n in range(1, 13)}
            else:
                known[k].add(d[k])
    rows = query(f"SELECT * FROM spells_new WHERE id IN ({','.join(map(str, ids))})")
    out = []
    for i in ids:
        if i not in rows:
            out.append((i, None, "missing", None, ["not in spells_new"]))
            continue
        rec, lost = encode(rows[i])
        d = decode(rec)
        problems = [f"lost: {x}" for x in lost]
        for k, seen in known.items():
            vals = {d[f"{k}{n}"] for n in range(1, 13)} if k in ("effectid", "formula") else {d[k]}
            vals -= seen
            if vals:
                problems.append(f"not used by any 2001 spell: {k} {sorted(vals)}")
        slot = "free" if i < SLOTS and i not in recs else ("past 2999" if i >= SLOTS else "already filled")
        out.append((i, rows[i], slot, rec, problems))
    return out


def fit(ids, path):
    for i, row, slot, _, problems in assess(ids, read_spdat(path)):
        if row is None:
            print(f"{i}: not in spells_new")
            continue
        print(f"{i} {row['name']} [{slot}] {'check' if problems else 'fits'}")
        for x in problems:
            print(f"    {x}")


def build(ids, out, path):
    """Copy the client file and fill the empty slots of ids, refusing any that doesn't fit."""
    src = Path(path).read_bytes()
    recs = read_spdat(path)
    data = bytearray(src)
    added, refused = [], []
    for i, row, slot, rec, problems in assess(ids, recs):
        if slot != "free" or problems:
            refused.append((i, row["name"] if row else "?", slot, problems))
            continue
        data[i * RECORD:(i + 1) * RECORD] = rec
        added.append((i, row["name"]))
    for i, name, slot, problems in refused:
        print(f"refused {i} {name} [{slot}] {'; '.join(problems)}")
    if refused:
        sys.exit("Nothing written.")
    out = Path(out)
    out.write_bytes(data)
    digest = hashlib.sha256(data).hexdigest()
    filled = sorted(set(recs) | {i for i, _ in added})
    lines = [f"{out.name}: {len(data)} bytes, sha256 {digest}",
             f"Built from {Path(path).name}, sha256 {hashlib.sha256(src).hexdigest()}",
             f"Records added from spells_new: {len(added)}"]
    lines += [f"  {i} {name}" for i, name in added]
    lines += [f"Filled records: {len(filled)}", f"Empty ids below {filled[-1]}: "
              + ",".join(str(i) for i in range(1, filled[-1]) if i not in filled)]
    Path(str(out) + ".txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines[:3 + len(added)]))
    print(f"Wrote {out} and {out}.txt")


if __name__ == "__main__":
    args = sys.argv[1:]
    if not args or args[0] not in ("check", "fit", "build"):
        sys.exit(__doc__)
    if args[0] == "check":
        check(args[1] if len(args) > 1 else DEFAULT_SPDAT)
    elif args[0] == "fit":
        fit([int(x) for x in args[1].split(",")], args[2] if len(args) > 2 else DEFAULT_SPDAT)
    else:
        build([int(x) for x in args[1].split(",")], args[2], args[3] if len(args) > 3 else DEFAULT_SPDAT)
