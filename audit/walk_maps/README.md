# Walk map check, all zones (2026-12-27)

NPCs find their way around walls and hills with a walk map: one `.nav` file per zone in `content/maps/nav`.
This checks every zone that has spawns against the zone's own ground. The check itself changed nothing.
**Afterwards the ten zones that needed it got new walk maps**, see the next section. The database was not touched.

181 of 183 zones with spawns were measured; 125 of them are zones up to Velious.

| Zones up to Velious | |
|---|---|
| Needs fixing | 10 |
| Minor | 48 |
| Fine | 65 |
| Could not be judged | 2 (`kedge`, `nedaria`) |

`qrgtoqrg` and `zonename` are junk entries without any zone files. The other 56 zones are later than Velious.

Where an NPC stands off the walk map, or has no way to where it wants to go, the server moves it in a straight
line, through walls, floors and hills if they are in between. That is the harm in every zone below. Places are
database x, y, z; `/loc` in game shows y first, then x.

## The ten new walk maps (installed 2026-12-27, untested in game)

The new files are in [proxeeus/maps#3](https://github.com/proxeeus/maps/pull/3). The old ones are in `backups/walk-maps-2026-12-27/` on the Mac. The numbers in the other sections, `zones.csv` and `details.json`
are from before. A zone picks its new map up when it starts.

| Zone | NPCs off, before and after | Patrol stretches mended / broken | How it was built |
|---|---|---|---|
| `highpass` | 120 -> 0 | 622 / 0 | normal settings |
| `firiona` | 11 -> 1 | 291 / 2 | normal, then the open sea floor switched off |
| `rivervale` | 17 -> 0 | 7 / 0 | normal |
| `dalnir` | 20 -> 0 | 0 / 0 | finer, old links kept |
| `trakanon` | 7 -> 0 | 116 / 0 | normal |
| `steamfont` | 6 -> 1 | 28 / 0 | normal |
| `paw` | 10 -> 0 | 0 / 0 | normal, old links kept |
| `akanon` | 9 -> 1 | 20 / 0 | finer, old link kept |
| `swampofnohope` | 31 -> 0 | 136 / 0 | normal |
| `airplane` | 10 -> 1 | 1 / 0 | cell 2, radius 2, high climb; low climb on two islands |

Besides the measuring above, `builder/routes.cpp` compared about 40,000 patrol stretches and chases between NPCs on the old
and new maps. That caught two builds that looked good but were not, and both were made differently:

- `firiona`: with the sea floor covered, dock guards walked along the bottom of the sea, up to 1,600 units to get 30 units
  away. Only the two ponds, the bay the guards patrol and the drachnid's cliff keep new low ground.
- `airplane`: the normal build cut off the raised part of one island. High climb keeps it connected, but hides the floors the ten NPCs
  stand on, so each island uses the setting that suits it. No new links: the server makes NPCs blink across those.

What is a little worse than before: one drachnid patrol in `firiona` (grid 1) loses a stretch up a cliff; one orc fanatic's ledge in `highpass`
(213, -874, 42) is cut off; some NPCs in `akanon` near (-820, 1299, -37) walk about 200 units further; two undine spirits in `airplane`
have no way out of their top room (the old map put them on the wrong floor); five short fish patrols in `rivervale` swim straight.

## Needs fixing, worst first

"NPCs off" = spawns that stand off the walk map or on a piece cut off from the rest.
"Patrols" = stretches between two patrol points that have no way because of the walk map.

| Zone | NPCs off | Patrols | What is wrong, where, and who suffers | A scratch rebuild |
|---|---|---|---|---|
| `highpass` Highpass Hold | 120 of 126 | 620 of 647 | The walk map lies on top of the ceilings instead of on the floor: 93 % of the ground has none. Guards, citizens, smugglers, orcs, gnolls and PlayerBots all walk without one. Patrols mostly look right anyway (only 28 stretches cut through something), but anything that chases or flees goes through walls. | mends all of it |
| `firiona` Firiona Vie | 11 of 586 | 265 of 2447 | Two froglok ponds have no walk map: around (-302, 1686, -167) and (359, 1669, -160). Froglok warriors, knights and shamans, and lampreys; 68 stretches in the zone cut through ground, 5 after a rebuild. | mends it, breaks 2 stretches of one drachnid patrol (grid 1) |
| `rivervale` Rivervale | 17 of 161 | 8 of 809 | The north-east quarter with its homes is cut off at the bridge, about (-257, 250, -1). Halfling mothers, young halflings, sages and deputies there can't walk to the rest of town. | mends it |
| `dalnir` Crypt of Dalnir | 20 of 152 | 1 of 1011 | The lowest level is cut off at an open passage, about (-906, 116, -83). Goos, coerced prisoners and kly cultists chase in straight lines out of there. | normal settings don't help, finer ones mend all 20 |
| `trakanon` Trakanon's Teeth | 7 of 365 | 77 of 2630 | The ground is broken into 3,700 loose crumbs. Cockatrices, spectral keepers, bloodthorns and frogloks; 83 of 96 wandering NPCs are touched. | mends the spawns and most patrols; wandering twice as good |
| `steamfont` Steamfont Mountains | 6 of 341 | 26 of 3042 | Eleven pits have no walk map, such as (1527, -1549, -202), (103, -1092, -210) and (1314, -1437, -191). Rogue clockworks, kobold scouts, coyotes, earth elementals; 57 of 110 wandering NPCs are touched, partly by steep hills. | mends the pits; wandering twice as good |
| `paw` Splitpaw | 10 of 166 | 0 of 372 | One room, around (132, 1393, -1), has no walk map: two tiles are missing from the file. Ten gnolls live there. | mends it, but drops the file's 14 hand-made links |
| `akanon` Ak'Anon | 9 of 233 | 3 of 3382 | Two small rooms are cut off, at (-467, 908, -32) and (-125, 754, -16). A few merchants and clockworks. | normal settings mend 9 stretches but push 2 more NPCs off; finer ones mend 8 of the 9 NPCs and 20 stretches |
| `swampofnohope` Swamp of No Hope | 31 of 525 | 78 of 972 | The islands are covered in 2,700 loose crumbs. Froglok skippers, skeletons, mosquitoes and leeches; 84 of 89 wandering NPCs are touched. Many NPCs but little to see: the straight lines run over open ground. | mends it |
| `airplane` Plane of Sky | 10 of 76 | 0 of 5 | The walk map was made for giants (very coarse) and stops short of the island edges. Four greater sphinxes, two undine spirits, Gorgalosk and three others stand past its edge. Little harm, the islands are open. | mends it |

The last column is about the first scratch rebuilds, not the installed maps. Finer settings = cell 0.4, height 0.2, radius 0.8, tile 1024.

## Don't rebuild everything

A rebuild with the normal settings makes these zones **worse** than they are now: `jaggedpine` (147 stretches,
90 spawns), `overthere` (124, 37), `frontiermtns` (75, 6), `kaladimb` (71, 5), `frozenshadow` (38, 0),
`gukbottom` (32, 0), `mischiefplane` (0, 26), `greatdivide` (8, 16), `guktop` (23, 0), `runnyeye` (18, 1),
`kithicor` (12, 0), `butcher` (10, 1, though its wandering gets better: 46 % to 19 % bad spots). About 15 others lose one to
six. Mend single zones and measure each one before and after.

A rebuild also drops hand-made links and switched-off areas. `hole`, `guktop`, `kael` and `sirens` have over a
hundred links, `lavastorm` has 1,325 switched-off pieces.

## Red spots that are not the walk map's fault

These zones look bad in VisualEQ, but their walk map covers all the ground NPCs can get to. The wander areas are
drawn over cliffs, mountain tops and tree tops, so NPCs pick spots nobody can walk to. The fix is a smaller wander area.
In `lavastorm` about half of the bad spots are on a hidden floor under the ground instead.

| Zone | Wandering NPCs with over 5 % bad spots | Spots without a way | Walks through a hill or off an edge |
|---|---|---|---|
| `butcher` | 224 of 224 | 46 % | 13 % |
| `lavastorm` | 13 of 13 | 30 % | 4 % |
| `kithicor` | 175 of 177 | 15 % | 11 % |
| `emeraldjungle` | 54 of 64 | 8 % | 1 % |
| `wakening` | 87 of 116 | 7 % | 0 % |
| `feerrott` | 94 of 135 | 7 % | 1 % |
| `frontiermtns` | 34 of 88 | 5 % | 1 % |
| `skyfire` | 29 of 75 | 5 % | 1 % |
| `tox` | 50 of 237 | 4 % | 0 % |
| `fieldofbone` | 67 of 289 | 4 % | 1 % |
| `warslikswood` | 35 of 179 | 3 % | 1 % (and 2 % of spots have no ground at all) |

`skyfire` (154), `emeraldjungle` (114), `jaggedpine` (97), `gfaydark` (92) and `frontiermtns` (87) have the most patrol
stretches that cut through ground or step off an edge. There it is nearly always the patrol points, not the map.

## Minor

One to a dozen NPCs or patrol stretches touched. Those worth knowing:

- `eastwastes`: a very large hole at (5844, -6404, -305), but only 2 NPCs in it. A rebuild mends it and breaks nothing.
- `warslikswood`: 13 spawns on steep ground gain a walk map in a rebuild, and nothing breaks.
- `nektulos`: one hole at (681, -1509, -138); a young kodiak (grid 55) and a tree snake (grid 98) cross it. A rebuild mends 4 stretches and breaks 4.
- `southkarana` (1142, 276, -3) and `greatdivide` (-257, -8175, -944): one hole, one NPC each.
- `grobb`: 5 named NPCs on a platform that is upside down in the zone file; a rebuild can't see it either.
- `cabeast`: 12 stretches, `gfaydark`: 13, `skyfire`, `jaggedpine`, `neriakb`: 8 each.
- `commons`, rebuilt today, is good: from 17 large holes to none. One giant spider (grid 68) still has 2 bad stretches near (2590, -493).

The rest are in `zones.csv`, column `verdict`.

## Later than Velious

The 2001 client can't enter these, so they are not ranked. The worst: `paludal` (57 % of the ground without a walk map,
28 missing tiles), `provinggrounds` (60 %), `draniksscar` (59 %), `bazaar` (50 %), `fungusgrove` (38 %), and cut-off rooms in
`vexthal`, `veksar`, `dulak`, `ssratemple` and `bothunder`.

