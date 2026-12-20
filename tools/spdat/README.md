# The client's `spdat.eff` record

The Trilogy client (eqgame.exe, August 2001) builds every spell from its own `spdat.eff`: 3000 records of
608 (`0x260`) bytes, 1783 of them filled (ids 3 to 2010, with 225 gaps). Spells added after that build,
like 2018 Aegis of Bathezid from the late-2001 Chardok revamp, have no record, so the client shows no name,
cast or icon for them. This folder maps the record so that new records can be written into the empty slots.

```
python3 tools/spdat/spdat.py check                  rebuild every filled record from spells_new and compare
python3 tools/spdat/spdat.py fit 2011,2018          say whether those spells_new rows fit a client record
python3 tools/spdat/spdat.py build 2011,2018 OUT    write a copy of the client file with those records
                                                    filled from spells_new, and OUT.txt listing them
```

They read the 2001 original archived in `backups/client/spdat.eff.2001-08-22` (a last argument names
another file) and `spells_new` with SELECT. `build` only fills empty slots, and refuses every id whose
record doesn't fit (see `fit`), writing nothing.

## The client files in `backups/client/` (not in git: the repo is public)

- `spdat.eff.2001-08-22`: the Trilogy install's original file, read-only, sha256 in the `.sha256` file
  (`b5eb4cd8…6a233`).
