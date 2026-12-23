# Raid audit: bosses and trash, Classic to Velious

**Applied to the live database on 2026-12-23, all blocks (902 changes, 619 NPCs).** Regeneration was not touched. The values below are from before. 89 raid boss rows, and 1209 trash and minor named (level 45 and up) in 15 raid zones, compared with the P99 wiki (the offline copy) and P2002; boss AC from the TAKP / Torven guideline. Made on 2026-12-23 by `python3 tools/raid_bosses/raid_bosses.py`, which only reads. Bosses and mobs that only a script or a quest spawns (the Ring War, the Idol of Rallos Zek, Garzicor's Wraith, Bristlebane, Ragefire and others) are on a list by hand; there may be more of them.

- [raid_bosses.sql](raid_bosses.sql): the changes. [undo.sql](undo.sql): puts the old values back from the backup table that raid_bosses.sql makes. [rollback.sql](rollback.sql): the same without that table, every old value is in the file.
- Running the tool again after the SQL has been applied overwrites these files with the new values as the old ones: get them back from git.
- [bosses.csv](bosses.csv), [trash.csv](trash.csv): every value from every source, for each mob.

## Summary

| Block | What | Rows |
|--:|---|--:|
| 1 | Boss AC, from the TAKP / Torven guideline (Cazic Thule: the wiki) | 56 |
| 2 | Boss HP: the wiki and P2002 agree | 22 |
| 3 | Trash HP: P2002 has the same mob at the same level, and the wiki is within 12% of it | 88 |
| 4 | Missing special abilities that the wiki and P2002 both have | 53 |
| 5 | Trash HP: mobs whose other levels are not documented; all levels of a mob change together | 187 |
| 7a | Boss melee, hits and delay of the six bosses slower than 20 (the wiki; four delays from P2002) | 6 |
| 6 | Boss HP: the wiki is clear, P2002 differs or has nothing; Cazic Thule goes to the wiki's level | 5 |
| 7b | Boss melee, the others, from the wiki alone: hits, delay and attacks a round belong together | 52 |
| 8 | Trash hits, from the wiki alone, where its average hit is 1.5 times ours or more, or two thirds or less | 73 |
| 9 | Missing special abilities, from the wiki alone | 191 |
| 10 | Triple attack (6): added where the wiki has 3 attacks a round, removed where it has 2 | 59 |
| 11 | The triple attack setting: after block 10, on a server built with proxeeus/Server#145 and #146 | 1 |
| 12 | Quad (7) and dual wield (8) against the wiki's attacks a round: after block 11 | 25 |
| 13 | Trash HP, from the wiki alone: mobs with twice its HP or more that blocks 3 and 5 leave, with their other levels | 84 |

Every block is on since 2026-12-23, on the user's word. Start a server built with proxeeus/Server#145 and #146 before applying: an older one has no triple attack, and it deletes the setting of block 11 when it starts.

Cazic Thule follows the wiki, on the user's word: level 63 → 70, AC, HP, hits and delay. HP regeneration is not touched, on any mob. P2002 has the same level, AC, HP, hits and delay. At level 70 a level 60 raider resists his spells less often.

## What each source is good for

- **P2002: HP and yes/no abilities only.** Its rules are those of an older combat model: NPC hit chance capped at 75%, `NPCACFactor` 2.25, other AC softcaps. None of these rules exist here. Its AC, delay and damage were tuned for that, so they are not used, except for the delay of a few bosses that are far too slow here (see Attack delay).
- **The wiki: seen on P99, under P99's formulas.** The same warning holds for its hits, delay and attacks a round, so every melee change was the user's decision, and its AC is not used, except for Cazic Thule.
- **The two are not independent.** For 281 of 952 trash mobs the wiki's HP is, to the point, one of P2002's for that name. Agreement shows that our value is the odd one out, not that theirs is right.
- **The TAKP guideline** was made for TAKP's code. The numbers look right for this server's roll (see below), but that is not proof.

## Bosses


AC (block 1) changes on 56 bosses. The guideline gives numbers per tier; it does not say which Velious boss is easy or mid, so that split is mine.

| Tier | AC | Bosses changed |
|---|--:|---|
| Classic and Kunark | 300 | Cazic Thule, Sister of the Spire, Dartain the Lost, Master Yael, Prince Selrach Di`zok, Queen Velazul Di`zok, Overking Bathezid, Faydedar, Severilous, Talendor, Ixiblat Fer, Silverwing, Hoshkar, Xygoz, Druushk, Nexona, Phara Dar, an enraged golem, Zordakalicus Ragefire |
| Velious, easy | 300 | Lodizal, Lord Doljonijiarnimorinar, Kelorek`Dar, Wuoshi, Narandi the Wretched |
| Velious, mid | 400 | Velketor the Sorcerer, Klandicar, Sontalak, Zlandicar, Lord Yelinak, Dain Frostreaver IV, Tunare |
| Kael | 700 | Derakor the Vindicator, The Statue of Rallos Zek, King Tormax, The Idol of Rallos Zek |
| Temple of Veeshan | 700 | Zlexak, Gozzrem, Jorlleag, Telkorenar, Lendiniara the Keeper, Ikatiar the Venom, Eashen of the Sky, Lord Koi`Doken, Lady Mirenilla, Lord Feshlak, Dagarn the Destroyer, Cekenar, Sevalak, Dozekar the Cursed, Lady Nevederia, Aaryonar, Lord Kreizenn, Lord Vyemm, Vulak`Aerr |
| Avatar of War | 900 | The Avatar of War |

Melee per hit on a boss, by the server's own roll (`Mob::RollD20`, offense 300), against 200 AC: 300 AC 80%, 400 AC 66%, 700 AC 45%, 900 AC 38%.

### Proposed boss changes

`Boss melee` is the boss's melee output after the change against today's (mean hit x attacks / delay, before the tank's AC). **B** marks what rests on the wiki, not backed by P2002 (blocks 6, 7b and 9); the rest is in blocks 1, 2, 4 and 7a.

#### Classic

| Boss | AC | HP | Hits @ delay | Attacks a round | Boss melee | Abilities to add |
|---|---|---|---|---|--:|---|
| Phinigel Autropos (64001) | 300 | 19,400 | 101-450 @18 |  |  | belly caster **B** |
| Lady Vox (73057) | 300 | 32,000 | 150-205 @18 → 85-218 @18 **B** |  | x0.9 | enrage **B** |
| Lord Nagafen (32040) | 300 | 32,000 | 150-383 @18 |  |  | enrage **B** |
| Dread (72000) | 300 | 39,758 → 32,500 | 370-600 @18 |  |  | unstunnable **B**, unfearable **B**, does not flee **B**, belly caster **B** |
| Fright (72004) | 300 | 39,758 | 220-600 @18 |  |  | unstunnable **B**, unfearable **B**, belly caster **B** |
| Terror (72002) | 300 | 39,758 → 32,000 | 195-550 @18 → 168-453 @18 **B** |  | x0.8 | unstunnable **B**, unfearable **B**, does not flee **B**, belly caster **B** |
| Cazic Thule (72003) | 300 → 400 | 271,000 → 450,000 | 245-600 @18 → 220-600 @16 **B** |  | x1.1 | belly caster **B** |
| Noble Dojorn (71057) | 300 | 32,000 | 151-352 @18 → 37-297 @18 **B** | 2 → 4 **B** | x1.2 | belly caster **B** |
| Gorgalosk (71021) | 300 | 26,980 → 29,890 | 212-425 @18 → 212-375 @18 **B** |  | x0.9 | unslowable **B**, belly caster **B** |
| Overseer of Air (71034) | 300 | 36,258 → 32,000 | 525-850 @18 |  |  | belly caster **B** |
| The Spiroc Lord (71012) | 300 | 32,000 | 175-400 @18 → 131-350 @18 **B** |  | x0.8 | enrage **B**, belly caster **B** |
| Sister of the Spire (71076) | 200 → 300 | 20,750 | 200-200 @18 |  |  | belly caster **B** |
| Dartain the Lost (39159) | 200 → 300 | 13,750 | 103-215 @30 → 103-215 @17 |  | x1.8 |  |
| Master Yael (39138) | 200 → 300 | 32,000 | 104-218 @30 → 79-360 @17 |  | x2.4 | unmezzable **B** |
| an enraged golem (72106) | 200 → 300 | 175,000 | 103-500 @18 → 210-400 @18 **B** |  | x1.0 | unmezzable **B**, unfearable **B** |

No change: a dracoliche, Hand of the Maestro, Maestro of Rancor, Innoruuk, Protector of Sky, Keeper of Souls, the Hand of Veeshan, Eye of Veeshan.

#### Kunark

| Boss | AC | HP | Hits @ delay | Attacks a round | Boss melee | Abilities to add |
|---|---|---|---|---|--:|---|
| Venril Sathir (102112) | 300 | 32,000 → 18,325 | 200-400 @18 |  |  |  |
| Prince Selrach Di`zok (103080) | 200 → 300 | 25,000 | 175-375 @16 |  |  |  |
| Queen Velazul Di`zok (103055) | 200 → 300 | 22,000 → 30,000 | 300-450 @16 |  |  |  |
| Overking Bathezid (103056) | 200 → 300 | 32,000 | 320-635 @16 |  |  |  |
| Faydedar (96073) | 200 → 300 | 3,200 → 32,000 | 175-320 @20 |  |  | enrage, unslowable, does not flee |
| Faydedar (96363) | 200 → 300 | 3,200 → 32,000 | 175-320 @20 |  |  | enrage, unslowable, does not flee |
| Severilous (94009) | 200 → 300 | 32,000 | 288-620 @16 → 140-520 @16 **B** |  | x0.7 |  |
| Talendor (91093) | 200 → 300 | 32,000 | 142-500 @16 |  |  |  |
| Ixiblat Fer (87151) | 200 → 300 | 32,000 | 254-675 @18 |  |  |  |
| Silverwing (108509) | 200 → 300 | 32,000 | 186-765 @18 |  |  |  |
| Hoshkar (108517) | 200 → 300 | 32,000 | 475-765 @18 | 2 → 4 **B** | x1.8 |  |
| Xygoz (108511) | 200 → 300 | 32,000 | 360-900 @18 |  |  |  |
| Druushk (108512) | 200 → 300 | 32,000 | 440-765 @18 |  |  |  |
| Nexona (108513) | 200 → 300 | 32,000 | 485-790 @18 |  |  |  |
| Phara Dar (108510) | 200 → 300 | 32,000 | 360-800 @18 |  |  |  |
| Zordakalicus Ragefire (32085) | 200 → 300 | 32,000 | 108-184 @16 → 42-184 @16 **B** |  | x0.8 |  |

No change: Venril Sathir, Gorenaire, Trakanon.

#### Velious

| Boss | AC | HP | Hits @ delay | Attacks a round | Boss melee | Abilities to add |
|---|---|---|---|---|--:|---|
| Lodizal (110099) | 200 → 300 | 32,000 | 110-350 @18 → 70-300 @18 **B** |  | x0.8 |  |
| Lord Doljonijiarnimorinar (112049) | 200 → 300 | 102,500 | 240-530 @16 | 2 → 4 **B** | x1.8 | enrage |
| Velketor the Sorcerer (112025) | 200 → 400 | 201,500 | 425-850 @27 → 425-850 @14 | 2 → 4 **B** | x3.6 |  |
| Kelorek`Dar (117073) | 200 → 300 | 100,000 | 240-450 @16 |  |  |  |
| Wuoshi (119112) | 200 → 300 | 101,000 | 312-540 @16 |  |  | unslowable **B** |
| Klandicar (120084) | 200 → 400 | 160,000 | 336-540 @16 |  |  | belly caster |
| Sontalak (120005) | 200 → 400 | 122,000 → 97,500 **B** | 350-425 @16 → 140-425 @15 **B** |  | x0.8 |  |
| Zlandicar (123115) | 200 → 400 | 100,000 → 110,000 | 155-315 @16 → 244-315 @16 **B** | 2 → 4 **B** | x2.2 | summon, rampage, unmezzable, uncharmable, unstunnable, unfearable, does not flee, belly caster **B** |
| Lord Yelinak (114106) | 200 → 400 | 300,000 → 500,000 | 105-600 @14 → 105-600 @15 **B** |  | x0.9 | rampage |
| Dain Frostreaver IV (129003) | 200 → 400 | 352,000 → 400,000 | 215-490 @25 → 160-350 @16 |  | x1.1 | belly caster **B** |
| Tunare (127098) | 200 → 400 | 795,000 → 500,000 | 900-925 @18 → 165-925 @13 **B** |  | x0.8 |  |
| Derakor the Vindicator (113118) | 200 → 700 | 302,000 → 180,000 | 225-700 @16 → 225-700 @13 **B** |  | x1.2 | unsnareable, belly caster **B** |
| The Statue of Rallos Zek (113071) | 200 → 700 | 400,750 | 650-1194 @27 → 245-1100 @12 |  | x1.6 |  |
| The Avatar of War (113457) | 200 → 900 | 900,000 | 299-1358 @13 → 299-1154 @17 **B** |  | x0.7 | belly caster **B** |
| King Tormax (113215) | 200 → 700 | 452,000 | 195-575 @25 → 195-575 @14 |  | x1.8 | belly caster **B** |
| Zlexak (124073) | 200 → 700 | 120,000 | 440-675 @16 → 440-675 @12 **B** |  | x1.3 | belly caster |
| Gozzrem (124105) | 200 → 700 | 140,000 → 300,000 | 272-630 @16 → 195-480 @15 **B** | 2 → 4 **B** | x1.5 |  |
| Jorlleag (124072) | 200 → 700 | 150,000 → 220,000 | 450-750 @16 → 181-750 @12 **B** | 2 → 4 **B** | x1.9 |  |
| Telkorenar (124104) | 200 → 700 | 181,000 → 300,000 | 250-463 @16 → 250-463 @15 **B** | 2 → 4 **B** | x2.0 |  |
| Lendiniara the Keeper (124020) | 200 → 700 | 201,500 → 320,000 **B** | 440-600 @16 → 214-600 @16 **B** |  | x0.8 |  |
| Ikatiar the Venom (124001) | 200 → 700 | 180,000 | 450-750 @16 → 275-750 @13 **B** | 2 → 4 **B** | x1.9 |  |
| Eashen of the Sky (124004) | 200 → 700 | 150,000 → 240,000 **B** | 450-750 @16 → 275-750 @13 **B** |  | x1.1 |  |
| Lord Koi`Doken (124103) | 200 → 700 | 175,000 | 450-650 @16 → 218-650 @12 **B** | 2 → 4 **B** | x1.9 |  |
| Lady Mirenilla (124077) | 200 → 700 | 200,000 → 380,000 | 308-950 @16 → 308-950 @12 **B** | 2 → 4 **B** | x2.5 |  |
| Lord Feshlak (124008) | 200 → 700 | 270,000 | 402-960 @16 → 200-960 @14 **B** | 2 → 4 **B** | x1.8 |  |
| Dagarn the Destroyer (124011) | 200 → 700 | 285,000 | 450-716 @16 → 254-754 @12 **B** |  | x1.2 |  |
| Cekenar (124071) | 200 → 700 | 310,000 → 425,000 **B** | 250-562 @16 → 225-675 @10 **B** | 2 → 4 **B** | x3.3 |  |
| Sevalak (124075) | 200 → 700 | 350,000 → 101,500 | 273-950 @16 → 273-950 @15 **B** |  | x1.1 | belly caster |
| Dozekar the Cursed (124037) | 200 → 700 | 350,000 | 450-900 @16 → 235-900 @13 **B** |  | x1.0 |  |
| Lady Nevederia (124076) | 200 → 700 | 400,000 → 550,000 | 440-600 @16 → 174-650 @13 **B** | 2 → 4 **B** | x1.8 |  |
| Aaryonar (124010) | 200 → 700 | 420,000 | 450-900 @16 → 235-900 @13 **B** |  | x1.0 |  |
| Lord Kreizenn (124074) | 200 → 700 | 465,000 | 209-950 @16 → 209-950 @14 **B** | 2 → 4 **B** | x2.1 |  |
| Lord Vyemm (124017) | 200 → 700 | 500,000 → 350,000 | 350-1200 @16 → 350-1200 @13 **B** |  | x1.2 |  |
| Vulak`Aerr (124155) | 200 → 700 | 800,000 → 900,000 | 680-954 @16 → 277-954 @10 **B** |  | x1.2 | belly caster |
| Master of the Guard (128120) | 350 | 250,000 | 240-565 @16 |  |  | rampage **B**, does not flee **B** |
| The Progenitor (128125) | 350 | 350,000 | 204-615 @20 |  |  | flurry **B**, does not flee **B** |
| The Final Arbiter (128132) | 350 | 350,000 | 292-625 @20 |  |  | flurry **B**, does not flee **B** |
| Narandi the Wretched (118145) | 200 → 300 | 285,000 | 226-445 @16 |  |  |  |
| Garzicor`s Wraith (123247) | 500 | 150,000 | 250-650 @17 |  |  | unmezzable **B**, uncharmable **B**, unstunnable **B**, unfearable **B** |
| Bristlebane (126160) | 425 | 1,000,000 | 89-129 @14 → 48-330 @14 **B** | 2 → 4 **B** | x3.2 | rampage **B**, flurry **B** |
| The Idol of Rallos Zek (113341) | 200 → 700 | 650,000 | 245-1100 @27 |  |  |  |

No change: Nanzata the Warder, Ventani the Warder, Tukaarak the Warder, Hraashna the Warder, Kerafyrm.

## Trash

### HP between level 47 and 55

Our ordinary trash has about twice the HP of the other two sources at these levels, then drops back at 56. The jump is in our own numbers, so it does not depend on which source is right. Level 50 is mostly unaffected.

A mob that spawns at several levels changes at all of them or none. Where only some levels are documented, the whole mob is in block 5: the other levels get the ordinary HP for their level, or the same share as the documented level.

| Level | Ours (commonest) | Ordinary mob in P2002 and the wiki |
|--:|--:|--:|
| 46 | 7,500 | 6,000 |
| 47 | 12,800 | 6,500 |
| 48 | 14,500 | 7,000 |
| 49 | 15,100 | 7,500 |
| 50 | 8,800 | 8,750 |
| 51 | 16,200 | 9,750 |
| 52 | 16,500 | 10,750 |
| 53 | 19,400 | 11,750 |
| 54 | 27,000 | 12,750 |
| 55 | 32,100 | 13,750 |
| 56 | 14,000 | 14,750 |
| 57 | 15,000 | 15,750 |
| 58 | 16,000 | 16,750 |
| 59 | 17,000 | 17,750 |
| 60 | 18,000 | 19,000 |

### By zone

| Zone | Mobs | On the wiki | HP, documented (block 3) | HP, partly estimated (block 5) | HP down / up | Hits far off (block 8) | Abilities missing (4 / 9) |
|---|--:|--:|--:|--:|--:|--:|--:|
| Plane of Sky | 58 | 45 | 15 | 0 | 15 / 0 | 1 | 0 / 20 |
| Plane of Fear | 88 | 87 | 0 | 67 | 67 / 0 | 11 | 3 / 28 |
| Plane of Hate | 54 | 47 | 6 | 9 | 15 / 0 | 2 | 1 / 10 |
| Veeshan's Peak | 10 | 7 | 0 | 0 | 0 / 0 | 1 | 1 / 1 |
| Kael Drakkel | 271 | 239 | 22 | 18 | 40 / 0 | 11 | 2 / 17 |
| Icewell Keep | 79 | 77 | 5 | 27 | 32 / 0 | 5 | 0 / 17 |
| Skyshrine | 84 | 81 | 14 | 5 | 19 / 0 | 12 | 23 / 20 |
| Dragon Necropolis | 137 | 110 | 7 | 32 | 39 / 0 | 6 | 4 / 23 |
| Western Wastes | 108 | 96 | 6 | 16 | 19 / 3 | 1 | 1 / 16 |
| Plane of Growth | 97 | 91 | 12 | 13 | 14 / 11 | 10 | 5 / 4 |
| Plane of Mischief | 94 | 90 | 0 | 0 | 0 / 0 | 7 | 0 / 4 |
| Temple of Veeshan | 111 | 99 | 0 | 0 | 0 / 0 | 6 | 2 / 6 |
| Sleeper's Tomb | 7 | 5 | 0 | 0 | 0 / 0 | 0 | 0 / 0 |
| Nagafen's Lair | 2 | 2 | 0 | 0 | 0 / 0 | 0 | 0 / 0 |
| Great Divide | 9 | 7 | 1 | 0 | 0 / 1 | 0 | 1 / 0 |

Mischief and Sleeper's Tomb hold P2002's own rows, so P2002 cannot check them.

### Largest trash HP changes in block 3

| Mob | Zone | Level | HP | Wiki |
|---|---|--:|---|--:|
| Rumbleroot (127019) | Plane of Growth | 60 | 18,000 → 192,000 | 193,000 |
| Treah Greenroot (127021) | Plane of Growth | 60 | 18,000 → 192,000 | 192,000 |
| Fayl Everstrong (127018) | Plane of Growth | 60 | 19,000 → 192,000 | 192,000 |
| a swarming beetle (123132) | Dragon Necropolis | 49 | 15,105 → 2,750 | 2,750 |
| Sergeant Tellsren (113428) | Kael Drakkel | 45 | 10,000 → 2,475 | 2,475 |
| Vorken Iceshard (113283) | Kael Drakkel | 47 | 19,500 → 6,500 | 6,500 |
| Pyrox (114435) | Skyshrine | 45 | 6,709 → 2,475 | 2,475 |
| Sergeant Blestrom (113335) | Kael Drakkel | 45 | 6,708 → 2,475 | 2,475 |
| Josin Faithbringer (71052) | Plane of Sky | 55 | 36,258 → 13,750 | 13,750 |
| Key Master (71056) | Plane of Sky | 55 | 36,258 → 13,750 | 13,750 |
| Magus Frinon (71050) | Plane of Sky | 55 | 36,258 → 13,750 | 13,750 |
| Torgon Blademaster (71045) | Plane of Sky | 55 | 36,258 → 13,750 | 13,750 |
| Grahl Strongback (127022) | Plane of Growth | 57 | 15,000 → 38,000 | 34,380 |
| Bjrakor the Cold (113151) | Kael Drakkel | 55 | 32,128 → 13,750 | 13,750 |
| Noble Helssen (113108) | Kael Drakkel | 55 | 32,128 → 13,750 | 13,750 |
| a Chetari master (123069) | Dragon Necropolis | 55 | 32,128 → 13,750 | 14,750 |
| a lava keeper (123049) | Dragon Necropolis | 55 | 32,128 → 13,750 | 14,500 |
| a Paebala Rebel (123007) | Dragon Necropolis | 55 | 32,128 → 13,750 | 13,750 |
| a Paebala rebel (123106) | Dragon Necropolis | 55 | 32,128 → 13,750 | 13,750 |
| Elder Hajnix (114436) | Skyshrine | 55 | 32,128 → 13,750 | 13,750 |
| Elder Kajind (114526) | Skyshrine | 55 | 32,128 → 13,750 | 13,750 |
| Elder Kalur (114530) | Skyshrine | 55 | 32,128 → 13,750 | 13,750 |
| Scout Charisa (120000) | Western Wastes | 55 | 32,128 → 13,750 | 13,750 |
| an abhorrent (76001) | Plane of Hate | 49 | 23,036 → 10,100 | 10,398 |
| a presence (71066) | Plane of Sky | 50 | 19,801 → 8,750 | 8,750 |

### HP from the wiki alone (block 13)

106 mobs have at least twice the wiki's HP and are not in blocks 3 or 5, because P2002 does not back the wiki up. Block 13 changes 62 of them, and 22 other levels of the same mobs so that no level is left behind: 84 in all (Plane of Sky 6, Plane of Fear 11, Plane of Hate 19, Kael Drakkel 24, Icewell Keep 4, Skyshrine 2, Dragon Necropolis 5, Western Wastes 4, Plane of Growth 9). It rests on one source.

The other 44 are left out, with the reason in trash.csv:

- The wiki only has other levels (1): a gorgon.
- The wiki marks its HP as a guess (4): a spirit stalker, an Icewell Sentry.
- P2002 has our HP at this level (7): Galiel Spirithoof, a Kotiz Ambassador, Kael Militia Captain, Kallis Stormcaller, Staff Sergeant Drioc, a white stallion, Mister Malodor.
- The wiki's HP is under 60% of an ordinary mob of our level (11): an Evangelist of Hate, a Chetari guard, a Paebala warrior, a gravid drake.
- The wiki's HP is level x (level + 10), a formula and not a sighting (21): a lesser storm giant noble, Guard Blaesek, Guard Fleshflayer, Klaggan Iceshard, Senior Guard Eihorn, Sentinel Felshrefh, Sentinel Fhaard, Sentinel Maldevor, Sentinel Nellenar, Sentinel Uthnorn, Sergeant Brunfel, Sergeant Fjrak, Sergeant Miidenaer, Calexic Fe`Dhar, Poalgin Fe`Dhar, Councilor Darkfrost, Councilor Glacierbane, Councilor Icelok.

### Trash AC

Left at 200 for level 50 and up, which is the guideline's value for common NPCs. Temple of Veeshan's minor named dragons also have 200 (42 mobs there have 50,000 HP or more). The guideline puts ToV dragons at 700 without saying whether it means these; not in the SQL.

## Double, triple, quad and dual wield

Triple (6), quad (7) and dual wield (8) are special abilities; double attack is a skill that comes with the level. With `Combat:UseLiveCombatRounds` on (zone/attack.cpp, `DoMainHandAttackRounds` and `DoOffHandAttackRounds`), a level 66 mob makes:

| Has | Off hand | Most a round | Mean | With a flurry |
|---|---|--:|--:|--:|
| nothing | empty | 2 | 1.63 | 4 |
| triple, setting on | empty | 3 | 2.05 | 5 |
| triple, setting on | shield or other | 2 | 1.63 | 4 |
| the same, with the shield fix | shield or other | 3 | 2.05 | 5 |
| quad or dual wield | empty or weapon | 4 | 3.01 | 6 |
| quad or dual wield | shield or other | 2 | 1.63 | 4 |
| nothing | weapon | 4 | 3.01 | 6 |

Quad and dual wield are the same thing here: both open the off hand, which can double too. Flurry is 2 more attacks, 20% of the rounds unless the mob has its own chance.

### Mobs wear their loot

A mob equips its own loot, and `NPC::Attack` cancels an off hand swing when the item there is not a one hand weapon. So a shield or an orb takes the off hand away, even from a mob with quad; a weapon opens it, even without quad. tools/raid_bosses/gear.py rolls each loot table 3000 times the way zone/loot.cpp does; the shares are in the CSV files.

- **The triple of proxeeus/Server#145 stops at any item in the off hand, a shield too.** 34 mobs with triple always spawn with one, so the setting does nothing for them, and 15 more lose it on some spawns. The off hand of these mobs cannot attack, so nothing replaces it: they stay at 2. The code has to look at whether the item can attack ("the shield fix" below; proxeeus/Server#146, merged, not tested in game yet).
  - Always: an Icewell Sentinel, an Icewell Sentry, Royal Guardsman Braxis, Royal Guardsman Hauten, Royal Guardsman Horix, Royal Guardsman Nial, Royal Guardsman Raxine, Royal Guardsman Rhion, Sentinel Anderin, Sentinel Fridmar, Sentinel Paxin, Sentinel Saedis, Sentinel Sheila, Sentry Ellison, Watcher Devin, Watcher Scots, Watcher Sprin.
  - Sometimes: Bryrym (57%), Vyldin Flamereaver (57%), Gra`Vloren (56%), Lurian (56%), Carx`Vean (56%), Malteor Flamecaller (55%), Hsrek (54%), Seneschal Aldikar (50%), Velketor the Sorcerer (36%), Talendor (31%), Noble Dojorn (17%), Fright (15%), Terror (10%), Dread (8%), Lord Koi`Doken (2%).
- Quad mobs that drop to 2 attacks on the spawns where they hold such an item, with or without the setting: Quellod Earthspirit (81%), Wuoshi (68%), Sevalak (57%), Vukuz (56%), Nir`Tan (56%), Kedrak (56%), Kal`Vunar (51%), Phara Dar (49%), Dain Frostreaver IV (26%), Queen Velazul Di`zok (24%), Overseer of Air (15%), Aaryonar (12%), Eashen of the Sky (10%), Lord Vyemm (8%), Lord Yelinak (8%).

### Against the wiki

1152 mobs have a clear number of attacks on the wiki. The most each can make here, with its usual off hand, against the wiki's most:

| | Fewer here | Same | More here |
|---|--:|--:|--:|
| Today | 130 | 1006 | 16 |
| Setting on (block 11) | 102 | 1009 | 41 |
| + block 10 | 83 | 1052 | 17 |
| + the shield fix | 43 | 1092 | 17 |
| + block 7b's quad | 28 | 1107 | 17 |
| + block 12 | 17 | 1122 | 13 |

Still fewer after all that: Phara Dar (4 (57%)), Wuoshi (4 (80%)), Sevalak (2 - 4 (15 Delay)), Vulak`Aerr (4-8 (10 Delay)), Tukaarak the Warder (4-6 (70%)), Hraashna the Warder (4-6 (70%)), The Progenitor (4-6 (75%)), The Final Arbiter (4-6 (75%)), Guard Delrenderak (5 (90%)), a racnar (5 (80%)), a tigerclaw racnar (5 (80%)), an ancient tigerclaw racnar (5 (80%)), Kal`Vunar (4 (81%)), Kedrak (4 (81%)), Nir`Tan (4 (81%)), Quellod Earthspirit (6 (76%)), Vukuz (4 (81%)).

Still more: 13, of which 3 usually spawn with a weapon in the off hand from their loot.

### Blocks 10 and 12

Block 10 does nothing while the setting is off, so it goes in before block 11.

- Triple added, 3 on the wiki: Guardian of Tunare, Captain Bvellos, Laoch Aewern, Laoch Chief Seti, Laoch Drazifs, Laoch Drixnal, Laoch Juklax, Laoch Maljix, Laoch Nablibx, Laoch Sabtooth, Laoch Salthz, Laoch Yilnor, Laoch Yralix, Laoch Zialben, Grizznot, an ice burrower, Gangel, Icehackle, Neordla.
- Triple removed, 2 on the wiki: the Hand of Veeshan, Eye of Veeshan, an enraged golem, Zordakalicus Ragefire, a mumbling totem man, a spirit stalker, a temple guardian, Armor of Zek, Dlammaz Stormslayer, a kromzek spy, Lignark, Zordak Ragefire, Cyndor Lightningfang, Malteor Flamecaller, Amcilla, Bratavar, Crial, Gafala, Honvar, Jen Sapara, Tantor, Tsiraka, Vraptin, Yal.
- Triple removed, 2 on the wiki, outside the raid zones (the setting is server wide): Renux Herkanor, Priest of Discord, a broken golem, Xenevorash, sebilite protector, an ancient wyvern, a guardian wurm, an Iksar master, Crusader Zixo, Crusader Cotat, Trooper Zishrin, Arch Duke Xog, Valorankt Zekkin, a kromzek spy, Yvolcarn.
- Outside the raid zones, triple left: Vorshar the Despised (neriakb, nothing usable on the wiki), a glowing cliff golem (no spawn point, wiki 3 (82%)), Taskmaster Abyott (greatdivide, wiki 3 (80%)), Vulak Trigger (no spawn point, nothing usable on the wiki), Mistress of the Darkwater (sirens, nothing usable on the wiki), High Priestess Sercema (sirens, nothing usable on the wiki).
- Dread, Fright and Terror keep it: the wiki names the ability.

Block 12 follows the wiki for quad, like all melee here. It comes after the setting, or its triple does nothing.

- Quad added, 4 on the wiki: Ventani the Warder, a gleaming sphere of light, Grandmaster R`Tal, Keldor Dek`Torek, protector of Zek, Neb, Laoch Zelnair, Taegria Fe`Dhar, an ancient sentry, a shimmer drake, guardian wurm.
- Triple instead of quad, 3 on the wiki: Queen Velazul Di`zok.
- Quad and dual wield removed, 2 on the wiki: a guardian of Zek, Sentinel Brajnor, Sentinel Bvellor, Sentinel Drakeslayer, Sentinel Fleshflayer, Sentinel Rethdeyn, Sentinel Stonetrader, Sentinel Sunderdrake, Sentinel Thunderfist, Sentinel Vellharn, Sentinel Weldren, Guardian Kozzalym.

## Attack delay

`attack_delay` is in tenths of a second: 16 is a round every 1.6 s, divided by haste, never under 0.4 s; the off hand has its own timer with the same delay (zone/attack.cpp, `NPC::SetAttackTimer`). Raid mobs normally have 10 to 20: so do 83 of the 89 boss rows here, and the 27 the wiki gives a delay for (`4 (13 Delay)`) have 10 to 17.

The percentage on other wiki pages (`4 (75%)`) is not a speed. It follows the mob's level: 84% at level 51, 81% at 60, 75% at 70. It is not used.

These are slower than that here. Block 7a, live, has a delay for them: the wiki's, or P2002's number where the wiki has none.

| Boss | Delay here | Block 7a | From |
|---|--:|--:|---|
| Dartain the Lost (39159) | 30 | 17 | P2002 |
| Master Yael (39138) | 30 | 17 | P2002 |
| Velketor the Sorcerer (112025) | 27 | 14 | P2002 |
| Dain Frostreaver IV (129003) | 25 | 16 | P2002 |
| The Statue of Rallos Zek (113071) | 27 | 12 | wiki |
| King Tormax (113215) | 25 | 14 | wiki |

## Looked at and left alone

- **Resists.** 51 of the 89 have a fire resist of exactly 3 x level, and the wiki's and P2002's numbers are often much lower. That is not a mistake to fix: the server's era resist roll (`Spells:EraResistModel`, zone/spells.cpp) is built on 3 x level = 20% resisted, so the wiki's scale would make most of these bosses take nearly every spell. The numbers are in the CSV.
- **Spells.** Read by hand from the CSV and the wiki pages: Lady Mirenilla (124077) and Dagarn the Destroyer (124011) lack Call of the Zero, which the wiki says they cast; Maestro of Rancor has Deadly Lifetap where the wiki names a Maestro Lifetap. The other spells the wiki says a boss casts are in its spell list or script. No spell change is in the SQL.
- **HP regeneration.** Nearly all have 75 a tick here. The wiki and P2002 have more on many, but neither says whether that is in or out of combat. Left.
- **Sleeper's Tomb.** AC, HP and resists here are P2002's exactly, and the wiki has much less HP. Left.
- **Dungeon trash outside the raid zones** (Sebilis, Chardok, Karnor's, Velketor's) and mobs that only a script spawns: not covered.
- **Trash where the sources disagree on HP:** 218 mobs, noted in trash.csv, not in the SQL.

## To look at

- Phinigel Autropos (64001): Hits: wiki only gives a maximum of 205; left.
- Lord Nagafen (32040): Hits: wiki unsure (140 - 300 (?)); left.
- Dread (72000): Hits: wiki only gives a maximum of 450; left.
- Fright (72004): Hits: wiki only gives a maximum of 437; left.
- Maestro of Rancor (76011): HP: wiki unsure (~16,000), P2002 32,000; left.
- Maestro of Rancor (76011): Level: 53 here, 52 - 53 on the wiki, 53 in P2002.
- Innoruuk (76007): HP: wiki 277,000, but P2002 60,000; left.
- Innoruuk (76007): The wiki page mixes the Innoruuk before and after his revamp (level 55, 32,000 HP or level 70, 277,000 HP); left.
- Protector of Sky (71059): HP: wiki 13,750, but P2002 21,400; left.
- Prince Selrach Di`zok (103080): Hits: wiki only gives a maximum of 325; left.
- Faydedar (96073): Level: 54 here, 55 on the wiki, 55 in P2002.
- Faydedar (96363): Level: 54 here, 55 on the wiki, 55 in P2002.
- Lord Doljonijiarnimorinar (112049): Hits: wiki only gives a maximum of 480; left.
- Kelorek`Dar (117073): HP: wiki 62,500, but P2002 100,000; left.
- Tunare (127098): Level: 66 here, 70 on the wiki, 66 in P2002.
- Zlexak (124073): Hits: wiki unsure (188-750 (?)); left.
- Lord Koi`Doken (124103): HP: wiki unsure (~250,000), P2002 600,000; left.
- Master of the Guard (128120): HP: wiki 100,500, P2002 the same as ours; left.
- Nanzata the Warder (128090): HP: wiki 200,000, P2002 the same as ours; left.
- Ventani the Warder (128091): HP: wiki 200,000, P2002 the same as ours; left.
- Tukaarak the Warder (128092): HP: wiki 200,000, P2002 the same as ours; left.
- Hraashna the Warder (128093): HP: wiki 200,000, P2002 the same as ours; left.
- The Progenitor (128125): HP: wiki 150,000, P2002 the same as ours; left.
- The Final Arbiter (128132): HP: wiki 160,000, P2002 the same as ours; left.
- Kerafyrm (128136): HP: wiki 3,500,000, P2002 the same as ours; left.
- Kerafyrm (128136): Kerafyrm: his 350,000,000 HP looks deliberate (not meant to be killed); left.
- Zordakalicus Ragefire (32085): Level: 60 here, 54 on the wiki.
- Garzicor`s Wraith (123247): Hits: wiki only gives a maximum of 270; left.
- The Idol of Rallos Zek (113341): No wiki page. It swings every 2.7 s, as its twin the Statue does today; block 7a speeds the Statue up to 1.2 s, and P2002 has 1.2 s for both. Left for the user.

The wiki says these see invisible or see hide, and ours don't (not in the SQL): Lady Vox (see hide), Lord Doljonijiarnimorinar (see invisible), Velketor the Sorcerer (see invisible), Wuoshi (see invisible), Lord Yelinak (see invisible), Dain Frostreaver IV (see hide), The Statue of Rallos Zek (see invisible), King Tormax (see invisible, see hide), Master of the Guard (see hide), The Progenitor (see hide), The Final Arbiter (see hide), Kerafyrm (see hide), an enraged golem (see invisible), Garzicor`s Wraith (see invisible, see hide).

### Respawn times

For information; not in the SQL.

| Boss | Here | Wiki |
|---|--:|---|
| Phinigel Autropos | 12.0 hours | 12 hours |
| Lady Vox | 3.0 days | 7 Days (+/- 8 Hours Variance) |
| Lord Nagafen | 3.0 days | 7 Days (+/- 8 Hours Variance) |
| Dread | 3.0 days | Every 72 hours +- 8 hours |
| Fright | 3.0 days | Every 72 hours +- 8 hours |
| Terror | 3.0 days | Every 72 hours +- 8 hours |
| a dracoliche | 7.0 days | 7 Days (+/- 8 Hours) |
| Cazic Thule | 7.0 days | 7 Days (+/- 8 Hours Variance) |
| Hand of the Maestro | 12.0 hours | ? |
| Maestro of Rancor | 3.0 days | 3 Days (+/- 8 Hours) |
| Innoruuk | 3.0 days | 7 Days (+/- 8 Hours Variance) |
| Noble Dojorn | 7.0 days | 7 Days / 3 Days (No Variance) |
| Dartain the Lost | 0.2 hours | 36 hours |
| Master Yael | 40.0 hours | 3 Days -/+8 |
| Venril Sathir | 3.0 days | 3 Days (+/- 8 Hours Variance) |
| Prince Selrach Di`zok | 2.0 hours | 2 hours |
| Queen Velazul Di`zok | 2.0 hours | 2 hours |
| Overking Bathezid | 2.0 hours | 2 hours |
| Faydedar | 7.0 days | 7 Days (+/- 8 Hours Variance) |
| Severilous | 7.0 days | 7 Days (+/- 8 Hours Variance) |
| Talendor | 7.0 days | 7 Days (+/- 8 Hours Variance) |
| Gorenaire | 7.0 days | 7 Days (+/- 8 hours) |
| Trakanon | 3.0 days | 3 Days (+/- 8 hours) + race_line = At the zone in |
| Silverwing | 7.0 days | 7 days +/- 8(?) hours |
| Hoshkar | 7.0 days | 7 days +/- 8(?) hours |
| Xygoz | 7.0 days | 7 days +/- 8(?) hours |
| Druushk | 7.0 days | 7 days +/- 8(?) hours |
| Nexona | 7.0 days | 7 days +/- 8(?) hours |
| Phara Dar | 7.0 days | 7 days +/- 8(?) hours |
| Lodizal | 12.8 hours | 18 hours( +/-1 ) |
| Lord Doljonijiarnimorinar | 4.0 hours | 3 Days +/- 12 Hours |
| Velketor the Sorcerer | 4.0 hours | 3 Days +/- 8 Hours |
| Wuoshi | 24.0 hours | 7 days -/+ 8 hours |
| Zlandicar | 24.0 hours | 4.5 Days (+/- 8 Hours Variance) |
| Lord Yelinak | 24.0 hours | 7 days +/- 8 hours |
| Dain Frostreaver IV | 12.8 hours | 7 Days -/+ 8 Hours |
| Derakor the Vindicator | 8.0 hours | 8 Hours +/- 1 Hour |
| The Statue of Rallos Zek | 4.0 days | 5 days +- 8 hours |
| King Tormax | 7.0 days | 7 days -/+ 8 hours |
| Zlexak | 4.2 hours | 7 days -/+ 8 hours |
| Gozzrem | 24.0 hours | 7 days +/- 8 hours |
| Jorlleag | 24.0 hours | 7 days -/+ 8 hours |
| Telkorenar | 24.0 hours | 7 days +/- 8 hours |
| Lendiniara the Keeper | 24.0 hours | 7 Days +/- 8 Hours |
| Ikatiar the Venom | 24.0 hours | 7 days -/+ 8 hours |
| Eashen of the Sky | 24.0 hours | 7 days -/+ 8 hours |
| Lord Koi`Doken | 24.0 hours | 7 days -/+ 8 hours |
| Lady Mirenilla | 24.0 hours | 7 days -/+ 8 hours |
| Lord Feshlak | 24.0 hours | 7 days -/+ 8 hours |
| Dagarn the Destroyer | 24.0 hours | 7 days +/- 8 hours |
| Cekenar | 4.2 hours | 7 days -/+ 8 hours |
| Sevalak | 24.0 hours | 7 days -/+ 8 hours |
| Dozekar the Cursed | 7.0 days | 7 Days +/- 8 Hours |
| Lady Nevederia | 24.0 hours | 7 days -/+ 8 hours |
| Aaryonar | 24.0 hours | 7 days -/+ 8 hours |
| Lord Kreizenn | 24.0 hours | 7 days -/+ 8 hours |
| Lord Vyemm | 24.0 hours | 7 days -/+ 8 hours |
| Vulak`Aerr | 4.2 hours | 7 days -/+ 8 hours |
| Master of the Guard | 3.0 days | 3 Days +/- 12 Hours |
| Nanzata the Warder | 7.0 days | ? |
| Ventani the Warder | 7.0 days | ? |
| The Progenitor | 3.0 days | 3 Days +/- 12 Hours |
| The Final Arbiter | 7.0 days | 3 Days +/- 12 Hours |

## How sure this is

- The wiki is edited by players and describes P99, itself an emulator. Nothing here proves what 2001 was like.
- The TAKP guideline (wiki.takp.info, Database Editor:NPCs) and Torven's post (eqemulator.org, thread 40543) were read through search summaries; both sites refuse automated reading. TAKP's numbers are guidelines for its own server.
- The SQL was checked on an in-memory SQLite copy of these rows (every UPDATE hits its row, a second run changes nothing, every changed row is in the backup, undo.sql puts every row back), not on MariaDB.
