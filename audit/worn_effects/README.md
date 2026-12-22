# Worn effects

Items whose classic worn spell our item table lost. P2002's items table (`P2002_Final.sql`, a 2002 database) has 610 items with a worn spell. The PEQ-derived table we started from stored many of them as plain stat columns (Chestplate of Vindication: `regen 2`, `attack 10` instead of 1499 Aura of Battle), or dropped them. Neither the Trilogy client nor the botroster can name an effect it only sees as columns.

Generated on 2026-12-22 by `python3 tools/worn_effects/worn_effects.py`, which reads only. [restore_worn_effects.sql](restore_worn_effects.sql) has not been run; `findings.json` holds every item.

## Summary

| P2002 items with a worn spell | 610 |
|---|--:|
| Not in our database | 6 |
| Same worn spell | 161 |
| A different worn spell | 2 |
| **No worn spell in ours** | **441** |
| &nbsp;&nbsp;the columns hold exactly what the spell gives | 357 |
| &nbsp;&nbsp;our spell gives 0, P2002's gives mana regen (Flowing Thought III, IV, VI, VII) | 71 |
| &nbsp;&nbsp;the spell has nothing a column can hold (vision, breathing) | 3 |
| &nbsp;&nbsp;nothing in its place | 5 |
| &nbsp;&nbsp;the columns don't match the spell | 5 |

