# The client's `spdat.eff` record

The Trilogy client (eqgame.exe, August 2001) builds every spell from its own `spdat.eff`: 3000 records of
608 (`0x260`) bytes, 1783 of them filled (ids 3 to 2010, with 225 gaps). Spells added after that build,
like 2018 Aegis of Bathezid from the late-2001 Chardok revamp, have no record, so the client shows no name,
cast or icon for them. This folder maps the record so that new records can be written into the empty slots,
and single values of filled records changed where the server's spell now does something else.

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

`PATCH_SPELLS` adds 38 records, only into slots the 2001 file leaves empty:

- every era item click the spell audit found with a free slot below 3000: 1388 Boneshear, 1389 Knight's
  Blessing, 1392 Lightning_Call, 1393 Gangrenous Touch of Zum`uul, 1395 Harvest Leaves, 2011 Essence Tap,
  2012 Essence Drain, 2013 Kylie's Venom, 2018 Aegis of Bathezid, 2881 Everlasting Breath;
- the era spell scrolls (P99 wiki: Chardok Revamp, Velious and Sky Era): 1391 Dead Men Floating, 2015
  Conglaciation of Bone, 2016 Dementing Visions, 2020 Circle and 2021 Ring of Surefall Glade, the Translocates
  to Iceclad (2022), Great Divide (2023), Wakening Lands (2024) and Cobalt Scar (2025), the Great Divide (2026),
  Wakening Lands (2027) and Cobalt Scar (2028) Gates, the Rings of Great Divide (2029), Wakening Lands (2030)
  and Cobalt Scar (2031), and 2575 Abduction of Strength;
- 6839 Static Strike, Veldrak's Shortblade's proc on the P99 wiki, under id 2;
- the Velious dragons' NPC spells (P99 wiki: Velious Era): 2080 Call of the Zero (Velketor, Lendiniara,
  Dozekar, Aaryonar, Nevederia, Vyemm, Vulak`Aerr) and 2106 Gift of A'err (Vulak`Aerr);
- 6043 Firebomb (P99 wiki: Epic Quests Era), A Freed Soul's death cast in Kaesora, under id 2081;
- spells of era NPCs and traps: 2098 Nulling Void (the Dragon Necropolis traps), 2130 Horrific Force (sarnak
  caedosaur, Chardok), 2582 Desist (emerald watcher, Temple of Veeshan), 2830 Annul Self (Sontalak), 2903 Breath
  of the Shissar (Wraith of a Shissar, Plane of Fear);
- 769 Levitate Test, the area levitate the boat system's invisible dock NPCs (ZonersLevitate: the boat
  controllers and zoners of Freeport, Butcherblock, the Ocean of Tears, Timorous Deep, Oasis and the Overthere)
  cast on the players around them;
- two Velious weapon effects: 2675 Enraging Blow, the proc of the Blade of Carnage (the Avatar of War), and 2050
  Nature's Melody, the click of Tunare's dagger. The spell audit missed both until 2026-12-24, because it didn't
  follow the loot of NPCs a quest script spawns.

`OVERRIDES` in `spdat.py` changes a few `spells_new` values in the record (never in the database):

- target types later than the client: Dead Men Floating's and Nature's Melody's group v2 (41) becomes the 2001 group type 3, and the
  Translocates' 43 becomes 5, single target, as on the wiki and in the 2001 Translocates;
- Dead Men Floating's gem icon 2072, which no 2001 spell uses, becomes Dead Man Floating's 2116;
- the Velious ports keep only the destination's tooth (`NoexpendReagent1`, the old ground-spawn tooth that
  unlocked Velious travel). The client requires every no-expend reagent of a record (`0x423edb`), so the extra
  teeth `spells_new` lists would make a port ask for two or three.

