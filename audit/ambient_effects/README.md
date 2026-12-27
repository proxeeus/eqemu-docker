# Ambient effects that show nothing

Smoke, fire and sparkles placed in a zone. Checked on 2026-12-27 against the live database, the Project 2002 dump
(`P2002_Final.sql`) and the decompiled client. Nothing was tried in game.

[restore.sql](restore.sql) was **applied to the live database on 2026-12-27**; [rollback.sql](rollback.sql) undoes it, and the
table from before is in `backups/ambient-effects-2026-12-27/`. Both were first tried on a throwaway copy of
the `doors` table: 53 rows changed, a second run changed nothing, and the rollback gave the same table back.

## How they work

An effect is a door row of type 53. The client never draws its model (always `CRATEG`), but plays the effect with the number
in `door_param` there, from `spells.eff` (`0x4bd55f`, touch loop around `0x4084be`). It needs two things: a number from 1 to
255, and a door that is open when it appears (`invert_state` 1). An `incline` of 1 or 2 limits it to day or night.

## What was wrong

Before the fix: 733 rows in the zones up to Velious, 726 with the number 0, so nothing showed. Only 7 in the Great Divide were filled in.

| Zone | Rows | Source of the numbers | In restore.sql |
|---|---|---|---|
| Stonebrunt Mountains | 36 | Project 2002: same door ids, same spots | yes: 19 times 132, 17 times 142 |
| Plane of Growth | 0 of 17 | Project 2002; our database has no doors at all for this zone | yes: 17 new rows |
| Jaggedpine | 21 | Project 2002 has them | no: the 2001 client has no files for this zone, so nobody can enter it |
| 36 others | 669 blank | **none known**: Project 2002 is blank there too | no |

The largest blank zones: Skyfire 220, Burning Woods 103, Kael 53, Temple of Veeshan 32, Skyshrine 28, Crystal Caverns 24,
Necropolis 22, Veeshan's Peak 21, East Wastes 18, Great Divide 17. The spots are right, only the numbers are lost.
They can be chosen by eye in VisualEQ's Doors tab, but that would be a guess, not a restoration.

One row of the dump is left out: Plane of Growth 118, whose number is -1.

## Is anything else missing?

Checked on 2026-12-27, after the Plane of Growth waterfall was seen in game:

- No other zone that the client can enter has a number in Project 2002 that we lack.
- The first import of our database (2026-12-12) was already blank in the same places, so nothing here deleted them.
- The EQClassic dump (`eqclassic_doors.sql`, used as data only) has 743 effect rows on the same spots, every one with the number 0.
- The client starts effects at a fixed spot only from door rows of type 53. No zone or object file holds particles of its own.
- Zones with no row at all in both databases can't be judged: neither source says whether they had effects.

## What stands at the 669 blank spots

The nearest object in the client's zone file, within 25 units:

| Object | Spots | Where |
|---|---|---|
| Brazier | 111 | Kael (all 53), Temple of Veeshan 20, Crystal Caverns 9, West Wastes 8 |
| Fire, torch, lamp, spit | 79 | Warsliks Woods 12, East Cabilis 11, Firiona Vie 11 |
| Grate | 21 | East Wastes 10 |
| Steam model (`STEAM`) | 12 | Veeshan's Peak |
| Another object | 77 | Burning Woods 21, Necropolis 16, Crystal Caverns 12 |
| Nothing | 369 | Skyfire 216, Burning Woods 80, Skyshrine 28 |

This hints at smoke and flames for the first groups, but doesn't tell which number was used. By their texture names, records
100 to 105 and 115 in `spells.eff` are smoke and 130 is fire.

## For later: choose the effects by eye

Set aside on 2026-12-27; nothing was changed for it. It gives a chosen look, not a proven restoration.

1. Start with Kael: its 53 blank spots all stand on the same brazier (`KAELBRAZIER200`).
2. Back up the `doors` table, then give eight of them one effect each: `door_param` 100, 101, 102, 103, 104, 105, 115 (smoke)
   and 130 (fire), with `invert_state` 1. Restart the zone and compare them in game.
3. Use the chosen number for the other braziers, then do the same for fires, grates and the steam in Veeshan's Peak.
4. Skyfire (216) and the Burning Woods (80) have nothing at most of their spots: look at the place first.
