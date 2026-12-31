-- Kerra Isle (kerraridge): the database half of the quest fixes. Run on the live database on 2026-12-31 (loot drop 89485).
--
-- Second Test of Kejaar, Sentinel Creot (38053) in Toxxulia Forest
--
-- 1. His head, finding kerraridge-5bbd03
--    Nothing drops Sentinel Creot's Head (12438). Creot shares loot table 88281 with 38 other sentinels, so he gets a table of his
--    own: a copy of 88281 (coin and both weapon rolls stay as they are) plus the head in every kill. Wiki and P2002: always.
--
-- 2. His faction, finding kerraridge-82a868
--    From npc_faction 20166 (Erudin_Sentinels) to 2935 (Tox_Sentinels), which no NPC uses. A kill then also raises Kerra Isle by 1;
--    the other four hits stay the same: High Council, High Guard and Merchants of Erudin -30, Heretics +1.
--    2935 differs from 20166 in two more ways, both as in P2002:
--      - his own faction becomes High Guard of Erudin (267) instead of High Council (266). He likes trolls, ogres and
--        iksar 125 points less (trolls and ogres: -625, threatening, instead of -500, dubious), dwarves 199 less, Erudites 50
--        more and the other races 0 to 50 less;
--      - he is hostile to the kobolds, snakes, spiders and undead of the forest and fights them on his patrol. He is no longer
--        hostile to Heretics.
--
-- The current values come from the audit's copy of the database (2026-12-19). Every change only touches rows that still have the
-- old value, so it is safe to run twice. If the first run shows another number than the comment behind it, look at the live row first.
--
-- Afterwards: restart the zone tox. A Creot who is already up keeps his old loot and faction.

-- Before
SELECT id, name, loottable_id, npc_faction_id FROM npc_types WHERE id = 38053; -- Sentinel_Creot, 88281, 20166
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 2935; -- Tox_Sentinels, 267
SELECT faction_id, value FROM npc_faction_entries WHERE npc_faction_id = 2935 AND value <> 0
ORDER BY faction_id; -- 265: 1, 266: -30, 267: -30, 289: -30, 382: 1
SELECT lootdrop_id, probability FROM loottable_entries WHERE loottable_id = 88281; -- 89057: 100, 89058: 50

-- 1. Loot table, only made while Creot still uses the shared one
INSERT INTO loottable (name, mincash, maxcash, avgcoin)
SELECT 'Sentinel_Creot', l.mincash, l.maxcash, l.avgcoin FROM loottable l
JOIN npc_types n ON n.loottable_id = l.id AND n.id = 38053
WHERE l.id = 88281 AND NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'Sentinel_Creot');
SELECT ROW_COUNT() AS new_loottable; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'Sentinel_Creot');

INSERT INTO lootdrop (name)
SELECT 'Sentinel_Creot_head' FROM DUAL
WHERE @lt IS NOT NULL AND NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'Sentinel_Creot_head');
SELECT ROW_COUNT() AS new_lootdrop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'Sentinel_Creot_head');

INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
SELECT @ld, 12438, 1, 0, 100 FROM DUAL WHERE @ld IS NOT NULL;
SELECT ROW_COUNT() AS head; -- 1

INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
SELECT @lt, @ld, 1, 1, 1, 100 FROM DUAL WHERE @lt IS NOT NULL AND @ld IS NOT NULL;
SELECT ROW_COUNT() AS head_in_table; -- 1

INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
SELECT @lt, e.lootdrop_id, e.multiplier, e.droplimit, e.mindrop, e.probability FROM loottable_entries e
WHERE e.loottable_id = 88281 AND @lt IS NOT NULL;
SELECT ROW_COUNT() AS shared_drops; -- 2

UPDATE npc_types SET loottable_id = @lt
WHERE id = 38053 AND name = 'Sentinel_Creot' AND loottable_id = 88281 AND @lt IS NOT NULL;
SELECT ROW_COUNT() AS creot_loot; -- 1

-- 2. Faction
UPDATE npc_types SET npc_faction_id = 2935
WHERE id = 38053 AND name = 'Sentinel_Creot' AND npc_faction_id = 20166;
SELECT ROW_COUNT() AS creot_faction; -- 1

-- After: 3 loot rows (the head at 100, 89057 at 100, 89058 at 50), faction 2935, the other sentinels still on 88281
SELECT n.id, n.name, n.npc_faction_id, l.name AS loottable, l.mincash, l.maxcash, e.lootdrop_id, e.probability,
  (SELECT COUNT(*) FROM lootdrop_entries d WHERE d.lootdrop_id = e.lootdrop_id AND d.item_id = 12438) AS has_head
FROM npc_types n JOIN loottable l ON l.id = n.loottable_id JOIN loottable_entries e ON e.loottable_id = l.id WHERE n.id = 38053;
SELECT COUNT(*) AS other_sentinels FROM npc_types WHERE loottable_id = 88281; -- 38

-- To undo:
-- UPDATE npc_types SET loottable_id = 88281, npc_faction_id = 20166 WHERE id = 38053 AND name = 'Sentinel_Creot';
-- DELETE e FROM loottable_entries e JOIN loottable l ON l.id = e.loottable_id WHERE l.name = 'Sentinel_Creot';
-- DELETE FROM loottable WHERE name = 'Sentinel_Creot';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name = 'Sentinel_Creot_head';
-- DELETE FROM lootdrop WHERE name = 'Sentinel_Creot_head';