## Odd build settings in the files

`airplane` cell 2, radius 9.1, climb 61.5 (does harm, see above). `southkarana` climb 11.8, `frontiermtns` climb 9.6,
`dreadlands` height 9, `gukbottom` height 0.4 and radius 0: no harm found.

## How it was measured

`navcheck.cpp` makes its own model of the ground from the zone's geometry, without using the walk map, and compares
the two. Ground counts when it is no steeper than 50 degrees, has 6 units of headroom, and can be reached from where NPCs
live. It then asks the walk map for ways as the server does, with the server's own copy of the path library:
45,879 spawns, 170,574 patrol stretches, and 100 random walks for every wandering NPC.

How that was checked:

- **`commons` as a known case**: the old file shows 17 large holes and 2.1 % of the ground without a walk map, the new file none. An earlier, separate measurement of the old file gave 15 holes and 3.6 %.
- **A second way**: a small plain Python script looked up floor and walk map heights at the holes in `highpass`, `firiona`, `steamfont`, `paw`, `nektulos`, `southkarana`, `greatdivide` and `eastwastes`, and agreed.
- **Other slope limit**: with 60 instead of 50 degrees the order of 20 compared zones stays the same.
- **By hand**: the worst results were looked at one by one. That removed false alarms: ceilings counted as floors, mountain tops nobody can reach, land across water.
- **Coordinates**: with x and y swapped, only 38 instead of 150 of 159 `commons` spawns stand on ground.

