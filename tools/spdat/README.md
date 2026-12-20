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

## The patched file

`PATCH_SPELLS` adds 19 records, only into slots the 2001 file leaves empty:

- every era item click the spell audit found with a free slot below 3000: 1388 Boneshear, 1389 Knight's
  Blessing, 1392 Lightning_Call, 1393 Gangrenous Touch of Zum`uul, 1395 Harvest Leaves, 2011 Essence Tap,
  2012 Essence Drain, 2013 Kylie's Venom, 2018 Aegis of Bathezid, 2881 Everlasting Breath;
- the era spell scrolls (P99 wiki: Chardok Revamp, Velious and Sky Era) whose spell fits a 2001 record as it
  is: 2015 Conglaciation of Bone, 2016 Dementing Visions, 2020 Circle of Surefall Glade, 2021 Ring of Surefall
  Glade, 2027 Wakening Lands Gate, 2028 Cobalt Scar Gate, 2030 Ring of Wakening Lands, 2031 Ring of Cobalt
  Scar, 2575 Abduction of Strength.

From the 2001 original (sha256 `b5eb4cd8…6a233`) and the starter database the result is sha256
`fa4de844…17c2`. The first 10 alone gave `f93b78cb…54deb7`.

A player gets the same file from their own copy with `./eqctl patch-client` (first-time setup, step 8
in the main README). It builds `PATCH_SPELLS` (in `spdat.py`) into the client's `spdat.eff` after
checking it is the 2001 original, keeps that as `spdat.eff.original`, and refuses a file it doesn't
recognise. A file it patched before with a shorter `PATCH_SPELLS` gets only the records it lacks, so after
the list grows, players run the same command again. A client folder this user can't write to (another account, another computer) gets
`backups/client/spdat.eff.patched` and the commands to put it in place instead. Either way the 2001
original is also kept as `backups/client/spdat.eff.2001-08-22`, and a `.txt` next to each built file
lists the records added, both checksums and the ids still empty. None of these are in git: the repo is
public and ships no game files.

To undo it, copy `spdat.eff.original` back over `spdat.eff`.

## The server's side

The server must know which records the players' file has, or it drops the cast, buff and damage packets for
the added spells: `ClientLacksSpell` in the Server repo's `common/patches/trilogy_structs.h` lists the ids
the patched file adds past 2010 (`CLIENT_ADDED_SPELL_IDS`) and the ids still empty below it
(`CLIENT_EMPTY_SPELL_IDS`). They must match `PATCH_SPELLS` in `spdat.py`: change both together.

The first 10 records (sha256 `f93b78cb…`) were tried in game on 2026-12-20: the Regal Band of Bathezid casts
Aegis of Bathezid and keeps its charges. Players still on the 2001 file see those spells blank, as before.