Of the 441, 283 have a spell that is in the 2001 `spdat.eff`, 0 one that `./eqctl patch-client` adds, 94 one below 3000 with an empty client record and 64 one of 3000 or above. 76 can be obtained in game (the spell audit's rules: loot of NPCs that spawn in an era zone, their merchants, recipes whose ingredients can be had, quest scripts that run).

| SQL | Items | Can be obtained | What it does | Status |
|---|--:|--:|---|---|
| Main transaction | 280 | 76 | Restores the spell where the client knows it and the columns match; takes the matching columns away | to apply |
| Decision A | 4 spells | | Gives Flowing Thought III, IV, VI, VII P2002's mana regen in `spells_new` | in the main transaction (approved 2026-12-22) |
| Decision B | 156 | 0 | The same, for items whose spell the client lacks | left out, commented (2026-12-22, out of era) |
| Decision C | 5 | 0 | Columns that don't match the spell | left out, commented (2026-12-22, out of era) |
| Decision D | 3 | 2 | Items that already have the spell, and a column that repeats it | in the main transaction (approved 2026-12-22) |

Apply with the command at the top of the SQL, then `./eqctl shared-memory`. Every row the file can touch is copied first, to `bak_items_20261222_worneffects` and `bak_spells_new_20261222_worneffects`. The checks after the transaction say what to expect.

## What the SQL changes in game

For players and bots (the server's numbers; the client now also knows each effect, except where noted):

- **HP regen, 27 items** (Aura of Battle, Regeneration, Fungal Regrowth...): starts to count. With `Character:TrilogyEraRegen` on, regen ignores the `regen` column today.
- **Mana regen, 75 items** (Flowing Thought I, II, V...): starts to count, the largest one only, as in the client.
- **ATK, 18 items**: the server gives the spell's ATK once, half of today's: today it adds the `attack` column twice (below). The 2001 client, which had no ATK at all for these, now counts the same.
- **Haste, 104 items**: unchanged; the higher value wins either way.
- **Flowing Thought III, IV, VI, VII, 70 items** (decision A): mana regen starts to count, P2002's values, the largest one only. The client's own records still give 0, so its mana bar jumps on each server update; Fabled Lurid Dagger has a proc, so neither side counts it.
- **Decision D, 3 items**: Blade of Tactics ATK 90 → 30; Ragebringer ATK 120 → 40, haste 40 → 40; Tolan's Longsword of the Glade haste 40 → 40.
- **Gained, 3 items**: 34108 Fabled Wand of Cursed Souls: ATK +10, HP regen +2; 34113 Fabled Shard from Unfathomable Depths: haste +41%; 34114 Fabled Ring of the Depths: see invisible, ultravision.

## How the server and the client use a worn spell

- **Server.** `Mob::AddItemBonuses` (`zone/bonuses.cpp`) adds the item's stat columns and then, when `worntype` is
  2, the worn spell through `ApplySpellsBonuses` at `wornlevel`. A spell and a column that give the same bonus
  both count: ATK adds up; haste takes the higher of the two, so it doesn't double.
- **The ATK column counts twice.** Not changed here: `AddItemBonuses` adds `item->Attack` in the level block
  (`b->ATK += item->Attack`, about line 293) and again in the ATK cap block below it (about line 419), both from
  the 2023 refactor. An Aura of Battle item gives 20 ATK today from its `attack 10`; with the spell back and the
  column cleared it gives 10, the spell's value, which the client counts too. Items that keep an `attack` column
  still get it twice until the server is fixed.
- **Regen.** With `Character:TrilogyEraRegen` on, players' and bots' HP and mana regen follow the 2001 client's
  own tick (`Mob::CalcEraHPRegen`, `Mob::CalcEraManaRegen`, `zone/client_mods.cpp`): it counts worn spells
  (`Mob::GetEraWornEffectValue`, the largest one for mana) and ignores the `regen` and `manaregen` columns. So the
  flattened regen of these items gives nothing in game today; restoring the spell turns it on.
- **Client.** The Trilogy item (`ClassicItem_Struct`) has no regen, ATK or haste field: the client knows a worn
  bonus only through `effect1`. It adds the worn spells of the 21 equipment slots itself (0x4238a2 and 0x425c48)
  when the effect type is 2, the spell id is below 3000 and its record exists with a duration formula.
  `zone/trilogy_client.cpp` sends a worn spell only below 3000, and only when the
  item has no click, scroll or proc.
- **The fix.** Set `worneffect`, `worntype` 2 and `wornlevel` (`wornlevel2` too) to P2002's values, and take away
  exactly the columns the spell repeats. The spell's values are read from our `spells_new`, which is what the
  server applies.
- **Checked** against `backups/client/spdat.eff.2001-08-22`: for the 30 spells here that the client has, our `spells_new` gives what its record gives, and every record has a duration formula.

## Decisions

### A. Flowing Thought III, IV, VI and VII give 0 mana regen

**Status: in the main transaction (approved 2026-12-22).**

| Spell | Ours | 2001 client | P2002 | Items |
|---|---|---|---|--:|
| 1300 Flowing Thought III | nothing | nothing | mana regen +3 | 39 |
| 1301 Flowing Thought IV | nothing | nothing | mana regen +4 | 23 |
| 1303 Flowing Thought VI | nothing | nothing | mana regen +6 | 7 |
| 1304 Flowing Thought VII | nothing | nothing | mana regen +7 | 3 |

Our `spells_new` and the August 2001 `spdat.eff` agree: these four have an empty mana regen slot, while Flowing Thought I gives mana regen +1, Flowing Thought II gives mana regen +2, Flowing Thought V gives mana regen +5. P2002 fills the gaps. The items' `manaregen` column holds P2002's number and does nothing in game today (`Character:TrilogyEraRegen` is true: mana regen counts only worn spells, like the client, `Mob::CalcEraManaRegen` in `zone/client_mods.cpp`). Without block A, the main transaction restores the spell and clears the column, and nothing changes in game. Block A gives the four spells P2002's values in `spells_new`: the server then counts them, but the client's own mana tick (0x42731c) reads its record and still sees 0, so the mana bar jumps on every server update. Following the client would mean leaving block A out; making the client agree would mean rewriting those four records of its own file, which `./eqctl patch-client` doesn't do (it fills empty records).

### B. The client lacks the spell (156 items)

**Status: left out, commented (2026-12-22, out of era).**

| Spell | Client | Items | Can be obtained |
|---|---|--:|--:|
| 1229 Vengeance V | below 3000 but the client's record is empty: sent, shown blank | 7 | 0 |
| 1230 Vengeance VII | below 3000 but the client's record is empty: sent, shown blank | 4 | 0 |
| 2065 Fury of the Vah Shir | below 3000 but the client's record is empty: sent, shown blank | 2 | 0 |
| 2191 Vengeance I | below 3000 but the client's record is empty: sent, shown blank | 3 | 0 |
| 2192 Vengeance II | below 3000 but the client's record is empty: sent, shown blank | 18 | 0 |
| 2193 Vengeance III | below 3000 but the client's record is empty: sent, shown blank | 33 | 0 |
| 2194 Vengeance IV | below 3000 but the client's record is empty: sent, shown blank | 12 | 0 |
| 2195 Vengeance VI | below 3000 but the client's record is empty: sent, shown blank | 3 | 0 |
| 2196 Vengeance X | below 3000 but the client's record is empty: sent, shown blank | 3 | 0 |
| 2306 Yttric Ventus | below 3000 but the client's record is empty: sent, shown blank | 1 | 0 |
| 2568 Horrifying Visage | below 3000 but the client's record is empty: sent, shown blank | 1 | 0 |
| 2686 Regeneration I | below 3000 but the client's record is empty: sent, shown blank | 1 | 0 |
| 2687 Regeneration II | below 3000 but the client's record is empty: sent, shown blank | 3 | 0 |
| 2688 Regeneration III | below 3000 but the client's record is empty: sent, shown blank | 2 | 0 |
| 3552 Aura of Daring | 3000 or above: the server never sends it to the client | 13 | 0 |
| 3553 Aura of Bravery | 3000 or above: the server never sends it to the client | 19 | 0 |
| 3554 Aura of Valor | 3000 or above: the server never sends it to the client | 8 | 0 |
| 3555 Aura of Resolution | 3000 or above: the server never sends it to the client | 1 | 0 |
| 3627 Aura of Eternity | 3000 or above: the server never sends it to the client | 2 | 0 |
| 3632 Timespin | 3000 or above: the server never sends it to the client | 4 | 0 |
| 3659 Refreshment | 3000 or above: the server never sends it to the client | 8 | 0 |
| 3867 Spiritual Fury | 3000 or above: the server never sends it to the client | 2 | 0 |
| 3868 Corporeal Fury | 3000 or above: the server never sends it to the client | 1 | 0 |
| 3880 Aura of the Berserker | 3000 or above: the server never sends it to the client | 1 | 0 |
| 3899 Composure | 3000 or above: the server never sends it to the client | 3 | 0 |
| 3922 Echo of Anger | 3000 or above: the server never sends it to the client | 1 | 0 |

Spells past the 2001 client: Vengeance, the Auras of Daring, Bravery and Valor and the like. The server would apply them as it applies the columns now (with the ATK column counted once instead of twice); the client can't name them: an id of 3000 or more never reaches it, a lower one arrives with no record. None of these items can be obtained, so the block only matters for the database and the botroster.

### C. The columns don't match the spell (5 items)

**Status: left out, commented (2026-12-22, out of era).** None can be obtained, none has a P99 wiki era tag, all need level 65 or more.

| Item | Worn spell | Our spell gives | P2002's gives | Our columns | P2002 columns | Server today → after block C | Can be obtained |
|---|---|---|---|---|---|---|---|
| 8977 Collar of Catastrophe | 2194 Vengeance IV | ATK +20 | ATK +20 | attack 30 | attack 0 | ATK 60 → 40 | no |
| 11173 Grimror's Bracer of the Plagues | 3553 Aura of Bravery | ATK +30, HP regen +3 | ATK +30, HP regen +3 | attack 15, regen 0 | attack 0, regen 0 | ATK 30 → 30 | no |
| 34106 Fabled Calamity's End | 1299 Flowing Thought II | mana regen +2 | mana regen +2 | manaregen 4 | manaregen 0 | mana regen 0 → 2 | no |
| 34107 Fabled Breastplate of Integrity | 1300 Flowing Thought III | nothing | mana regen +3 | manaregen 2 | manaregen 0 | - | no |
| 34133 Fabled Shield of the Creator | 1298 Flowing Thought I | mana regen +1 | mana regen +1 | manaregen 6 | manaregen 0 | mana regen 0 → 1 | no |

Block C restores the spell and takes from each column what our spell gives, at most the column. P2002 has none of these columns, so its items give only the spell; clearing the whole column instead would match P2002.

### D. Already doubled (3 items)

**Status: in the main transaction (approved 2026-12-22).**

| Item | Worn spell | Spell gives | Column that repeats it | Server today → after block D | Can be obtained |
|---|---|---|---|---|---|
| 10909 Blade of Tactics | 1934 Rage of Tallon | AC +40, DEX +40, ATK +30 | attack 30 | ATK 90 → 30 | no |
| 11057 Ragebringer | 1927 Seething Fury | AC +30, ATK +40, haste +40% | attack 40, haste 40 | ATK 120 → 40, haste 40 → 40 | quest script |
| 31225 Tolan's Longsword of the Glade | 1964 Blessing of the Grove | AC +100, haste +40% | haste 40 | haste 40 → 40 | loot |

These already have their P2002 worn spell and a column that repeats part of it. ATK adds up: the column twice, the spell once. Haste doesn't, the higher value wins, so a haste column is only clutter. Block D takes the repeated columns away; the ATK left is the spell's, which is what the client counts.

### Also noted

- 1559 Zombie Flesh Bracer: P2002 has 478 Breath of the Dead (water breathing), ours 86 Enduring Breath (water breathing). Left alone.
- 19701 Wristband of the Brood: P2002 has 478 Breath of the Dead (water breathing), ours 86 Enduring Breath (water breathing). Left alone.
- 2660 GM-Uber Sword (worn 998 Haste): not in our item table.
- 137319 Tin Foil Hat (worn 1590 Bane of Nife): not in our item table.
- 137329 Grimror's Guard of the Plagues (worn 3923 Fury of Bertoxxulous): not in our item table.
- 137330 Ultor's Chestguard of Faith (worn 3503 Marr's Blessing): not in our item table.
- 137336 Sandals of Empowerment (worn 3660 Faerune): not in our item table.
- 137337 Bracer of Timeless Rage (worn 3552 Aura of Daring): not in our item table.
- Haste (998) is `101 + level`, capped at 150, so it gives level + 1 percent, in our `spells_new` and in the 2001 client's record (formula 102, 0x42351a); P2002 changed the base to 100. P2002's item levels follow the 2001 rule for some items (Flowing Black Silk Sash: level 20, 21%) and its own for others (Swirlspine Belt: level 16, 16%). The SQL gives every haste item the level that keeps its haste column's percentage (with no column, P2002's), so no haste changes: 60 of the 104 get a level one below P2002's; 26765 Silver Steel Cloak has level 0 in P2002 and gets 40 for its 41%.
- The server takes `wornlevel` as the spell's caster level and the client as its effect level; the client also refuses to equip an item whose effect level is 51 to 127 and above the player's (`CanUseItem`, 0x41ba72). Every restored level above 50 is at most the item's `reqlevel`, so that adds no new limit.
- The Trilogy item carries one effect, click before scroll before proc before worn (`BuildClassicItemFromInst`, `zone/trilogy_client.cpp`), so the client neither shows nor counts the worn spell of 34114 Fabled Ring of the Depths (click 352 Deadeye); 34115 Fabled Lurid Dagger (proc 2969 Shadow Creep); 34117 Fabled Spined Chain Mail (click 517 Bramblecoat). The server still applies it.
- Odd, not changed: for an item with a proc, `BuildClassicItemFromInst` sends the proc spell with `Worn.Type` as its effect type when that is set, and `click_effect_type` 2. Once an item with a proc has a worn spell, the client's worn sums (0x4238a2, 0x425c48) read its proc spell as a worn effect if the proc's record has a duration formula. Here: 34115 Fabled Lurid Dagger: proc 2969 goes out with effect type 2; it has no client record with a duration, so the client counts nothing.
- The 2001 client counts only the largest worn mana regen (0x425c48), so Flowing Thoughts don't stack. `Mob::GetEraWornEffectValue` does the same.