What it can't tell:

- It is a calculation. Nobody watched these NPCs in the game.
- Spawns, patrols and wander areas come from the shared database copy of 2026-12-26, not the live one. Later changes are missing.
- Fliers, swimmers, boats, doors, lifts and movement by quest scripts are left out. In `kedge` everything swims; `timorous` and `erudsxing` are judged on their land part only.
- A spawn point is judged by the NPC that appears there most often.
- `kael` is less sure than the rest: most of its giants are stored well above the floor.
- A few "large holes" in `blackburrow`, `mistmoore`, `runnyeye`, `hole` and `freportw` are the tops of ceilings and don't matter.

## Files

- `zones.csv`: all numbers for all zones, with a verdict. The `rebuilt_` columns are the scratch rebuild with normal settings.
- `details.json`: per zone the holes, spawns, patrol stretches and wandering NPCs behind the numbers.
- Scripts, in order: `load_dump.py` (database dump to SQLite), `npc_lists.py` (one NPC list per zone), `build.sh` (compiles `navcheck.cpp`),
  `run_all.sh` (measures every zone, about two minutes), `summarize.py` (writes the two data files). Each starts with how to call it.
- `builder/`: the walk map builder and its helpers; `builder/build.sh` says how to use them.
  `zone_map`, `module_navigation*` and `rc_chunky_tri_mesh` come from proxeeus/zone-utilities (GPL 2; the last one from Recast, zlib licence), cut down to run without a window.
