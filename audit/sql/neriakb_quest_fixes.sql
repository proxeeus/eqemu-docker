-- Neriak - Commons (neriakb): the database half of the quest fixes. Run on the live database on 2026-12-31.
--
-- Fire Goblin Runner, finding neriakb-c059ea: the goblin runner of Lavastorm (27021) has no loot, so the Goblin Supply Pouch 13886 that
--    Narex T`Vem wants has no source. He gets loot table 5705 (A_Goblin_Runner), which exists for him and which no NPC uses. It drops
--    the pouch 19% of the time and nothing else. The rate isn't changed here: neriakb_quest_fixes_2.sql raises it to 90%.
--
-- The change only touches the row while it still has no loot, so the file is safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zone lavastorm.

-- Before
SELECT id, name, loottable_id FROM npc_types WHERE id = 27021; -- goblin_runner, 0
SELECT COUNT(*) AS users_of_5705 FROM npc_types WHERE loottable_id = 5705; -- 0
SELECT e.loottable_id, e.lootdrop_id, e.probability, i.item_id, i.chance FROM loottable_entries e
JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id WHERE e.loottable_id = 5705; -- 1 row: 5705, 22820, 19, 13886, 100

-- The goblin runner's loot
UPDATE npc_types SET loottable_id = 5705
WHERE id = 27021 AND name = 'goblin_runner' AND loottable_id = 0
	AND EXISTS (SELECT 1 FROM loottable_entries WHERE loottable_id = 5705 AND lootdrop_id = 22820);
SELECT ROW_COUNT() AS runner_loot; -- 1

-- After
SELECT n.id, n.name, n.loottable_id, e.probability, i.item_id FROM npc_types n
JOIN loottable_entries e ON e.loottable_id = n.loottable_id JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id
WHERE n.id = 27021; -- 1 row: goblin_runner, 5705, 19, 13886

-- To undo (then restart lavastorm):
-- UPDATE npc_types SET loottable_id = 0 WHERE id = 27021 AND name = 'goblin_runner' AND loottable_id = 5705;
