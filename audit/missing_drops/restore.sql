-- Three era weapons that dropped from nothing: Icy Blade (7237), Deadwood Stave (6623), Runebladed Sword of Night (3554).
-- NOT RUN. Read README.md first: it gives the source of every value and the points to decide.
-- Apply by hand, in the eqemu-docker folder, then restart the zones (kaesora and kithicor read these tables when they boot):
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/missing_drops/restore.sql
-- Undo: rollback.sql, the same way.
--
-- npc_types and the loot tables are InnoDB, so part 1 is one transaction. spawngroup, spawnentry and spawn2 are MyISAM: a transaction
-- does not cover them. They come last, in part 2, so an error in part 1 stops the client before any spawn is touched.
-- Every UPDATE names the old value and every INSERT checks first: a second run changes nothing, and rows edited since are skipped.
-- No regen value of an existing NPC is changed. The new NPC takes the regen of the ravener it is copied from (88069).

-- ==== Part 1: NPCs and loot (InnoDB) ====
START TRANSACTION;

-- 1a. hungered_ravener, new NPC 88095: a copy of gorged_ravener 88069 (level 35 warrior, race 159), with its own faction and loot.
--     If 88095 is in use by another NPC the INSERT fails, and nothing is applied.
CREATE TEMPORARY TABLE tmp_hungered_ravener AS SELECT * FROM npc_types WHERE id = 88069 AND name = 'gorged_ravener' AND level = 35;
UPDATE tmp_hungered_ravener SET id = 88095, name = 'hungered_ravener', npc_faction_id = 3780, loottable_id = 2017;
INSERT INTO npc_types SELECT t.* FROM tmp_hungered_ravener t
  WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = 88095 AND n.name = 'hungered_ravener');
DROP TEMPORARY TABLE tmp_hungered_ravener;

-- 1b. Its loot table 2017 (no NPC uses it today): 30% for one weapon, Icy Blade 75 / Luminary Two Handed Sword 25 (wiki).
--     Before: 7%, 50 / 50. Decision A in the README.
UPDATE loottable_entries SET probability = 30 WHERE loottable_id = 2017 AND lootdrop_id = 8065 AND probability = 7;
UPDATE lootdrop_entries SET chance = 75 WHERE lootdrop_id = 8065 AND item_id = 7237 AND chance = 50;
UPDATE lootdrop_entries SET chance = 25 WHERE lootdrop_id = 8065 AND item_id = 5626 AND chance = 50;

-- 1c. warder_of_Xalgoz 88086: magic attacks, immune to fleeing (P2002; the wiki has the fleeing part). It had no special abilities.
UPDATE npc_types SET special_abilities = '10,1^21,1' WHERE id = 88086 AND name = 'warder_of_Xalgoz' AND special_abilities = '';

-- 1d. Deadwood Stave: a lootdrop of its own on the warder's table, 25% (P2002). The rest of table 1895 stays as it is. Decision B.
INSERT INTO lootdrop (name) SELECT '1895_Warder_of_Xalgoz_Stave' FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = '1895_Warder_of_Xalgoz_Stave');
SET @stave = (SELECT MIN(id) FROM lootdrop WHERE name = '1895_Warder_of_Xalgoz_Stave');
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
  SELECT @stave, 6623, 1, 1, 100, 1 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM lootdrop_entries WHERE lootdrop_id = @stave AND item_id = 6623);
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
  SELECT 1895, @stave, 1, 1, 1, 25 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM loottable_entries WHERE loottable_id = 1895 AND lootdrop_id = @stave);

-- 1e. Runebladed Sword of Night: a lootdrop of its own on Brigadier G`tav's table, 5% (P2002), not worn (P2002, wiki). Decision C.
INSERT INTO lootdrop (name) SELECT '87696_Brigadier_G`tav_Runeblade' FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = '87696_Brigadier_G`tav_Runeblade');
SET @rune = (SELECT MIN(id) FROM lootdrop WHERE name = '87696_Brigadier_G`tav_Runeblade');
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
  SELECT @rune, 3554, 1, 0, 100, 1 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM lootdrop_entries WHERE lootdrop_id = @rune AND item_id = 3554);
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
  SELECT 87696, @rune, 1, 1, 1, 5 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM loottable_entries WHERE loottable_id = 87696 AND lootdrop_id = @rune);

COMMIT;

-- ==== Part 2: spawns in Kaesora (MyISAM). No spawn2 row is added, and no position or respawn time changes ====

