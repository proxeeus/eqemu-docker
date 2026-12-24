-- Undoes restore.sql, decisions D, E and F included. Self-contained; a second run changes nothing. Restart the zones after.
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/missing_drops/rollback.sql

-- ==== Spawns first (MyISAM, no transaction), so nothing spawns an NPC that is gone ====
SET @warder = (SELECT id FROM spawngroup WHERE name = 'kaesora_warder_of_Xalgoz');
UPDATE spawn2 SET spawngroupID = 87055 WHERE id = 20942 AND spawngroupID = @warder;
DELETE FROM spawnentry WHERE spawngroupID = @warder AND npcID IN (88028, 88086);
DELETE FROM spawngroup WHERE id = @warder AND name = 'kaesora_warder_of_Xalgoz';

DELETE FROM spawnentry WHERE spawngroupID = 87073 AND npcID = 88086;
UPDATE spawnentry SET chance = 25 WHERE spawngroupID = 87073 AND npcID IN (88009, 88036, 88037, 88040) AND chance = 20;

DELETE FROM spawnentry WHERE spawngroupID IN (87077, 87126) AND npcID = 88095;
UPDATE spawnentry SET chance = 33 WHERE spawngroupID = 87077 AND npcID IN (88038, 88039) AND chance = 25;
UPDATE spawnentry SET chance = 34 WHERE spawngroupID = 87077 AND npcID = 88083 AND chance = 25;
UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 87126 AND npcID = 88069 AND chance = 75;

-- ==== NPCs and loot (InnoDB) ====
START TRANSACTION;
SET @stave = (SELECT MIN(id) FROM lootdrop WHERE name = '1895_Warder_of_Xalgoz_Stave');
SET @rune = (SELECT MIN(id) FROM lootdrop WHERE name = '87696_Brigadier_G`tav_Runeblade');
DELETE FROM loottable_entries WHERE loottable_id = 1895 AND lootdrop_id = @stave;
DELETE FROM loottable_entries WHERE loottable_id = 87696 AND lootdrop_id = @rune;
DELETE FROM lootdrop_entries WHERE lootdrop_id = @stave AND item_id = 6623;
DELETE FROM lootdrop_entries WHERE lootdrop_id = @rune AND item_id = 3554;
DELETE FROM lootdrop WHERE id IN (@stave, @rune);

UPDATE loottable_entries SET probability = 7 WHERE loottable_id = 2017 AND lootdrop_id = 8065 AND probability = 30;
UPDATE loottable_entries SET probability = 19 WHERE loottable_id = 2017 AND lootdrop_id = 8068 AND probability = 35;
UPDATE lootdrop_entries SET chance = 50 WHERE lootdrop_id = 8065 AND item_id = 7237 AND chance = 75;
UPDATE lootdrop_entries SET chance = 50 WHERE lootdrop_id = 8065 AND item_id = 5626 AND chance = 25;

UPDATE npc_types SET special_abilities = '' WHERE id = 88086 AND special_abilities = '10,1^21,1';
UPDATE npc_types SET hp = 2112 WHERE id = 88086 AND hp = 3496;
DELETE FROM npc_types WHERE id = 88095 AND name = 'hungered_ravener';
COMMIT;