`COPIES` builds a record from another spell's row, for a spell whose id is past the client's last record
(2999): Static Strike's 6839 goes in as 2, the one slot empty in both the client file and `spells_new` that the
server accepts (`IsValidSpell` refuses 1; 2714 is still the click of the Elixirs of the Beast). With no empty
slot left, a copy replaces the `spells_new` row of a later spell that nothing uses (no item, NPC or bot list,
proc, AA, trap, recourse or chained spell, nor any quest): Firebomb's 6043 goes in as 2081, which was Lesser
Grimling Leech (Luclin). The server needs the same spell under the new id: the spell audit's `repoint.sql`
starts with the SQL that copies the row (replacing the old one), then points the users at it; a quest that
casts the spell needs its id changed by hand (Kaesora's `A_Freed_Soul.pl`).

`FIXES` names fields of records the 2001 file already fills that the patched file takes from `spells_new`,
because the server's spell now does something else. Only those bytes change: the rest of the record, its
name and its id stay the 2001 ones, so `client_spells.json` and the server's lists don't change. While
`spells_new` still has the 2001 value the record is left as it is, so the client always computes what the
server does:

- 1300 Flowing Thought III, 1301 IV, 1303 VI and 1304 VII: worn mana regen (effect slot 2, SPA 15,
  `effect_base_value2` at record offset `0x1cc`) is 0 in the 2001 file. Decision A of
  `audit/worn_effects/restore_worn_effects.sql` (eqemu-docker PR #45) gives them P2002's 3, 4, 6 and 7 in
  `spells_new`, which the server's era mana regen counts (`Mob::CalcEraManaRegen`). The client computes its own
  mana tick from the largest worn SPA 15 (`0x42731c` → `0x425c48` → `0x42351a`: formula 100 is the base value,
  and a max of 0 caps nothing, as for Flowing Thought V's 5), so without the fix its mana bar jumps back on
  each server update.

From the 2001 original (sha256 `b5eb4cd8…6a233`) and the starter database the result is sha256
`e296aeeb…88c1`; with decision A applied, as on this server since 2026-12-22, it is `e1d94cfb…e573`.
Earlier lists gave `f93b78cb…` (10 records), `fa4de844…` (19), `9982261d…` (26), `0189bf08…` (27),
`580fbe4b…` (29), `f97dbbc1…` (30), `128e764a…` (35) and `076e5012…` (36, no
`FIXES`; `daed7eab…` with them).

A player gets the same file from their own copy with `./eqctl patch-client` (first-time setup, step 8
in the main README). It builds `PATCH_SPELLS` and `FIXES` (in `spdat.py`) into the client's `spdat.eff` after
checking it is the 2001 original, keeps that as `spdat.eff.original`, and refuses a file it doesn't
recognise. A file it patched before gets only what changed: the records it lacks, any record it wrote that
`PATCH_SPELLS` or `OVERRIDES` now builds differently, and any `FIXES` field that differs from `spells_new`.
So after the lists grow, or `spells_new` changes a `FIXES` field, players run the same command again; the
2026-12-22 Flowing Thought fix needs that rerun. A client folder this user can't write to (another account, another computer) gets
`backups/client/spdat.eff.patched` and the commands to put it in place instead. Either way the 2001
original is also kept as `backups/client/spdat.eff.2001-08-22`, and a `.txt` next to each built file
lists the records added, the values set in 2001 records (old → new), both checksums and the ids still empty. None of these are in git: the repo is
public and ships no game files.

To undo it, copy `spdat.eff.original` back over `spdat.eff`.

## The server's side

The server must know which records the players' file has, or it drops the cast, buff and damage packets for
the added spells: `ClientLacksSpell` in the Server repo's `common/patches/trilogy_structs.h` lists the ids
the patched file adds past 2010 (`CLIENT_ADDED_SPELL_IDS`) and the ids still empty below it
(`CLIENT_EMPTY_SPELL_IDS`). They must match `PATCH_SPELLS` in `spdat.py`: change both together. `FIXES`
only changes records the 2001 file already has, so it needs nothing there.

The first 10 records (sha256 `f93b78cb…`) were tried in game on 2026-12-20: the Regal Band of Bathezid casts
Aegis of Bathezid and keeps its charges. Players still on the 2001 file see those spells blank, as before.
