-- Bloogy Shellcracker (cobaltscar), Saucy Salted Seadragon Steak, finding cobaltscar-8e785a. Run on the live database on 2026-12-20 (new lootdrop 89473, fishing row 159).
--
-- wiki:Saucy_Salted_Seadragon_Steak names two sources the database lacks. Asked for on 2026-12-20:
--
-- 1. Sea Dragon Meat 22813 from Lord Koi`Doken (npc 124103, templeveeshan, spawn2 29788). The meat now drops from
--    Faydedar (100%, lootdrop 87852) and Kelorek`Dar (22.5%: lootdrop 11264 at 90%, 1 of 4 at weight 25).
--    Koi`Doken's loot table 7741 has only wear lootdrops (30961, 88549, 89368). It is his alone (no other npc_types row uses it).
--    His loot table rolls each lootdrop on its own probability (server/zone/loot.cpp:111), so a new lootdrop holding the
--    meat alone drops it on @chance percent of kills, beside his armour.
--
--    PLACEHOLDER rate: the wiki gives none. 22.5% copies Kelorek`Dar, the other Velious dragon that drops it.
--
-- 2. Saltwater Seaweed 19113 by fishing in Butcherblock (zone 68). Fishing picks one row by weight out of the zone's rows
--    plus the zone-0 rows the skill reaches (server/zone/forage.cpp:121, :170). Ocean of Tears (row 122) and Timorous Deep
--    (row 148) use weight 100, skill 50. The same row here gives Butcherblock 22757 100, seaweed 100, plus zone 0's 13076 50 and
--    13019 100. At skill 50+ that is 100/350, about 28.6% of catches, the same share as in Ocean of Tears. Below skill 50
--    nothing changes.
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8). templeveeshan was not booted when this ran.
-- A Koi`Doken already up keeps the loot he spawned with. Fishing is read from the database on every cast (forage.cpp:311),
-- so the seaweed can be caught straight away.

SET @chance = 22.5;

INSERT INTO lootdrop (name) VALUES ('7741_#Lord_Koi`Doken_Sea_Dragon_Meat'); -- 1 row
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (@ld, 22813, 1, 0, 100, 1); -- 1 row

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (7741, @ld, 1, 1, 1, @chance); -- 1 row

INSERT INTO fishing (zoneid, Itemid, skill_level, chance, npc_id, npc_chance, min_expansion, max_expansion)
VALUES (68, 19113, 50, 100, 0, 0, -1, -1); -- 1 row