## The items

The level column gives the level the SQL sets, with P2002's in brackets where they differ. Columns are what the SQL changes.

### Main transaction (280)

| Item | Worn spell | Level | Gives | Columns | Can be obtained | P99 wiki | Notes |
|---|---|--:|---|---|---|---|---|
| 4583 Ceremonial Iksar Chestplate | 144 Regeneration | 45 | HP regen +5 | regen 5 → 0 | no | Kunark Era |  |
| 28952 Sanguine Robe | 144 Regeneration | 60 | HP regen +5 | regen 5 → 0 | no | - |  |
| 26009 Zlandicar's Heart | 144 Regeneration | 1 | HP regen +5 | regen 5 → 0 | loot, quest script | Velious Era |  |
| 32107 Cord of Invigoration | 145 Chloroplast | 0 | HP regen +10 | regen 10 → 0 | no | - |  |
| 28757 Heart of Fungus | 145 Chloroplast | 0 | HP regen +10 | regen 10 → 0 | no | - |  |
| 11613 Blazing Gauntlets of Fennin Ro | 254 Firefist | 45 | ATK +10 | attack 10 → 0 | no | Kunark Era |  |
| 4164 Rubicite Breastplate | 949 Rubicite Aura | 1 | HP regen +3 | regen 3 → 0 | loot | Classic Era |  |
| 9959 Band of Swirling Air | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 2920 Belt of Concordance | 998 Haste | 15 (16) | haste +16% | haste 16 → 0 | loot | Sky Era |  |
| 2921 Belt of Contention | 998 Haste | 20 (21) | haste +21% | haste 21 → 0 | loot | - |  |
| 2918 Belt of Iniquity | 998 Haste | 15 (16) | haste +16% | haste 16 → 0 | loot | - |  |
| 16151 Belt of Raging Nature | 998 Haste | 35 (36) | haste +36% | haste 36 → 0 | no | - |  |
| 2917 Belt of Tranquility | 998 Haste | 20 (21) | haste +21% | haste 21 → 0 | loot | Sky Era |  |
| 2922 Belt of Transience | 998 Haste | 20 (21) | haste +21% | haste 21 → 0 | loot | - |  |
| 26551 Belt of Virility | 998 Haste | 36 | haste +37% | haste 37 → 0 | no | - |  |
| 2919 Belt of Virtue | 998 Haste | 15 (16) | haste +16% | haste 16 → 0 | loot | - |  |
| 31334 Belt of the Destroyer | 998 Haste | 40 | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 11673 Belt of the Four Winds | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | quest script | Sky Era |  |
| 7087 Belt of the Grimling Skullcracker | 998 Haste | 10 | haste +11% | haste 11 → 0 | no | - |  |
| 2916 Belt of the Pine | 998 Haste | 15 (16) | haste +16% | haste 16 → 0 | loot | - |  |
| 11103 Bracers of Earthen Energy | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 16094 Broken Drivebelt | 998 Haste | 33 (34) | haste +34% | haste 34 → 0 | no | - |  |
| 31223 Brother Xave's Headband | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 2961 Chromatic Boots | 998 Haste | 5 (6) | haste +6% | haste 6 → 0 | no | - |  |
| 31379 Claw of Lightning | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 29457 Clawed Coat of Tyro | 998 Haste | 38 (39) | haste +39% | haste 39 → 0 | no | - |  |
| 11096 Clay Bracers of the Golem | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 22819 Cloak of Crystalline Waters | 998 Haste | 35 | haste +36% | haste 36 → 0 | loot | Velious Era |  |
| 11621 Cloak of Flames | 998 Haste | 35 | haste +36% | haste 36 → 0 | loot | Classic Era |  |
| 1627 Cloak of Piety | 998 Haste | 33 (34) | haste +34% | haste 34 → 0 | loot | Kunark Era |  |
| 26766 Cloak of the Black Wind | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 7167 Cloak of the Blind Wolf | 998 Haste | 15 | haste +16% | haste 16 → 0 | no | - |  |
| 31471 Cloak of the Fire Storm | 998 Haste | 39 | haste +40% | haste 40 → 0 | quest script | Velious Era |  |
| 28890 Cord of Midnight | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 16156 Cord of Temporal Weavings | 998 Haste | 44 (45) | haste +45% | haste 45 → 0 | no | - |  |
| 26025 Cowl of Mortality | 998 Haste | 35 | haste +36% | haste 36 → 0 | loot, quest script | Velious Era |  |
| 2612 Custom Cowl of Mortality | 998 Haste | 35 | haste +36% | haste 36 → 0 | quest script | Velious Era |  |
| 30817 Daring Sash of the Kin | 998 Haste | 22 (23) | haste +23% | haste 23 → 0 | no | - |  |
| 28902 Dark Wind Shroud | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 16097 Double Woven Kelp Cord | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 29177 Dragonscaled Gauntlets | 998 Haste | 24 (25) | haste +25% | haste 25 → 0 | no | - |  |
| 29180 Drakespine Belt | 998 Haste | 24 (25) | haste +25% | haste 25 → 0 | no | - |  |
| 7945 Earring of Endless Speed | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 30569 Envenomed Moccasins | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 34113 Fabled Shard from Unfathomable Depths | 998 Haste | 40 (41) | haste +41% | - | no | - |  |
| 27963 Fearsome Girdle | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 31235 Feeliux's Cord of Velocity | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 5836 Fist of Lightning | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 15803 Flame Gilded Cloak | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 1365 Flowing Black Silk Sash | 998 Haste | 20 | haste +21% | haste 21 → 0 | loot | Classic Era |  |
| 19144 Flowing Moss Mantle | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 28272 Flowing Red Silk Sash | 998 Haste | 5 (6) | haste +6% | haste 6 → 0 | no | Kunark Era |  |
| 7347 Gauntlet of the Fire Ring | 998 Haste | 30 (31) | haste +31% | haste 31 → 0 | no | - |  |
| 25857 Gauntlets of Dragon Slaying | 998 Haste | 40 | haste +41% | haste 41 → 0 | quest script | Velious Era |  |
| 31364 Girdle of Dark Power | 998 Haste | 40 | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 2716 Girdle of Faith | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | quest script | Sky Era |  |
| 5765 Girdle of Rapidity | 998 Haste | 30 (31) | haste +31% | haste 31 → 0 | loot | Chardok Revamp Era |  |
| 16155 Girdle of the Storm Giant | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 11698 Golden Sash of Tranquility | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | quest script | Sky Era |  |
| 28885 Gorget of Superiority | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 10911 Gray Suede Boots | 998 Haste | 32 (33) | haste +33% | haste 33 → 0 | no | - |  |
| 2960 Greater Guard of Haste | 998 Haste | 10 (11) | haste +11% | haste 11 → 0 | no | - |  |
| 24616 Grey Suede Boots | 998 Haste | 40 | haste +41% | haste 41 → 0 | loot | Kunark Era |  |
| 1630 Hangman's Noose | 998 Haste | 16 | haste +17% | haste 17 → 0 | no | Kunark Era |  |
| 32106 Jade Hoop of Speed | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 2959 Lesser Guard of Haste | 998 Haste | 5 (6) | haste +6% | haste 6 → 0 | no | - |  |
| 29456 Lungi of the Forbidden | 998 Haste | 38 (39) | haste +39% | haste 39 → 0 | no | - |  |
| 5401 Mithril Two-Handed Sword | 998 Haste | 30 | haste +31% | haste 31 → 0 | loot, quest script | Classic Era |  |
| 7194 Nightknife's Armband | 998 Haste | 20 (21) | haste +21% | haste 21 → 0 | no | - |  |
| 19727 Nightmarish Girdle | 998 Haste | 26 (27) | haste +27% | haste 27 → 0 | no | - |  |
| 2704 Pegasus-Hide Belt | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | quest script | Sky Era |  |
| 11562 Rakusha Cloak | 998 Haste | 35 (36) | haste +36% | haste 36 → 0 | loot | - |  |
| 27950 Ring of Dreadful Dreams | 998 Haste | 32 (33) | haste +33% | haste 33 → 0 | no | - |  |
| 10857 Robe of the Unknowable Dark | 998 Haste | 50 | haste +50% | haste 50 → 0 | no | - |  |
| 31317 Rocksmasher | 998 Haste | 40 | haste +41% | haste 41 → 0 | loot | Velious Era |  |
| 1620 Runebranded Girdle | 998 Haste | 26 (27) | haste +27% | haste 27 → 0 | loot | Kunark Era |  |
| 11601 Runed Bolster Belt | 998 Haste | 30 | haste +31% | haste 31 → 0 | loot | Classic Era |  |
| 19094 Sable Shoes of Flame | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 1623 Sash of the Dragonborn | 998 Haste | 23 (24) | haste +24% | haste 24 → 0 | loot, quest script | Kunark Era |  |
| 27949 Scalecracker | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 31469 Serrated Dragon Tooth | 998 Haste | 40 | haste +41% | haste 41 → 0 | quest script | Velious Era |  |
| 28888 Shadow Footpads | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 8145 Shadowy Assassin Sash | 998 Haste | 25 (26) | haste +26% | haste 26 → 0 | no | - |  |
| 28815 Shield of Holy Vigor | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 28818 Shield of Infused Power | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 26563 Shiny Trinket of Speed | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 8213 Shissar Arcanist Sash | 998 Haste | 35 (36) | haste +36% | haste 36 → 0 | no | - |  |
| 13674 Shroud of Survival | 998 Haste | 45 (46) | haste +46% | haste 46 → 0 | no | - |  |
| 27261 Shroud of the Dar Brood | 998 Haste | 33 | haste +34% | haste 34 → 0 | quest script | Velious Era |  |
| 1619 Siblisian Berserker Cloak | 998 Haste | 25 | haste +26% | haste 26 → 0 | loot | Kunark Era |  |
| 31461 Silver Bracelet of Speed | 998 Haste | 40 | haste +41% | haste 41 → 0 | quest script | Velious Era |  |
| 2746 Silver Chitin Hand Wraps | 998 Haste | 21 | haste +22% | haste 22 → 0 | loot | Velious Era |  |
| 27833 Silver Shiverback Hide Sash | 998 Haste | 30 | haste +31% | haste 31 → 0 | no | - |  |
| 26765 Silver Steel Cloak | 998 Haste | 40 (0) | haste +41% | haste 41 → 0 | no | - |  |
| 31203 Silvery Belt of Contention | 998 Haste | 20 | haste +21% | haste 21 → 0 | loot | Velious Era |  |
| 24753 Spiked Seahorse Hide Belt | 998 Haste | 33 (34) | haste +34% | haste 34 → 0 | loot | Velious Era |  |
| 1841 Sporali Gloves | 998 Haste | 8 (9) | haste +9% | haste 9 → 0 | loot | Warrens Era |  |
| 1348 Summoned: Muzzle of Mardu | 998 Haste | 10 (11) | haste +11% | haste 11 → 0 | no | - |  |
| 11550 Sunderfury | 998 Haste | 35 (36) | haste +36% | haste 36 → 0 | loot | - |  |
| 6953 Swiftclaw Sash | 998 Haste | 14 (15) | haste +15% | haste 15 → 0 | quest script | Stonebrunt Era |  |
| 2471 Swirlspine Belt | 998 Haste | 15 (16) | haste +16% | haste 16 → 0 | loot | - |  |
| 1624 Tolapumj's Robe | 998 Haste | 35 | haste +36% | haste 36 → 0 | loot | Kunark Era |  |
| 22820 Typhoon, Sword of the Tidalwave | 998 Haste | 35 | haste +36% | haste 36 → 0 | loot | Velious Era |  |
| 15873 Valiant Belt of Fallen Heroes | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 31208 Velium Swiftblade | 998 Haste | 35 (36) | haste +36% | haste 36 → 0 | no | Velious Era |  |
| 31353 Windraider's Belt | 998 Haste | 39 | haste +40% | haste 40 → 0 | loot | Velious Era |  |
| 28809 Windspeeder | 998 Haste | 40 | haste +41% | haste 41 → 0 | no | - |  |
| 8785 Woven Shim Choker | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 11054 Wristband of the Rathe | 998 Haste | 40 (41) | haste +41% | haste 41 → 0 | no | - |  |
| 29668 Wyvern Hide Boots | 998 Haste | 14 (15) | haste +15% | haste 15 → 0 | loot | Velious Era |  |
| 27266 Yelinak's Talisman | 998 Haste | 40 | haste +41% | haste 41 → 0 | loot, quest script | Velious Era |  |
| 26542 Bile Coated Codex | 1298 Flowing Thought I | 45 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 26528 Bile Stained Robes | 1298 Flowing Thought I | 51 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 8019 Bracelet of the Manawielder | 1298 Flowing Thought I | 55 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 1554 Brain of Cazic Thule | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | loot | Velious Era |  |
| 31462 Buckler of Insight | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 27279 Bulwark of Storms | 1298 Flowing Thought I | 55 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 1742 Choker of the Wretched | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 8730 Cogboggle's Clockwork Contraption | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 5742 Earring of Twisted Visions | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 28771 Earring of the Solstice | 1298 Flowing Thought I | 44 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 10230 Entwined Ring of the Ent | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 1547 Eye of Cazic Thule | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | loot | Velious Era |  |
| 7149 Eye of the Owlbear Mother | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 30538 Grey Dusted Wraps | 1298 Flowing Thought I | 55 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 8978 Guardian of the River | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 29450 Heritage of Secundae | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 11026 Manacle of the Wise | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 9323 Mask of Contemplation | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 31463 Mask of the Silver Eyes | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 1552 Robe of Inspiration | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | loot | Velious Era |  |
| 28910 Robe of Luring Shadows | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 28991 Rune of Judgment | 1298 Flowing Thought I | 60 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 1199 Runed Coldain Prayer Shawl | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 8895 Runed Coldain Prayer Shawl | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 26517 Sage Headdress of Consciousness | 1298 Flowing Thought I | 52 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 27312 Shroud of Unholiness | 1298 Flowing Thought I | 55 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 28944 Umbracite Hoop | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 26541 Wand of Musing | 1298 Flowing Thought I | 46 | mana regen +1 | manaregen 1 → 0 | no | - |  |
| 31465 White Dragon Idol | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 31466 White Dragon Statue | 1298 Flowing Thought I | 0 | mana regen +1 | manaregen 1 → 0 | quest script | Velious Era |  |
| 11308 Arantir's Bracelet of Discovery | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 15926 Belt of Thunderous Auras | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 8230 Bloodstained Robes | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9497 Cap of Drowned Souls | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9495 Circlet of the Victor | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 26539 Collar of Tavuel Xakreum | 1299 Flowing Thought II | 46 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 1746 Crown of Narandi | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | quest script | Velious Era |  |
| 7946 Crystal Enervated Armband | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 13653 Drape of Wings | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 10249 Earthtoned Band | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 11302 Elemental Bracelet of the Prime | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 25695 Entwood Earring | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9586 Exquisite Leather Cap | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 7972 Eye of Possession | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 34122 Fabled Collar of Tavuel Xakreum | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 34126 Fabled Jenniy's Two-tone Cuirass | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 28899 Floating Rune | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 26546 Itraer Insignia | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 28889 Living Symbol | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9419 Mace of the Disciple | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9462 Mask of the Insightful | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 32184 Orb of Mental Energy | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 30549 Polished Bone Collar | 1299 Flowing Thought II | 55 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 8736 Ring of Living Ore | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 11273 Scaled Avatar's Bracer | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 11283 Silken Augmenter's Bracelet | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 10234 Simple Ring of Purity | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9420 Staff of the Disciple | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 7951 Tome of Self Reflection | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9466 Veil of Bile | 1299 Flowing Thought II | 0 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 26559 Veil of Hidden Thought | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 11305 Vorshar's Manacle of the Blight | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 11280 Wanderer's Sylvan Bracer | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 29645 White Dragonscale Boots | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | quest script | Velious Era |  |
| 28820 Willful Dirk of Domination | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 26531 Wito xi Tetoracu | 1299 Flowing Thought II | 46 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 11198 Wristplates of Vengeful Fury | 1299 Flowing Thought II | 50 | mana regen +2 | manaregen 2 → 0 | no | - |  |
| 9488 Abalone Engraved Tribal Mask | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 1200 Blessed Coldain Prayer Shawl | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | quest script | - |  |
| 26582 Blood Veil of the Shissar | 1300 Flowing Thought III | 46 | nothing | manaregen 3 → 0 | no | - |  |
| 19545 Boots of Emblazoned Souls | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 27882 Boots of Flowing Slime | 1300 Flowing Thought III | 51 | nothing | manaregen 3 → 0 | no | - |  |
| 20000 Boots of the Khati Sha | 1300 Flowing Thought III | 50 | nothing | manaregen 3 → 0 | quest script | - |  |
| 15806 Cape Embroidered with Runes | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 9412 Chainmail of the Disciple | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 19548 Composers Boots | 1300 Flowing Thought III | 50 | nothing | manaregen 3 → 0 | no | - |  |
| 28938 Cord of Insight | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 7944 Cursed Halo of Thought | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 34105 Fabled Cloak of Destruction | 1300 Flowing Thought III | 55 | nothing | - | no | - |  |
| 34115 Fabled Lurid Dagger | 1300 Flowing Thought III | 0 | nothing | - | no | - | the client shows the proc 2969 Shadow Creep instead; proc 2969 goes out with effect type 2; it has no client record with a duration, so the client counts nothing |
| 34041 Fabled Short Sword of Flame | 1300 Flowing Thought III | 0 | nothing | - | no | - |  |
| 11324 Fire Crested Rune | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 15870 Flame Buckled Belt | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 26533 Geomantic Fingers of Focus | 1300 Flowing Thought III | 46 | nothing | manaregen 3 → 0 | no | - |  |
| 26545 Geomantic Focus | 1300 Flowing Thought III | 46 | nothing | manaregen 3 → 0 | no | - |  |
| 15872 Girdle of the Tactician | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 2581 Golden Leaf Earring | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | Velious Era |  |
| 26534 Helm of Grim Blessings | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 27272 Intricately Etched Seashell | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 19448 Jaylia's Boots of the Valiant | 1300 Flowing Thought III | 50 | nothing | manaregen 3 → 0 | no | - |  |
| 26783 Leggings of Judgment | 1300 Flowing Thought III | 50 | nothing | manaregen 3 → 0 | no | - |  |
| 26777 Leggings of Secrets | 1300 Flowing Thought III | 50 | nothing | manaregen 3 → 0 | no | - |  |
| 8732 Medallion of the Arcane Scientists | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | quest script | - |  |
| 11408 Phosphorescent Sleeves | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 19837 Planestriders Boots | 1300 Flowing Thought III | 50 | nothing | manaregen 3 → 0 | no | - |  |
| 10231 Puremetal Band | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 10945 Ring of Algae | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 26994 Ring of Evasion | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 31239 Sal`Varae's Robe of Darkness | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | loot | Velious Era |  |
| 8725 Shard from Unfathomable Depths | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 16257 Signet of the Arcane | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 28904 Steel Skin Cloak | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 8425 Tome of Grotesque Rites | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 8781 Twisted Twig Charm | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 28668 Wristguard of Keen Vision | 1300 Flowing Thought III | 0 | nothing | manaregen 3 → 0 | no | - |  |
| 28916 Belt of Dark Thought | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 8229 Bone Ring of Disharmony | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 9487 Burning Mask of Terror | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 26580 Claw of Vyzh`dra | 1301 Flowing Thought IV | 46 | nothing | manaregen 4 → 0 | no | - |  |
| 28964 Cloak of Frozen Flames | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 28992 Cloak of Glowing Embers | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 26567 Cloak of Mourning | 1301 Flowing Thought IV | 46 | nothing | manaregen 4 → 0 | no | - |  |
| 8359 Gebron's Demented Cloak | 1301 Flowing Thought IV | 55 | nothing | manaregen 4 → 0 | no | - |  |
| 8773 Gemstone Choker | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 11281 Kerasha's Sylvan Bracer | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 11402 Leaf-twined Guards | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 11309 Maelin's Bracelet of Lore | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 11303 Magi`Kot's Bangle of Convergence | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 26751 Mask of Piety | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 11306 Miragul's Bracelet of Risen Souls | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 30562 Nocnivin's Small Book of Logic | 1301 Flowing Thought IV | 55 | nothing | manaregen 4 → 0 | no | - |  |
| 11298 Romar's Bracer of Visions | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 11278 Rosrak's Bracer of the Primal | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 28978 Stein of Falling Tears | 1301 Flowing Thought IV | 0 | nothing | manaregen 4 → 0 | no | - |  |
| 11199 Ultor's Bracer of Faith | 1301 Flowing Thought IV | 50 | nothing | manaregen 4 → 0 | no | - |  |
| 30570 Velvet Slippers of Harmony | 1301 Flowing Thought IV | 55 | nothing | manaregen 4 → 0 | no | - |  |
| 27888 Viscid Slime Gloves | 1301 Flowing Thought IV | 51 | nothing | manaregen 4 → 0 | no | - |  |
| 30553 Yttrium Studded Veil | 1301 Flowing Thought IV | 55 | nothing | manaregen 4 → 0 | no | - |  |
| 8498 Ancient Burrower Hide Tunic | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 8497 Bile Drenched Flesh Robe | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 15840 Cloak of Flickering Flame | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 2498 Essence of Nature | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | Velious Era |  |
| 28946 Necklace of Endless Concepts | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 20609 Radiant Feather | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 15822 Shroud of the Stonecrafter | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 7870 Starred Yttrium Ring | 1302 Flowing Thought V | 0 | mana regen +5 | manaregen 5 → 0 | no | - |  |
| 10240 Band of Elder Understanding | 1303 Flowing Thought VI | 0 | nothing | manaregen 6 → 0 | no | - |  |
| 21998 Cape of Endless Torment | 1303 Flowing Thought VI | 0 | nothing | manaregen 6 → 0 | no | - |  |
| 15814 Cape of Flames | 1303 Flowing Thought VI | 0 | nothing | manaregen 6 → 0 | no | - |  |
| 26754 Shield of Energy | 1303 Flowing Thought VI | 0 | nothing | manaregen 6 → 0 | no | - |  |
| 26594 Shield of Ssraeshza | 1303 Flowing Thought VI | 55 | nothing | manaregen 6 → 0 | no | - |  |
| 26593 Shield of the Creator | 1303 Flowing Thought VI | 46 | nothing | manaregen 6 → 0 | no | - |  |
| 26784 Torch of Judgment | 1303 Flowing Thought VI | 0 | nothing | manaregen 6 → 0 | no | - |  |
| 27106 Circular Crystalline Formation | 1304 Flowing Thought VII | 0 | nothing | manaregen 7 → 0 | no | - |  |
| 26782 Mail of Judgment | 1304 Flowing Thought VII | 50 | nothing | manaregen 7 → 0 | no | - |  |
| 26776 Robe of Secrets | 1304 Flowing Thought VII | 50 | nothing | manaregen 7 → 0 | no | - |  |
| 25858 Belt of Dwarf Slaying | 1327 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | quest script | Velious Era |  |
| 34108 Fabled Wand of Cursed Souls | 1327 Aura of Battle | 0 | ATK +10, HP regen +2 | - | no | - |  |
| 9479 Lava Forged Face Guard | 1327 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 26761 Belt of Mastery | 1499 Aura of Battle | 60 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 30072 Belt of the Great Turtle | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | loot | Velious Era |  |
| 28947 Bone Necklace of Battle | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 31467 Boots of Silent Striding | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | quest script | Velious Era |  |
| 25044 Chestplate of Vindication | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | loot | Velious Era |  |
| 28943 Cloudy Mark | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 9239 Collar of Corrupted Flame | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 28957 Girdle of Focus | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 28931 Mask of Resiliance | 1499 Aura of Battle | 60 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 8789 Precious Cameo Pendant | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 28898 Sandals of Contemplation | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 31464 Silver Mask of the Slayer | 1499 Aura of Battle | 0 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | quest script | Velious Era |  |
| 5723 Spirit Wracked Cord | 1499 Aura of Battle | 49 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | quest script | Chardok Revamp Era |  |
| 29597 Stonewood Compound Bow | 1499 Aura of Battle | 61 | ATK +10, HP regen +2 | attack 10 → 0, regen 2 → 0 | no | - |  |
| 34114 Fabled Ring of the Depths | 1788 Truesight | 0 | see invisible, ultravision | - | no | - | the client shows the click 352 Deadeye instead |
| 20487 Swiftwind | 1929 Swift Spirit | 40 | ATK +30, haste +40% | attack 30 → 0, haste 40 → 0 | quest script | Epic Quests Era |  |
| 2735 Fungus Covered Scale Tunic | 2008 Fungal Regrowth | 46 | HP regen +15 | regen 15 → 0 | loot | Kunark Era |  |
| 28756 Fungus Patch Vest | 2008 Fungal Regrowth | 51 | HP regen +15 | regen 15 → 0 | no | - |  |
| 28951 Lunar Fungus Covered Tunic | 2008 Fungal Regrowth | 46 | HP regen +15 | regen 15 → 0 | no | - |  |
| 1137 Shroud of Longevity | 2008 Fungal Regrowth | 46 | HP regen +15 | regen 15 → 0 | loot | Velious Era |  |

### Decision B: the client lacks the spell (156)

| Item | Worn spell | Level | Gives | Columns | Can be obtained | P99 wiki | Notes |
|---|---|--:|---|---|---|---|---|
| 11447 Askr's Thunderous Armplates | 1229 Vengeance V | 0 | ATK +25 | attack 25 → 0 | no | - |  |
| 11450 Dumul's Sleeves of the Brute | 1229 Vengeance V | 50 | ATK +25 | attack 25 → 0 | no | - |  |
| 11441 Grimror's Sleeves of the Plagues | 1229 Vengeance V | 0 | ATK +25 | attack 25 → 0 | no | - |  |
| 10654 Moss Encrusted Band | 1229 Vengeance V | 0 | ATK +25 | attack 25 → 0 | no | - |  |
| 28659 Pauldrons of Devastation | 1229 Vengeance V | 0 | ATK +25 | attack 25 → 0 | no | - |  |
| 11444 Rizlona's Fiery Vambraces | 1229 Vengeance V | 50 | ATK +25 | attack 25 → 0 | no | - |  |
| 11438 Trydan's Armplates of Nobility | 1229 Vengeance V | 50 | ATK +25 | attack 25 → 0 | no | - |  |
| 15002 Chestguard of Enchanted Marble | 1230 Vengeance VII | 0 | ATK +35 | attack 35 → 0 | no | - |  |
| 14943 Immaculate Vest of the Fire Tyrant | 1230 Vengeance VII | 0 | ATK +35 | attack 35 → 0 | no | - |  |
| 14961 Mail of Storms | 1230 Vengeance VII | 0 | ATK +35 | attack 35 → 0 | no | - |  |
| 26982 Visor of the Berserker | 1230 Vengeance VII | 0 | ATK +35 | attack 35 → 0 | no | - |  |
| 28937 Breastplate of Speed | 2065 Fury of the Vah Shir | 40 | ATK +30, haste +40% | attack 30 → 0, haste 40 → 0 | no | - |  |
| 8496 Claw of the Savage Spirit | 2065 Fury of the Vah Shir | 40 | ATK +30, haste +40% | attack 30 → 0, haste 40 → 0 | no | - |  |
| 13688 Chitin Shoulders of Decay | 2191 Vengeance I | 0 | ATK +5 | attack 5 → 0 | no | - |  |
| 13684 Sable Lined Mantle | 2191 Vengeance I | 0 | ATK +5 | attack 5 → 0 | no | - |  |
| 28895 Shroud of Patience | 2191 Vengeance I | 0 | ATK +5 | attack 5 → 0 | no | - |  |
| 11172 Bracer of Emblazoned Souls | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 11144 Bracer of Enlightenment | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 11177 Composers Bracer | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 28945 Earring of Battle | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 28962 Earring of Falling Stars | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 34125 Fabled Belt of Mystical Protection | 2192 Vengeance II | 50 | ATK +10 | - | no | - |  |
| 20618 Fang of Flame | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 28939 Hoop of Chaos | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 11159 Jaylia's Valiant Bracer | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 11136 Kizrak's Bracer of Battle | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 11180 Planestriders Wristguard | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 28884 Ring of Rage | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 28893 Seething Mantle | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 20623 Signet of the Advisor | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 26750 Spiked Chain Leggings | 2192 Vengeance II | 0 | ATK +10 | attack 10 → 0 | no | - |  |
| 11140 Stanos' Wicked Bracer | 2192 Vengeance II | 50 | ATK +10 | attack 10 → 0 | no | - |  |
| 28886 Umbracite Bracer | 2192 Vengeance II | 60 | ATK +10 | attack 10 → 0 | no | - |  |
| 26760 Umbracite Plate Leggings | 2192 Vengeance II | 60 | ATK +10 | attack 10 → 0 | no | - |  |
| 14962 Algae Covered Chainmail | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11193 Askr's Thunderous Bracer | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11141 Bidilis' Bracer of the Elusive | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 10653 Black Basalt Band | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 28979 Cloak of Destruction | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 21996 Cloak of Ferocity | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 21997 Cloak of Wishes | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 12663 Composer's Gauntlets | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 28949 Dark Hand Wraps | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11196 Dumul's Bracer of the Brute | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 26775 Earring of Eradication | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 5760 Earring of Xaoth Kor | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 34117 Fabled Spined Chain Mail | 2193 Vengeance III | 0 | ATK +15 | - | no | - | the client shows the click 517 Bramblecoat instead |
| 12629 Gauntlets of Emblazoned Souls | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 13545 Gloves of the Khati Sha | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 28936 Great Cloak of Shadows | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 12626 Jaylia's Valiant Gauntlets | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 19439 Kizrak's Boots of Battle | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 12666 Planestriders Gauntlets | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 9469 Radiant Mask of the Disease Lord | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11138 Raex's Bracer of Destruction | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 26992 Ring of Force | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11178 Rizlona's Fiery Bracer | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 28958 Sanguine Gloves | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 28798 Secrets of the Planes | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 19445 Slippers of Enlightenment | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 26753 Spiked Shoulderpads | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 19442 Stanos' Wicked Boots | 2193 Vengeance III | 50 | ATK +15 | attack 15 → 0 | no | - |  |
| 11879 Stormriders Gauntlets | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 28987 Thorny Chain Sleeves | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11146 Ton Po's Wristwraps of Composure | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 11163 Trydan's Bracer of Nobility | 2193 Vengeance III | 0 | ATK +15 | attack 15 → 0 | no | - |  |
| 28927 Umbral Vambraces | 2193 Vengeance III | 60 | ATK +15 | attack 15 → 0 | no | - |  |
| 19838 Askr's Thunderous Boots | 2194 Vengeance IV | 50 | ATK +20 | attack 20 → 0 | no | - |  |
| 28996 Bracer of Black Blood | 2194 Vengeance IV | 60 | ATK +20 | attack 20 → 0 | no | - |  |
| 20032 Dumul's Boots of the Brute | 2194 Vengeance IV | 50 | ATK +20 | attack 20 → 0 | no | - |  |
| 20621 Earthen Bile | 2194 Vengeance IV | 0 | ATK +20 | attack 20 → 0 | no | - |  |
| 19546 Grimror's Boots of the Plagues | 2194 Vengeance IV | 50 | ATK +20 | attack 20 → 0 | no | - |  |
| 16637 Leaf-jointed Cloak | 2194 Vengeance IV | 0 | ATK +20 | attack 20 → 0 | no | - |  |
| 28658 Mantle of Deadly Precision | 2194 Vengeance IV | 0 | ATK +20 | attack 20 → 0 | no | - |  |
| 26769 Mark of Shadows | 2194 Vengeance IV | 0 | ATK +20 | attack 20 → 0 | no | - |  |
| 28997 Pauldrons of Seething Darkness | 2194 Vengeance IV | 60 | ATK +20 | attack 20 → 0 | no | - |  |
| 19549 Rizlona's Fiery Boots | 2194 Vengeance IV | 50 | ATK +20 | attack 20 → 0 | no | - |  |
| 28995 Thorny Chain Helm | 2194 Vengeance IV | 0 | ATK +20 | attack 20 → 0 | no | - |  |
| 19449 Trydan's Boots of Nobility | 2194 Vengeance IV | 50 | ATK +20 | attack 20 → 0 | no | - |  |
| 26773 Crimson Runed Mask | 2195 Vengeance VI | 0 | ATK +30 | attack 30 → 0 | no | - |  |
| 13672 Exquisite Phoenix Feather Mantle | 2195 Vengeance VI | 65 | ATK +30 | attack 30 → 0 | no | - |  |
| 7767 Necklace of Reflected Flames | 2195 Vengeance VI | 0 | ATK +30 | attack 30 → 0 | no | - |  |
| 26771 Armguard of Shadows | 2196 Vengeance X | 0 | ATK +50 | attack 50 → 0 | no | - |  |
| 26770 Great Shadow Platemail | 2196 Vengeance X | 0 | ATK +50 | attack 50 → 0 | no | - |  |
| 26772 Leg Guard of Shadows | 2196 Vengeance X | 0 | ATK +50 | attack 50 → 0 | no | - |  |
| 7869 Heavy Yttrium Chestplate | 2306 Yttric Ventus | 50 | ATK +15, HP regen +4 | attack 15 → 0, regen 4 → 0 | no | - |  |
| 34033 Making of Gnomish Recharging Kits | 2568 Horrifying Visage | 0 | hate | - | no | - |  |
| 7774 Worm Eaten Skull Charm | 2686 Regeneration I | 0 | HP regen +1 | regen 1 → 0 | no | - |  |
| 9960 Circle of Blue Flame | 2687 Regeneration II | 0 | HP regen +2 | regen 2 → 0 | no | - |  |
| 15844 Fearsome Midnight Cloak | 2687 Regeneration II | 0 | HP regen +2 | regen 2 → 0 | no | - |  |
| 24783 Rotting Roaring Lion | 2687 Regeneration II | 55 | HP regen +2 | regen 2 → 0 | no | - |  |
| 25844 Pulsing Emerald Hoop | 2688 Regeneration III | 0 | HP regen +3 | regen 3 → 0 | no | - |  |
| 14747 Vest of Phoenix Feathers | 2688 Regeneration III | 0 | HP regen +3 | regen 3 → 0 | no | - |  |
| 19443 Bidilis' Boots of the Elusive | 3552 Aura of Daring | 50 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 22972 Clawed Earthcrafter's Hoop | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 28657 Fiery Crystal Guard | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 16154 Girdle of Earthen Stability | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 28650 Greaves of Furious Might | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 9485 Grimfaced Visor | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 28652 Pants of Furious Might | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 15824 Platinum Cloak of War | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 19440 Raex's Boots of Destruction | 3552 Aura of Daring | 50 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 16605 Seaweed Woven Leggings | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 13694 Sharkbone Plated Shoulderpads | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 19446 Ton Po's Sandals of Composure | 3552 Aura of Daring | 50 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 2630 Whispering Air Bangle | 3552 Aura of Daring | 0 | ATK +20, HP regen +2 | attack 20 → 0, regen 2 → 0 | no | - |  |
| 12816 Askr's Thunderous Gauntlets | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 9481 Baroque Half Mask of Solusek Ro | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12598 Bidilis' Gauntlet of the Elusive | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 11432 Bidilis' Sleeves of the Elusive | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 27818 Bow of the Tempest | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12054 Cord of the Pyre | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 13553 Dumul's Gloves of the Brute | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 31603 Girdle of Stability | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 28246 Gloves of Airy Mists | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12592 Great Mask of Flame | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12637 Grimror's Gauntlets of the Plagues | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 11429 Raex's Armplates of Destruction | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12595 Raex's Gauntlets of Destruction | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12664 Rizlona's Fiery Gauntlets | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 28663 Runewarded Belt | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 16255 Signet of Might | 3553 Aura of Bravery | 0 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12624 Ton Po's Gloves of Composure | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 11435 Ton Po's Sleeves of Composure | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 12627 Trydan's Gauntlets of Nobility | 3553 Aura of Bravery | 50 | ATK +30, HP regen +3 | attack 30 → 0, regen 3 → 0 | no | - |  |
| 16777 Askr's Thunderous Greaves | 3554 Aura of Valor | 50 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16717 Bidilis' Greaves of the Elusive | 3554 Aura of Valor | 50 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16787 Dumul's Leggings of the Brute | 3554 Aura of Valor | 50 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16763 Grimror's Greaves of the Plagues | 3554 Aura of Valor | 50 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16693 Raex's Greaves of Destruction | 3554 Aura of Valor | 50 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16771 Rizlona's Fiery Greaves | 3554 Aura of Valor | 0 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16727 Ton Po's Leggings of Composure | 3554 Aura of Valor | 0 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 16757 Trydan's Greaves of Nobility | 3554 Aura of Valor | 50 | ATK +40, HP regen +4 | attack 40 → 0, regen 4 → 0 | no | - |  |
| 7769 Talisman of the Elements | 3555 Aura of Resolution | 0 | ATK +50, HP regen +5 | attack 50 → 0, regen 5 → 0 | no | - |  |
| 8782 Necklace of Celestial Energy | 3627 Aura of Eternity | 0 | mana regen +5, HP regen +5 | manaregen 5 → 0, regen 5 → 0 | no | - |  |
| 8774 Talisman of Tainted Energy | 3627 Aura of Eternity | 0 | mana regen +5, HP regen +5 | manaregen 5 → 0, regen 5 → 0 | no | - |  |
| 28648 Cap of Flowing Time | 3632 Timespin | 0 | ATK +20, haste +40% | attack 20 → 0, haste 40 → 0 | no | - |  |
| 28605 Coif of Flowing Time | 3632 Timespin | 40 | ATK +20, haste +40% | attack 20 → 0, haste 40 → 0 | no | - |  |
| 7125 Earring of Corporeal Essence | 3632 Timespin | 0 | ATK +20, haste +40% | attack 20 → 0, haste 40 → 0 | no | - |  |
| 28647 Helm of Flowing Time | 3632 Timespin | 0 | ATK +20, haste +40% | attack 20 → 0, haste 40 → 0 | no | - |  |
| 11434 Armguards of Enlightenment | 3659 Refreshment | 50 | HP regen +3 | regen 3 → 0 | no | - |  |
| 11440 Armplates of Emblazoned Souls | 3659 Refreshment | 50 | HP regen +3 | regen 3 → 0 | no | - |  |
| 11443 Composers Vambraces | 3659 Refreshment | 50 | HP regen +3 | regen 3 → 0 | no | - |  |
| 11437 Jaylia's Valiant Vambraces | 3659 Refreshment | 50 | HP regen +3 | regen 3 → 0 | no | - |  |
| 11428 Kizrak's Armband of Battle | 3659 Refreshment | 50 | HP regen +3 | regen 3 → 0 | no | - |  |
| 11446 Planestriders Vambraces | 3659 Refreshment | 0 | HP regen +3 | - | no | - |  |
| 11449 Sleeves of the Khati Sha | 3659 Refreshment | 0 | HP regen +3 | regen 3 → 0 | no | - |  |
| 11431 Stanos' Wicked Sleeves | 3659 Refreshment | 50 | HP regen +3 | regen 3 → 0 | no | - |  |
| 20496 Spool of Woven Time | 3867 Spiritual Fury | 0 | ATK +25, mana regen +5 | attack 25 → 0, manaregen 5 → 0 | no | - |  |
| 28666 Wristband of Echoed Thoughts | 3867 Spiritual Fury | 0 | ATK +25, mana regen +5 | attack 25 → 0, manaregen 5 → 0 | no | - |  |
| 28662 Girdle of Restoration | 3868 Corporeal Fury | 0 | ATK +25, HP regen +5 | attack 25 → 0, regen 5 → 0 | no | - |  |
| 26987 Stone of Flowing Time | 3880 Aura of the Berserker | 0 | ATK +50, HP regen +10 | attack 50 → 0, regen 10 → 0 | no | - |  |
| 15881 Cord of Potential | 3899 Composure | 0 | mana regen +3, HP regen +3 | manaregen 3 → 0, regen 3 → 0 | no | - |  |
| 7130 Earring of Influxed Gravity | 3899 Composure | 0 | mana regen +3, HP regen +3 | manaregen 3 → 0, regen 3 → 0 | no | - |  |
| 32109 Ring of Farsight | 3899 Composure | 0 | mana regen +3, HP regen +3 | manaregen 3 → 0, regen 3 → 0 | no | - |  |
| 32129 Ancient Combine Artifact | 3922 Echo of Anger | 50 | hate | - | no | - |  |

## The spells

The worn spells of the 441 items, as `spells_new` stores them (HP regen is effect 0, ATK 2, haste 11 as 100 + percent, mana regen 15).

| Spell | Client | Ours | P2002, where it differs | Items |
|---|---|---|---|--:|
| 144 Regeneration | 2001 file | HP regen 5 | same | 3 |
| 145 Chloroplast | 2001 file | HP regen 10 | same | 2 |
| 254 Firefist | 2001 file | ATK 1 (base + level / 2, max 10) | same | 1 |
| 949 Rubicite Aura | 2001 file | HP regen 3 | same | 1 |
| 998 Haste | 2001 file | haste 101 (base + level, max 150) | haste 100 (base + level, max 150) | 104 |
| 1229 Vengeance V | empty record | ATK 25 | same | 7 |
| 1230 Vengeance VII | empty record | ATK 35 | same | 4 |
| 1298 Flowing Thought I | 2001 file | mana regen 1 | same | 31 |
| 1299 Flowing Thought II | 2001 file | mana regen 2 | same | 38 |
| 1300 Flowing Thought III | 2001 file | mana regen 0 | mana regen 3 | 39 |
| 1301 Flowing Thought IV | 2001 file | mana regen 0 | mana regen 4 | 23 |
| 1302 Flowing Thought V | 2001 file | mana regen 5 | same | 8 |
| 1303 Flowing Thought VI | 2001 file | mana regen 0 | mana regen 6 | 7 |
| 1304 Flowing Thought VII | 2001 file | mana regen 0 | mana regen 7 | 3 |
| 1327 Aura of Battle | 2001 file | HP regen 2, ATK 10 | same | 3 |
| 1499 Aura of Battle | 2001 file | HP regen 2, ATK 10 | same | 14 |
| 1788 Truesight | 2001 file | see invisible 1, ultravision 1 | same | 1 |
| 1929 Swift Spirit | 2001 file | haste 140, ATK 30 | same | 1 |
| 2008 Fungal Regrowth | 2001 file | HP regen 5 (base + level / 2, max 15) | HP regen 15 | 4 |
| 2065 Fury of the Vah Shir | empty record | ATK 30, haste 140 | same | 2 |
| 2191 Vengeance I | empty record | ATK 5 | same | 3 |
| 2192 Vengeance II | empty record | ATK 10 | same | 18 |
| 2193 Vengeance III | empty record | ATK 15 | same | 33 |
| 2194 Vengeance IV | empty record | ATK 20 | same | 13 |
| 2195 Vengeance VI | empty record | ATK 30 | same | 3 |
| 2196 Vengeance X | empty record | ATK 50 | same | 3 |
| 2306 Yttric Ventus | empty record | HP regen 4, ATK 15 | same | 1 |
| 2568 Horrifying Visage | empty record | hate 10 | same | 1 |
| 2686 Regeneration I | empty record | HP regen 1 | same | 1 |
| 2687 Regeneration II | empty record | HP regen 2 | same | 3 |
| 2688 Regeneration III | empty record | HP regen 3 | same | 2 |
| 3552 Aura of Daring | 3000 or above | HP regen 2, ATK 20 | same | 13 |
| 3553 Aura of Bravery | 3000 or above | HP regen 3, ATK 30 | same | 20 |
| 3554 Aura of Valor | 3000 or above | HP regen 4, ATK 40 | same | 8 |
| 3555 Aura of Resolution | 3000 or above | HP regen 5, ATK 50 | same | 1 |
| 3627 Aura of Eternity | 3000 or above | mana regen 5, HP regen 5 | same | 2 |
| 3632 Timespin | 3000 or above | haste 140 (base + level, max 140), ATK 20 | same | 4 |
| 3659 Refreshment | 3000 or above | HP regen 3 | same | 8 |
| 3867 Spiritual Fury | 3000 or above | mana regen 5, ATK 25 | same | 2 |
| 3868 Corporeal Fury | 3000 or above | HP regen 5, ATK 25 | same | 1 |
| 3880 Aura of the Berserker | 3000 or above | HP regen 10, ATK 50 | same | 1 |
| 3899 Composure | 3000 or above | mana regen 3, HP regen 3 | same | 3 |
| 3922 Echo of Anger | 3000 or above | hate 15 | same | 1 |