-- 2a. hungered_ravener at 25% on spawn2 20965 (-646.5, 181), the back room of the burned house: the wiki's point and P2002's.
UPDATE spawnentry SET chance = 25 WHERE spawngroupID = 87077 AND npcID = 88038 AND chance = 33;
UPDATE spawnentry SET chance = 25 WHERE spawngroupID = 87077 AND npcID = 88039 AND chance = 33;
UPDATE spawnentry SET chance = 25 WHERE spawngroupID = 87077 AND npcID = 88083 AND chance = 34;
INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT 87077, 88095, 25 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = 87077 AND npcID = 88095);

-- 2b. warder_of_Xalgoz at 20% on spawn2 20961 (-514, 63), a static spawn: the wiki's point.
UPDATE spawnentry SET chance = 20 WHERE spawngroupID = 87073 AND npcID IN (88009, 88036, 88037, 88040) AND chance = 25;
INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT 87073, 88086, 20 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = 87073 AND npcID = 88086);

-- 2c. warder_of_Xalgoz at 20% on spawn2 20942 (-450, 210), a wandering spawn: P2002's point. Its group 87055 also feeds two other
--     patrols (20940, 20941), so this point gets a group of its own: the same skeletal_warder at 80%, the warder at 20%.
INSERT INTO spawngroup (name, spawn_limit, dist, max_x, min_x, max_y, min_y, delay, mindelay, despawn, despawn_timer, wp_spawns)
  SELECT 'kaesora_warder_of_Xalgoz', spawn_limit, dist, max_x, min_x, max_y, min_y, delay, mindelay, despawn, despawn_timer, wp_spawns
  FROM spawngroup WHERE id = 87055 AND NOT EXISTS (SELECT 1 FROM spawngroup g WHERE g.name = 'kaesora_warder_of_Xalgoz');
SET @warder = (SELECT id FROM spawngroup WHERE name = 'kaesora_warder_of_Xalgoz');
INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT @warder, 88028, 80 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = @warder AND npcID = 88028);
INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT @warder, 88086, 20 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = @warder AND npcID = 88086);
UPDATE spawn2 SET spawngroupID = @warder WHERE id = 20942 AND spawngroupID = 87055 AND @warder IS NOT NULL;

-- ==== Check: expect 4 rows (Icy Blade 22.5 at spawn chance 25; Deadwood Stave 25 at 20, twice; Runebladed Sword 5 at 33) ====
SELECT i.name AS item, n.id AS npc, n.name AS npc_name, s2.zone, s2.id AS spawn2_id, se.chance AS spawn_chance,
       lte.probability * le.chance / (SELECT SUM(x.chance) FROM lootdrop_entries x WHERE x.lootdrop_id = le.lootdrop_id) AS drop_chance
  FROM lootdrop_entries le
  JOIN items i ON i.id = le.item_id
  JOIN loottable_entries lte ON lte.lootdrop_id = le.lootdrop_id
  JOIN npc_types n ON n.loottable_id = lte.loottable_id
  JOIN spawnentry se ON se.npcID = n.id
  JOIN spawn2 s2 ON s2.spawngroupID = se.spawngroupID
  WHERE le.item_id IN (7237, 6623, 3554) ORDER BY i.name, s2.id;
-- Expect 100 for each group.
SELECT spawngroupID, SUM(chance) AS total FROM spawnentry
  WHERE spawngroupID IN (87055, 87073, 87077) OR spawngroupID = @warder GROUP BY spawngroupID;

-- ==== Decisions left out (README). Uncomment what you want; rollback.sql undoes these too ====

-- Decision D: hungered_ravener on the second point of the house as well, spawn2 21006 (-646, 163.5), always a gorged_ravener now.
-- UPDATE spawnentry SET chance = 75 WHERE spawngroupID = 87126 AND npcID = 88069 AND chance = 100;
-- INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT 87126, 88095, 25 FROM DUAL
--   WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = 87126 AND npcID = 88095);

-- Decision E: the warder's 3496 HP (P2002 and the wiki) in place of 2112, the server's value for level 34.
-- UPDATE npc_types SET hp = 3496 WHERE id = 88086 AND hp = 2112;

-- Decision F: Power of Water (magician epic) at the wiki's 35% on the hungered ravener, in place of 19%.
-- UPDATE loottable_entries SET probability = 35 WHERE loottable_id = 2017 AND lootdrop_id = 8068 AND probability = 19;