- `spdat.eff.patched-2026-12-20`: the original plus 10 records, every era item click the spell audit
  found with a free slot below 3000: 1388 Boneshear, 1389 Knight's Blessing, 1392 Lightning_Call,
  1393 Gangrenous Touch of Zum`uul, 1395 Harvest Leaves, 2011 Essence Tap, 2012 Essence Drain,
  2013 Kylie's Venom, 2018 Aegis of Bathezid, 2881 Everlasting Breath. Its `.txt` lists them, both
  checksums and the ids still empty. Only those 10 slots differ from the original.

To install it, as the user that owns the Trilogy client folder:

```
cd "<Trilogy client folder>"
cp -p spdat.eff spdat.eff.original
cp "<eqemu-docker>/backups/client/spdat.eff.patched-2026-12-20" spdat.eff
```

Undo with `cp -p spdat.eff.original spdat.eff`.

## Layout

eqgame.exe `0x48760d` seeks `id * 0x260` and reads the record straight into the spell object, so these are
also offsets in the client's spell object. Every field is a `spells_new` column of the same name.

| Offset | Type | Field |
|---|---|---|
| `0x000` | char[32] | name |
| `0x020` | char[32] | player_1 |
| `0x040` | char[32] | teleport_zone (zone, or the pet's npc_types name) |
| `0x060` | char[64] ×5 | you_cast, other_casts, cast_on_you, cast_on_other, spell_fades |
| `0x1a0` | float ×4 | range, aoerange, pushback, pushup |
| `0x1b0` | int32 ×6 | cast_time, recovery_time, recast_time, buffdurationformula, buffduration, AEDuration |
| `0x1c8` | int16 | mana |
| `0x1ca` | int16 ×12 | effect_base_value1..12 |
| `0x1e2` | int16 ×12 | max1..12 |
| `0x1fa` | int16 ×2 | icon, memicon |
| `0x1fe` | int16 ×4 | components1..4 |
| `0x206` | int16 ×4 | component_counts1..4 |
| `0x20e` | int16 ×2 | NoexpendReagent1..2 (spells_new has 4; the client has room for 2) |
| `0x212` | uint8 ×12 | formula1..12 |
| `0x21e` | uint8 ×4 | LightType, goodEffect, Activated, resisttype |
| `0x222` | uint8 ×12 | effectid1..12 |
| `0x22e` | uint8 ×6 | targettype, basediff, skill, zonetype, EnvironmentType, TimeOfDay |
| `0x234` | uint8 | class 0, unused (always 0) |
| `0x235` | uint8 ×15 | classes1..15: level, 61 = can't use (spells_new has 255) |
| `0x244` | 16 bytes | always 0 |
| `0x254` | uint8 ×3 | CastingAnim, TargetAnim, TravelType |
| `0x257` | uint8 | always 0 |
| `0x258` | pointer | set on load: the spells.eff visual for SpellAffectIndex |
| `0x25c` | int32 | SpellAffectIndex: 0..254 is one of the 256 `spells.eff` visuals (read by `0x48a06b`); -1 none (spells_new has 255) |

The decompiled client reads class levels as `spell + 0x234 + class` (`0x41f0e7`, `0x457617`), which is how
`0x234` is known to be class 0.

Encoding rules beyond the plain types: one-byte fields store -1 as 255 (zonetype -1 = any zone); text is
cp1252; the 2001 file sometimes fills a text field to its full width with no terminating zero, but new
records keep the zero so no text runs into the next field.

## How well it matches (2026-12-20)

`check`: 1677 of the 1783 records rebuild byte for byte from `spells_new`. In the other 106, `spells_new`
was changed after 2001; the layout is not the cause:

| Field | Records | Example |
|---|---|---|
| resisttype | 52 | 58 Elementalkin: Earth: client 0, spells_new 5 (mostly pet spells) |
| pushback | 23 | 14 Strike: client 0.5, spells_new 1.0 |
| teleport_zone | 16 | 338 Cavorting Bones: client `Skeleton1`, spells_new `skel_pet_1_` |
| NoexpendReagent1/2 | 12 | 632 Greater Conjuration: Earth: client 6361 and 11567, spells_new 11567 |
| goodEffect | 6 | 359 Vampiric Embrace: client 0, spells_new 1 |
| cast_on_other | 1 | 1104: spells_new lost a `’` (stored as U+FFFD) |

## Spells the audit says era content needs

`fit` over the 80 spells in the spell audit's `choose`, `era_item_choose` and `cosmetic` buckets: 57 fit a
record using only values some 2001 spell already uses (effect types, target types, visuals, icons,
animations, formulas). That includes every era item click:

- 2011 Essence Tap (Essence Mace), 2012 Essence Drain (Essence Blade), 2013 Kylie's Venom (Dragonspine
  Rapier), 2018 Aegis of Bathezid (Regal Band of Bathezid), 2881 Everlasting Breath (Enchanted Velium
  Mask, Runed Shell Necklace, Aquatic Haunt potions);
- 1388 Boneshear, 1389 Knight's Blessing, 1392 Lightning_Call, 1393 Gangrenous Touch of Zum`uul,
  1395 Harvest Leaves: ids below 2010 whose record is empty.

Spells past 2999 (4017 Illusion: Guktan, 5221 Rage of Xyzith, 6839 Static Strike and 21 more) fit too, but
need a free id below 3000.

23 don't fit as they are: they use an effect or target type no 2001 spell uses (familiars 2553/2555,
Luclin bard songs 2602–2609 and 3681, Bind Affinity 2049, the Minion/Servant pets 4396–4403,
Bristlebane's Surprise 6897 whose base value 50000 is past int16). That a 2001 spell doesn't use a type
doesn't prove the client can't handle it: its effect code would have to be read first. Most of them are
from later expansions anyway.

## The server's side

The server must know which records the players' file has, or it drops the cast, buff and damage packets for
the added spells: `ClientLacksSpell` in the Server repo's `common/patches/trilogy_structs.h` lists the ids
the patched file adds past 2010 (`CLIENT_ADDED_SPELL_IDS`) and the ids still empty below it
(`CLIENT_EMPTY_SPELL_IDS`). Whenever a new patched file is built, update both lists to match its `.txt`.

`spdat.eff.patched-2026-12-20` was tried in game on 2026-12-20: the Regal Band of Bathezid casts Aegis of
Bathezid and keeps its charges. Players still on the 2001 file see those spells blank, as before.
