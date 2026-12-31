-- Plane of Hate (hateplane): the Lord of Ire gets a spawn point, finding hateplane-04c036. Run on the live database on 2026-12-31.
--
-- He exists as NPC 186154, with his loot, but nothing spawns him. Without him Bloodmoon and the Shield of the Immaculate only come from
-- Innoruuk.
--
-- The place
--    The wiki has him at /loc (502, -598), which is x -598, y 502 here. That point is inside the sloping outer wall: in the zone map the
--    only surfaces there are at z 159 and up, and the walk map has nothing on level 2. At z 105, as the audit proposed, he would stand in
--    the wall. The level floor (z 99.9) starts at x -568. He stands at x -560, on the same y, 38 units from the wiki's point. The walk map
--    connects that spot with the rest of the zone. z 103.69 is what other spawns on this floor have. He looks into the room, away from the
--    wall (heading 128); the heading is my choice.
-- The timer
--    Three days, always him, like the other mini-bosses here. The wiki has a 34% chance with a placeholder, and 72 hours give or take 12.
--
-- The spawn tables are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for itself whether it still
-- has something to do, so the file is safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zone hateplane.

-- Before
SELECT id, name, level, loottable_id, AC, hp, attack_delay, special_abilities FROM npc_types WHERE id = 186154; -- 1 row: Lord_of_Ire, 55, 1962, 200, 32128, 30, empty
SELECT COUNT(*) AS spawn_entries FROM spawnentry WHERE npcID = 186154; -- 0
SELECT COUNT(*) AS name_taken FROM spawngroup WHERE name = 'hateplane_Lord_of_Ire'; -- 0

-- 1. His spawn point
INSERT INTO spawngroup (name, delay, mindelay, despawn_timer)
SELECT 'hateplane_Lord_of_Ire', 0, 15000, 100 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM spawngroup g WHERE g.name = 'hateplane_Lord_of_Ire')
  AND NOT EXISTS (SELECT 1 FROM spawnentry e WHERE e.npcID = 186154);
SELECT ROW_COUNT() AS spawn_group; -- 1
INSERT INTO spawnentry (spawngroupID, npcID, chance)
SELECT g.id, 186154, 100 FROM spawngroup g WHERE g.name = 'hateplane_Lord_of_Ire'
  AND NOT EXISTS (SELECT 1 FROM spawnentry e WHERE e.npcID = 186154);
SELECT ROW_COUNT() AS spawn_entry; -- 1
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid, path_when_zone_idle)
SELECT g.id, 'hateplane', 0, -560, 502, 103.69, 128, 259200, 0, 0, 1 FROM spawngroup g WHERE g.name = 'hateplane_Lord_of_Ire'
  AND NOT EXISTS (SELECT 1 FROM spawn2 s WHERE s.spawngroupID = g.id);
SELECT ROW_COUNT() AS spawn_point; -- 1

-- 2. In line with the other mini-bosses, on the user's word
--    The raid audit of 2026-12-23 skipped him because he didn't spawn. He had AC 200, 32128 HP, an attack delay of 30 and no special
--    abilities, so he didn't summon and could be mezzed, charmed and feared. The others have AC 300, a delay of 18 and those immunities.
--    HP 13750 is from the wiki, same level (P2002: 32000 at level 56). Summon, immune to flee: from the wiki. The rest of the abilities is
--    what the others here share, and P2002 gives him most of it too. Hits (103-215, wiki 78-219) and regeneration stay.
UPDATE npc_types SET AC = 300, hp = 13750, attack_delay = 18, special_abilities = '1,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1^42,1'
WHERE id = 186154 AND name = 'Lord_of_Ire' AND AC = 200 AND hp = 32128 AND attack_delay = 30 AND IFNULL(special_abilities, '') = '';
SELECT ROW_COUNT() AS stats; -- 1

-- After
SELECT s.id, n.name, e.chance, s.zone, s.x, s.y, s.z, s.heading, s.respawntime FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
JOIN npc_types n ON n.id = e.npcID WHERE e.npcID = 186154; -- 1 row: hateplane, -560, 502, 103.69, 128, 259200
SELECT AC, hp, attack_delay, special_abilities FROM npc_types WHERE id = 186154; -- 300, 13750, 18, 1,1^10,1^...

-- To undo:
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'hateplane_Lord_of_Ire';
-- DELETE FROM spawnentry WHERE npcID = 186154;
-- DELETE FROM spawngroup WHERE name = 'hateplane_Lord_of_Ire';
-- UPDATE npc_types SET AC = 200, hp = 32128, attack_delay = 30, special_abilities = '' WHERE id = 186154;
