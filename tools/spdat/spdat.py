"""The Trilogy client's spdat.eff record, mapped against spells_new.

    python3 tools/spdat/spdat.py check [SPDAT]      rebuild every filled record from spells_new and compare
    python3 tools/spdat/spdat.py fit ID[,ID...]     say whether those spells_new rows fit a client record
    python3 tools/spdat/spdat.py build ID[,ID...] OUT   write a copy of the client file with those records
                                                    filled from spells_new, and OUT.txt listing them
    python3 tools/spdat/spdat.py patch-client PATH  patch a player's spdat.eff with PATCH_SPELLS and FIXES
                                                    (what ./eqctl patch-client runs; PATH is the client
                                                    folder or the spdat.eff file itself)

check, fit and build take the client file to read as a last argument; the default is the 2001 original
archived in backups/client/ (the install's copy may already be a patched one).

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
import json
import os
import shutil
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
ORIGINAL_SHA256 = "b5eb4cd8115f1b8787e734b0d1d1527fc95ead7dd0c14160db3f33df697a6233"  # 22 Aug 2001 spdat.eff
# The 2001 file's filled records (id -> name), also read by the spell audit.
CLIENT_SPELLS = ROOT / "tools/spell_audit/client_spells.json"
# The records patch-client adds: era spells the 2001 file lacks, from the late-2001 patches (Chardok revamp etc.).
# The server must know the same list: CLIENT_ADDED_SPELL_IDS (the ids past 2010) and CLIENT_EMPTY_SPELL_IDS (the
# ones below it, taken out) in the Server repo's common/patches/trilogy_structs.h. Change both together.
# Order is history: a player's file patched with an earlier list gets only what it lacks.
PATCH_SPELLS = [1388, 1389, 1392, 1393, 1395, 2011, 2012, 2013, 2018, 2881,
                # 2026-12-20, era spell scrolls (P99 wiki: Chardok Revamp, Velious and Sky Era)
                2015, 2016, 2020, 2021, 2027, 2028, 2030, 2031, 2575,
                # 2026-12-20, the same, once translated by OVERRIDES
                1391, 2022, 2023, 2024, 2025, 2026, 2029,
                # 2026-12-20, Static Strike (6839) under a free id below 3000, see COPIES
                2,
                # 2026-12-20, NPC spells of the Velious dragons (P99 wiki: Velious Era): Call of the Zero, Gift of A'err
                2080, 2106,
                # 2026-12-20, Firebomb (6043, P99 wiki: Epic Quests Era) under id 2081, see COPIES
                2081,
                # 2026-12-20, era NPCs' spells (Chardok, Plane of Fear, Velious): Nulling Void (the Dragon Necropolis
                # traps), Horrific Force (sarnak caedosaur), Desist (emerald watcher), Annul Self (Sontalak),
                # Breath of the Shissar (Wraith of a Shissar)
                2098, 2130, 2582, 2830, 2903,
                # 2026-12-20, Levitate Test: the boat dock zoners' area levitate (ZonersLevitate), an empty 2001 slot
                769,
                # 2026-12-24, Velious weapon effects: Nature's Melody (Tunare's dagger of that name) and Enraging Blow
                # (Blade of Carnage, the Avatar of War)
                2050, 2675]

# Records built from another spell's spells_new row: a spell whose id is past the client's last record (2999)
# goes into a slot that is empty in both the client file and spells_new. The server needs the same spell under
# the new id, so the spell audit writes the INSERT that copies the row (repoint.sql) and repoints its users.
# 2: the only usable such slot; 1 is refused by the server's IsValidSpell, and 2714 is still the click of the
# 14 Elixirs of the Beast. Static Strike is Veldrak's Shortblade's proc on the P99 wiki.
# With no empty slot left, a copy replaces a later spell's spells_new row that nothing uses: no item, NPC or bot
# list, proc, AA, trap, recourse or chained spell, nor any quest (not even the number). The audit's SQL replaces it.
# 2081 was Lesser Grimling Leech (Luclin). Firebomb is cast by Kaesora's A Freed Soul (A_Freed_Soul.pl).
COPIES = {2: 6839, 2081: 6043}

# spells_new values a patched record replaces, by spell id: later encodings the 2001 client doesn't have, and
# data that would make the client refuse the cast. spells_new itself is not changed (the server reads it).
_ONE_TOOTH = {"NoexpendReagent2": -1, "NoexpendReagent3": -1}
OVERRIDES = {
    # Group v2 (41, EQEmu ST_Group) is later than the client; its group type is 3 (Circle of Karana, Translocate:
    # Group). Gem icon 2072 is used by no 2001 spell, so it may not exist: use Dead Man Floating's (457).
    1391: {"targettype": 3, "memicon": 2116},
    # The Translocates are single-target (P99 wiki; the 2001 Translocate: Fay and others are type 5), not 43
    # (EQEmu ST_GroupClientAndPet).
    # Nature's Melody is a group song: 41 becomes 3 as well.
    2050: {"targettype": 3},
    2022: {"targettype": 5},
    2023: {"targettype": 5, **_ONE_TOOTH},
    2024: {"targettype": 5, **_ONE_TOOTH},
    2025: {"targettype": 5},
    # Velious travel needs the destination's tooth (the old ground spawns), which is NoexpendReagent1 in
    # spells_new. The other slots list the farther teeth of a later rule, but the client requires every
    # no-expend reagent of a record (0x423edb), so with them a port would ask for two or three teeth.
    2026: dict(_ONE_TOOTH),
    2027: dict(_ONE_TOOTH),
    2029: dict(_ONE_TOOTH),
    2030: dict(_ONE_TOOTH),
}

# Fields of 2001 records that patch-client sets to spells_new's value, by spell id: the server changed what the
# spell does. Only those bytes of the record change, so the id stays a 2001 record (client_spells.json, and nothing
# for the server's lists). The value comes from spells_new so the client computes what the server does; while
# spells_new still has the 2001 value, the record is left as it is.
# 2026-12-22, Flowing Thought III, IV, VI and VII: worn mana regen (effect 2, SPA 15) is 0 in the 2001 file; P2002
# gives 3, 4, 6 and 7, which decision A of audit/worn_effects/restore_worn_effects.sql puts in spells_new. The
# client's mana tick takes the largest worn SPA 15 (eqgame.exe 0x42731c -> 0x425c48 -> 0x42351a: formula 100 is
# the base value, and max 0 caps nothing, as for Flowing Thought V's 5).
FIXES = {1300: ["effect_base_value2"], 1301: ["effect_base_value2"],
         1303: ["effect_base_value2"], 1304: ["effect_base_value2"]}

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
    try:
        out = subprocess.run(
            ["docker", "compose", "exec", "-T", "db", "sh", "-c",
             'exec mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" -B "$MARIADB_DATABASE"'],
            input=sql, capture_output=True, text=True, cwd=ROOT, check=True).stdout
    except subprocess.CalledProcessError as e:
        sys.exit(f"Can't read the database (is the stack running? docker compose up -d):\n{e.stderr.strip()}")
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
    if row.get("id") and int(row["id"]) in OVERRIDES:
        row = {**row, **{k: str(v) for k, v in OVERRIDES[int(row["id"])].items()}}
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


def records(data, name="spdat.eff"):
    if len(data) != RECORD * SLOTS:
        sys.exit(f"{name} is {len(data)} bytes, not {RECORD * SLOTS}: not a Trilogy spdat.eff")
    return {i: data[i * RECORD:(i + 1) * RECORD] for i in range(SLOTS) if any(data[i * RECORD:(i + 1) * RECORD])}


def read_spdat(path):
    if not Path(path).is_file():
        sys.exit(f"{path} not found")
    return records(Path(path).read_bytes(), path)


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


def spell_rows(ids):
    """spells_new rows by id, COPIES built from their source row under the new id."""
    if not ids:
        return {}
    src = query(f"SELECT * FROM spells_new WHERE id IN ({','.join(str(COPIES.get(i, i)) for i in ids)})")
    out = {}
    for i in ids:
        r = src.get(COPIES.get(i, i))
        if r:
            out[i] = {**r, "id": str(i)} if i in COPIES else r
    return out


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
    rows = spell_rows(ids)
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


def patched(src, ids):
    """src with the empty slots of ids filled from spells_new, the (id, name) added, and the 2001 filled set.
    Exits, writing nothing, if any id doesn't fit (see fit)."""
    recs = records(src)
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
    return bytes(data), added, set(recs)


