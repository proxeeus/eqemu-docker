-- Rivervale (rivervale): one kind of piranha tooth. Run on the live database on 2026-12-31.
--
-- Findings rivervale-646f58 (Healing Spells from Hendi) and rivervale-a51de1 (The Fishslayers): large piranhas drop two teeth that look
-- the same. Hendi, Fiddy, Marshal Lanena and the Piranha Bag recipe (9803) only take 13870. The other one, 13929, has no use anywhere and
-- is handed back. This gives its share of the drops to 13870. The chance that a piranha drops a tooth at all doesn't change, and neither
-- does the Fish Scales 13076 in the same lootdrops.
--
-- The seven lootdrops belong to the large piranhas of every zone that has them, not only Rivervale. 22796 is on loot table 5699, which no
-- NPC uses; it is changed too so that the wrong tooth can't come back with it.
--
-- Teeth 13929 that players already carry stay useless; they can be destroyed.
--
-- Safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, look at the live rows
-- first.
--
-- Afterwards: restart the zones, so that they load the new loot.

-- Before
SELECT lootdrop_id, item_id, chance FROM lootdrop_entries WHERE lootdrop_id IN (20876,20880,20884,20888,20892,20896,22796)
ORDER BY lootdrop_id, item_id; -- 20 rows: six times 13076 34, 13870 33, 13929 33; and 22796 with 13870 50, 13929 50

UPDATE lootdrop_entries SET chance = 66 WHERE item_id = 13870 AND lootdrop_id IN (20876,20880,20884,20888,20892,20896) AND chance = 33;
SELECT ROW_COUNT() AS teeth_66; -- 6
UPDATE lootdrop_entries SET chance = 100 WHERE item_id = 13870 AND lootdrop_id = 22796 AND chance = 50;
SELECT ROW_COUNT() AS teeth_100; -- 1
DELETE FROM lootdrop_entries WHERE item_id = 13929 AND lootdrop_id IN (20876,20880,20884,20888,20892,20896,22796);
SELECT ROW_COUNT() AS useless_teeth; -- 7

-- After
SELECT lootdrop_id, item_id, chance FROM lootdrop_entries WHERE lootdrop_id IN (20876,20880,20884,20888,20892,20896,22796)
ORDER BY lootdrop_id, item_id; -- 13 rows: six times 13076 34, 13870 66; and 22796 with 13870 100
SELECT COUNT(*) AS left_over FROM lootdrop_entries WHERE item_id = 13929; -- 0

-- To undo:
-- UPDATE lootdrop_entries SET chance = 33 WHERE item_id = 13870 AND lootdrop_id IN (20876,20880,20884,20888,20892,20896);
-- UPDATE lootdrop_entries SET chance = 50 WHERE item_id = 13870 AND lootdrop_id = 22796;
-- INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES
-- (20876,13929,1,0,33), (20880,13929,1,0,33), (20884,13929,1,0,33), (20888,13929,1,0,33), (20892,13929,1,0,33), (20896,13929,1,0,33),
-- (22796,13929,1,0,50);
