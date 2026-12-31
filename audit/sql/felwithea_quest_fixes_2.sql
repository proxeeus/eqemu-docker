-- Northern Felwithe (felwithea), second file: Tunare Symbol Quests. Run on the live database on 2026-12-31.
--
-- 1. The dark elf courier, findings felwithea-484867, 10d909 and 8a0c73
--    Larik Z`Vole's death should bring a dark elf courier, but no such NPC exists. This adds him as npc 57140, the id the script
--    lfaydark/Larik_Z-Vole.pl now uses.
--      From the wiki: level 16, cleric, 500 hp, AC 70, damage 2 to 30, and the factions, which are those of Teir`Dal_Prophet (set 6232).
--      From P2002:    male.
--      The rest (resists, stats, speed, look) is copied from Larik 57115, a dark elf of level 17.
--    Loot table 4953 is made for him and belongs to nobody yet. It gave the head or the crate on 19% of kills. Now it gives both every
--    time, as in the wiki and in P2002.
--    His path is P2002's: from the place where he appears straight to the Teir`Dal camp, as new grid 86. The walk map connects the two
--    points in one search, 3980 units, a little over 2 minutes at his speed. Type 6 removes him at the end. The server waits twice at the
--    last point of such a grid, so a pause of 60 seconds keeps him in the camp for 2 minutes. The wiki gives him 3 to 5 minutes in all.
-- 2. The Divinatory Concoction, finding felwithea-92ba01
--    The brew can't fail, as in the wiki and in P2002.
--
-- grid and grid_entries are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for itself whether it
-- still has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows another number than the
-- comment behind it, stop and look at the live rows first.
--
-- Afterwards: restart the zone lfaydark. The recipe works at once.

-- Before
SELECT id, name FROM npc_types WHERE id = 57140 OR name = 'a_dark_elf_courier'; -- 0 rows
SELECT id, name, level, race, npc_faction_id FROM npc_types WHERE id IN (57066, 57115); -- Teir`Dal_Prophet 6232, Larik_Z`Vole 17, race 6
SELECT id, name FROM npc_types WHERE loottable_id = 4953; -- 0 rows
SELECT loottable_id, lootdrop_id, droplimit, mindrop, probability FROM loottable_entries WHERE loottable_id = 4953 OR lootdrop_id = 19812; -- 1 row: 1, 1, 19
SELECT item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 19812; -- 12514 and 19065, both 50
SELECT (SELECT COUNT(*) FROM grid WHERE id = 86 AND zoneid = 57) + (SELECT COUNT(*) FROM grid_entries WHERE gridid = 86 AND zoneid = 57) AS grid_86; -- 0
SELECT id, name, nofail FROM tradeskill_recipe WHERE id = 1353; -- divinatory concoction, 0

-- 1. The courier
INSERT INTO npc_types (id, name, level, race, class, bodytype, gender, hp, AC, mindmg, maxdmg, loottable_id, npc_spells_id, npc_faction_id,
	hp_regen_rate, mana_regen_rate, size, texture, helmtexture, face, special_abilities, aggroradius, assistradius, runspeed, walkspeed,
	attack_delay, MR, CR, DR, FR, PR, Corrup, PhR, STR, STA, DEX, AGI, _INT, WIS, CHA, see_invis, see_invis_undead, trackable)
SELECT 57140, 'a_dark_elf_courier', 16, 6, 2, 1, 0, 500, 70, 2, 30, 4953, 1, 6232,
	16, 16, l.size, l.texture, l.helmtexture, 0, l.special_abilities, l.aggroradius, l.assistradius, l.runspeed, l.walkspeed,
	l.attack_delay, l.MR, l.CR, l.DR, l.FR, l.PR, l.Corrup, l.PhR, l.STR, l.STA, l.DEX, l.AGI, l._INT, l.WIS, l.CHA, l.see_invis, l.see_invis_undead, 1
FROM npc_types l WHERE l.id = 57115 AND NOT EXISTS (SELECT 1 FROM npc_types x WHERE x.id = 57140);
SELECT ROW_COUNT() AS courier; -- 1

UPDATE loottable_entries SET probability = 100, droplimit = 0, mindrop = 0 WHERE loottable_id = 4953 AND lootdrop_id = 19812 AND probability = 19;
SELECT ROW_COUNT() AS loot_every_time; -- 1
UPDATE lootdrop_entries SET chance = 100 WHERE lootdrop_id = 19812 AND item_id IN (12514, 19065) AND chance = 50;
SELECT ROW_COUNT() AS head_and_crate; -- 2

INSERT INTO grid (id, zoneid, type, type2) SELECT 86, 57, 6, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM grid x WHERE x.id = 86 AND x.zoneid = 57);
SELECT ROW_COUNT() AS path; -- 1
INSERT INTO grid_entries (gridid, zoneid, number, x, y, z, heading, pause)
SELECT v.* FROM (SELECT 86 AS g, 57 AS zid, 1 AS n, -1150 AS x, 1930 AS y, 0 AS z, -1 AS h, 0 AS p UNION ALL SELECT 86, 57, 2, 1150, -885, -1.9, -1, 60) v
WHERE NOT EXISTS (SELECT 1 FROM grid_entries e WHERE e.gridid = 86 AND e.zoneid = 57);
SELECT ROW_COUNT() AS path_points; -- 2

-- 2. The concoction
UPDATE tradeskill_recipe SET nofail = 1 WHERE id = 1353 AND name = 'divinatory concoction' AND nofail = 0;
SELECT ROW_COUNT() AS concoction; -- 1

-- After
SELECT id, name, level, race, class, gender, hp, AC, mindmg, maxdmg, loottable_id, npc_faction_id, npc_spells_id, runspeed FROM npc_types WHERE id = 57140;
SELECT e.droplimit, e.mindrop, e.probability, d.item_id, i.name, d.chance FROM loottable_entries e JOIN lootdrop_entries d ON d.lootdrop_id = e.lootdrop_id
JOIN items i ON i.id = d.item_id WHERE e.loottable_id = 4953; -- 2 rows: 0, 0, 100, chance 100
SELECT g.type, g.type2, e.number, e.x, e.y, e.z, e.pause FROM grid g JOIN grid_entries e ON e.gridid = g.id AND e.zoneid = g.zoneid
WHERE g.id = 86 AND g.zoneid = 57 ORDER BY e.number; -- 2 rows
SELECT id, nofail FROM tradeskill_recipe WHERE id = 1353; -- 1

-- To undo:
-- DELETE FROM npc_types WHERE id = 57140 AND name = 'a_dark_elf_courier';
-- UPDATE loottable_entries SET probability = 19, droplimit = 1, mindrop = 1 WHERE loottable_id = 4953 AND lootdrop_id = 19812;
-- UPDATE lootdrop_entries SET chance = 50 WHERE lootdrop_id = 19812 AND item_id IN (12514, 19065);
-- DELETE FROM grid_entries WHERE gridid = 86 AND zoneid = 57;
-- DELETE FROM grid WHERE id = 86 AND zoneid = 57;
-- UPDATE tradeskill_recipe SET nofail = 0 WHERE id = 1353;
