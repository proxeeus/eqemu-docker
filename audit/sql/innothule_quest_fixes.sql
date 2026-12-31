-- Innothule Swamp (innothule): the database half of the quest fixes. Run on the live database on 2026-12-31 (1 and 7 rows; Kintok left in).
--
-- 1. Forager Grikk, finding innothule-562b4d
--    Grikk (46011) moves from Exiled Frogloks (1722), which scowls at every player race, to the faction of the other froglok
--    foragers: npc_faction 451, primary Frogloks of Guk (251). The wiki and P2002 both have him there.
--    How he sees a player who never changed this faction (scowls = always attacks, threatening = 25% chance per check):
--      most races -499 dubious, no attack; dark elves -650 and ogres without a deity -750 threatening;
--      trolls and iksar -1000 scowls;
--      ogres of Rallos Zek -1000 (race -750, deity -250) scowls, so they still need invisibility or feign death;
--      followers of Bertoxxulous, Cazic-Thule and Innoruuk get another -1000, so scowls for any race.
--
-- 2. The later-era Guktan camp, finding innothule-86d690
--    Seven spawn points of playable frogloks (race 330, Legacy of Ykesha, 2003): Kor Trainer Galdok, Sergeant Herptol,
--    #Dar Strategist Guib, #Fipok Glubble, Brenengro Farshore, Clorka Swampera and Kippidora Landhopper.
--    Each NPC has only this one spawn point, and each spawngroup holds only that NPC. The npc_types, spawngroup and spawnentry
--    rows and grid 73 stay.
--
-- The current values come from the audit's copy of the database. Every change only touches rows that still have the old value,
-- so it is safe to run twice. If the first run shows another number than the comment behind it, look at the live row first.
--
-- Afterwards: restart the zone innothule. NPCs that are already up stay until then.

-- Before
SELECT id, name, npc_faction_id FROM npc_types WHERE id = 46011; -- Forager_Grikk, 19974
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 451; -- A_Froglok_Forager, 251
SELECT s.id, s.spawngroupID, n.id AS npc, n.name, n.level, n.race FROM spawn2 s
JOIN spawnentry e ON e.spawngroupID = s.spawngroupID JOIN npc_types n ON n.id = e.npcID
WHERE s.zone = 'innothule' AND s.id IN (25715, 25718, 25730, 25735, 42946, 42947, 42948) ORDER BY s.id; -- 7 rows, all race 330

-- 1. Grikk's faction
UPDATE npc_types SET npc_faction_id = 451
WHERE id = 46011 AND name = 'Forager_Grikk' AND npc_faction_id = 19974;
SELECT ROW_COUNT() AS grikk_faction; -- 1

-- 2. The Guktan camp
DELETE FROM spawn2 WHERE zone = 'innothule' AND (id, spawngroupID) IN (
  (25715, 129144), -- Kor_Trainer_Galdok, level 61
  (25718, 129147), -- Sergeant_Herptol, level 13
  (25730, 129161), -- #Dar_Strategist_Guib, level 55
  (25735, 129167), -- #Fipok_Glubble, level 12
  (42946, 45184),  -- Brenengro_Farshore, level 50
  (42947, 45185),  -- Clorka_Swampera, level 50
  (42948, 45186)   -- Kippidora_Landhopper, level 50
);
SELECT ROW_COUNT() AS guktan_camp; -- 7

-- Optional, not part of the finding: Yun_Trainer_Kintok (46071, level 61) is a Guktan of the same camp. He has no faction, so he
-- attacks nobody, and the audit left him out. Remove the "-- " to take him out too.
-- DELETE FROM spawn2 WHERE zone = 'innothule' AND id = 25731 AND spawngroupID = 129162; -- 1

-- After
SELECT id, name, npc_faction_id FROM npc_types WHERE id = 46011; -- 451
SELECT id FROM spawn2 WHERE id IN (25715, 25718, 25730, 25735, 42946, 42947, 42948); -- no rows

-- To undo:
-- UPDATE npc_types SET npc_faction_id = 19974 WHERE id = 46011 AND npc_faction_id = 451;
-- INSERT INTO spawn2 (id, spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid, path_when_zone_idle,
--   _condition, cond_value, animation, min_expansion, max_expansion, content_flags, content_flags_disabled) VALUES
--   (25715, 129144, 'innothule', 0, 790, -1616, -21.629999, 260, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL),
--   (25718, 129147, 'innothule', 0, 150, 1339, -30.25, 0, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL),
--   (25730, 129161, 'innothule', 0, 334, 2211, -17.75, 556, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL),
--   (25735, 129167, 'innothule', 0, -5, 1845, -23.25, 492, 600, 0, 73, 1, 0, 1, 0, -1, -1, NULL, NULL),
--   (42946, 45184, 'innothule', 0, 1366, -1295, -28, 0, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL),
--   (42947, 45185, 'innothule', 0, 1365, -1322, -28, 0, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL),
--   (42948, 45186, 'innothule', 0, 385, 2276, -11, 0, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL);
-- Only if you removed Kintok too:
--   (25731, 129162, 'innothule', 0, 925, -1328, -22.879999, 694, 600, 0, 0, 1, 0, 1, 0, -1, -1, NULL, NULL)