def field_span(col):
    """(offset, size) of a LAYOUT column in the record."""
    for off, fmt, c in LAYOUT:
        if c == col:
            return off, int(fmt[1:]) if fmt[0] == "s" else struct.calcsize("<" + fmt)
    raise KeyError(col)


def fixed(data, rows):
    """data with the FIXES fields set to spells_new's value, and (id, name, column, old, new) for each that changed.
    Only those fields' bytes change. Exits, writing nothing, if a value doesn't fit its field."""
    data = bytearray(data)
    changes = []
    for i, cols in FIXES.items():
        if i not in rows:
            sys.exit(f"{i} (FIXES) is not in spells_new. Nothing written.")
        at = i * RECORD
        built, lost = encode(rows[i], full_width=True)
        old, new = decode(data[at:at + RECORD]), decode(built)
        for col in cols:
            if any(x.startswith(col + " ") for x in lost):
                sys.exit(f"{i} {rows[i]['name']}: spells_new's {col} doesn't fit the client record. Nothing written.")
            if old[col] != new[col]:
                off, size = field_span(col)
                data[at + off:at + off + size] = built[off:off + size]
                changes.append((i, rows[i]["name"], col, old[col], new[col]))
    return bytes(data), changes


def write_with_manifest(out, data, src, src_name, added, filled_before, changes=()):
    out = Path(out)
    out.write_bytes(data)
    filled = sorted(filled_before | {i for i, _ in added})
    lines = [f"{out.name}: {len(data)} bytes, sha256 {hashlib.sha256(data).hexdigest()}",
             f"Built from {src_name}, sha256 {hashlib.sha256(src).hexdigest()}",
             f"Records added from spells_new: {len(added)}"]
    lines += [f"  {i} {name}" for i, name in added]
    if changes:
        lines += [f"Values of 2001 records set from spells_new: {len(changes)}"]
        lines += [f"  {i} {name}: {col} {old} -> {new}" for i, name, col, old, new in changes]
    shown = len(lines)
    lines += [f"Filled records: {len(filled)}", f"Empty ids below {filled[-1]}: "
              + ",".join(str(i) for i in range(1, filled[-1]) if i not in filled)]
    Path(str(out) + ".txt").write_text("\n".join(lines) + "\n")
    return lines[:shown]


