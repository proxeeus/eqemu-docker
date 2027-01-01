-- South Qeynos (qeynos): second SQL file, for the quests that had an open question. RUN on the live database 2027-01-01. Values chosen by the user on 2027-01-01.
--
-- 1. Bandit Spectacles, finding qeynos-a411a6: the bandits of East Karana drop the Spectacle 12101 at 20%. The wiki has no rate. Loot table 4860
--    is used by these bandits only.
-- 2. Blackburrow Stout Shipment, finding qeynos-25912c: Gnasher Furgutt (4181, Qeynos Hills) moves from the Sabertooths of Blackburrow, who hate
--    everyone, to the Circle of Unseen Hands (20065). Then he talks to players and takes the note.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zones eastkarana and qeytoqrg.

-- Before
SELECT loottable_id, lootdrop_id, probability FROM loottable_entries WHERE loottable_id = 4860; -- 3 rows
SELECT COUNT(*) AS spectacle_drops FROM lootdrop_entries WHERE item_id = 12101; -- 0
SELECT id, name, npc_faction_id FROM npc_types WHERE id = 4181; -- 3995

-- 1. The spectacle
INSERT INTO lootdrop (name) SELECT 'eastkarana_bandit_spectacle' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'eastkarana_bandit_spectacle');
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'eastkarana_bandit_spectacle');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 12101, 1, 0, 100);
SELECT ROW_COUNT() AS spectacle; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (4860, @ld, 1, 1, 1, 20);
SELECT ROW_COUNT() AS bandits_drop_it; -- 1

-- 2. Gnasher
UPDATE npc_types SET npc_faction_id = 20065 WHERE id = 4181 AND name = 'Gnasher_Furgutt' AND npc_faction_id = 3995;
SELECT ROW_COUNT() AS gnasher; -- 1