def build(ids, out, path):
    """Copy the client file and fill the empty slots of ids, refusing any that doesn't fit."""
    src = Path(path).read_bytes()
    data, added, before = patched(src, ids)
    print("\n".join(write_with_manifest(out, data, src, Path(path).name, added, before)))
    print(f"Wrote {out} and {out}.txt")


def find_spdat(folder):
    """spdat.eff in folder, whatever its case (Windows folders are often SPDAT.EFF)."""
    for p in Path(folder).iterdir():
        if p.name.lower() == "spdat.eff":
            return p
    sys.exit(f"No spdat.eff in {folder}: is that the Trilogy client folder (the one with eqgame.exe)?")


def patch_client(path):
    """Give a player's client the records the server expects (PATCH_SPELLS) and spells_new's values in the FIXES
    fields of 2001 records, built from their own 2001 file.

    PATH is the client folder or a spdat.eff file: the 2001 original, or one this tool patched with an earlier
    PATCH_SPELLS or FIXES, which gets only what it lacks. A folder this user can write to is patched in place,
    keeping the original as spdat.eff.original; otherwise the patched file goes to backups/client/ with
    the commands to put it in place. The 2001 original is also archived in backups/client/."""
    path = Path(path).expanduser()
    if not path.exists():
        sys.exit(f"{path} not found. Set EQ_CLIENT_DIR in .env to the Trilogy client folder, or give the path: "
                 f"./eqctl patch-client <client folder or spdat.eff>")
    target = find_spdat(path) if path.is_dir() else path
    src = target.read_bytes()
    names = {int(k): v for k, v in json.load(open(CLIENT_SPELLS)).items()}
    original = set(names)
    expected = original | set(PATCH_SPELLS)

    is_original = hashlib.sha256(src).hexdigest() == ORIGINAL_SHA256
    recs = records(src, target)
    earlier = sorted(set(recs) - original)          # records an earlier patch-client run added
    if not is_original:
        rows = spell_rows(earlier)
        ours = (original <= set(recs) and set(earlier) <= set(PATCH_SPELLS)
                and all(decode(recs[i])["name"] == names[i] for i in original)
                and all(i in rows and decode(recs[i])["name"] == rows[i]["name"] for i in earlier))
        if not ours:
            sys.exit(f"{target} is neither the 22 August 2001 spdat.eff (sha256 {ORIGINAL_SHA256[:12]}...) nor one "
                     f"this tool patched (records past the 2001 ones: {earlier or 'none'}). "
                     "Restore the original (spdat.eff.original, if this tool made one) and run it again.")
    # Records an earlier run wrote that this PATCH_SPELLS/OVERRIDES builds differently get rewritten.
    stale = []
    if earlier:
        rows = spell_rows(earlier)
        stale = [i for i in earlier if encode(rows[i])[0] != recs[i]]
    missing = [i for i in PATCH_SPELLS if i not in recs] + stale
    if set(FIXES) - original:
        sys.exit(f"FIXES names ids the 2001 file doesn't fill: {sorted(set(FIXES) - original)}")
    fix_rows = spell_rows(list(FIXES))
    _, changes = fixed(src, fix_rows)
    if not missing and not changes:
        print(f"{target} already has the patched records ({len(PATCH_SPELLS)} added, {len(FIXES)} with values "
              "from spells_new). Nothing to do.")
        return
    if stale:
        print(f"Rewriting {len(stale)} records built differently before: {stale}")

    if is_original:
        archive = ROOT / "backups/client/spdat.eff.2001-08-22"
        archive.parent.mkdir(parents=True, exist_ok=True)
        if not archive.exists():
            shutil.copy2(target, archive)
            archive.chmod(0o444)
            print(f"Archived the 2001 original as {archive.relative_to(ROOT)}")
    else:
        lacks = len(missing) - len(stale)
        print(f"{target} was patched before with {len(earlier)} records"
              + (f"; adding the {lacks} it lacks." if lacks else "."))

    cleared = bytearray(src)
    for i in stale:
        cleared[i * RECORD:(i + 1) * RECORD] = bytes(RECORD)
    data, added, before = patched(bytes(cleared), missing)
    data, changes = fixed(data, fix_rows)
    before = set(recs)
    after = records(data)
    changed = [i for i in range(SLOTS) if src[i * RECORD:(i + 1) * RECORD] != data[i * RECORD:(i + 1) * RECORD]]

    def outside_fixes(b, i):
        rec = bytearray(b[i * RECORD:(i + 1) * RECORD])
        for col in FIXES[i]:
            off, size = field_span(col)
            rec[off:off + size] = bytes(size)
        return rec
    fixed_ids = sorted({i for i, *_ in changes})
    if (set(after) != expected or sorted(changed) != sorted(missing + fixed_ids)
            or any(outside_fixes(src, i) != outside_fixes(data, i) for i in fixed_ids)):
        sys.exit("The patched file doesn't hold exactly the 2001 records plus PATCH_SPELLS, with only the FIXES "
                 "fields changed in 2001 records. Nothing written.")

    if os.access(target.parent, os.W_OK) and os.access(target, os.W_OK):
        backup = target.with_name(target.name + ".original")
        if is_original and not backup.exists():
            shutil.copy2(target, backup)
        lines = write_with_manifest(target, data, src, target.name, added, before, changes)
        Path(str(target) + ".txt").unlink()   # no extra file in the client folder
        print("\n".join(lines))
        undo = (f" To undo: cp -p \"{backup}\" \"{target}\"" if backup.exists()
                else " (the 2001 original is in backups/client/spdat.eff.2001-08-22)")
        print(f"Patched {target}.{undo}")
        return

    out = ROOT / "backups/client/spdat.eff.patched"
    print("\n".join(write_with_manifest(out, data, src, target.name, added, before, changes)))
    folder = target.parent
    print(f"\n{folder} isn't writable by this user, so the patched file is {out.relative_to(ROOT)}.")
    print("Put it in place as the user who owns the client folder (or copy it to the PC with the client):")
    print(f'  cd "{folder}"')
    if is_original:
        print(f"  cp -p {target.name} {target.name}.original")
    print(f'  cp "{out}" {target.name}')


if __name__ == "__main__":
    args = sys.argv[1:]
    if not args or args[0] not in ("check", "fit", "build", "patch-client"):
        sys.exit(__doc__)
    if args[0] == "patch-client":
        if len(args) < 2 or not args[1]:
            sys.exit("usage: spdat.py patch-client <client folder or spdat.eff>")
        patch_client(args[1])
        sys.exit(0)
    if args[0] == "check":
        check(args[1] if len(args) > 1 else DEFAULT_SPDAT)
    elif args[0] == "fit":
        fit([int(x) for x in args[1].split(",")], args[2] if len(args) > 2 else DEFAULT_SPDAT)
    else:
        build([int(x) for x in args[1].split(",")], args[2], args[3] if len(args) > 3 else DEFAULT_SPDAT)
