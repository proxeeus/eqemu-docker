-- The Qeynos Aqueduct System (qcat): the database half of the quest fixes. RUN on the live database 2027-01-01.
--
-- 1. Rogue Epic Quest, finding qcat-0ed9fe: only the Renux Herkanor that Yendar Starpyre calls (56172, steamfont) carries the epic's loot
--    (Translated Parchment 18961, Jagged Diamond Dagger 7506 and the Ravenscale pieces), as on the wiki and in P2002. The guildmaster in
--    North Qeynos (2033) and the Renux in West Karana (12032) lose loottable 888, so killing them no longer skips half of the epic.
--    56172 gets the 10000 hp of the wiki's triggered Renux (now 20750). She hits for 104-250 (12032: 68-160), and unlike 12032 she can be
--    feared, as the wiki says.
--    Goes with content/quests/steamfont/Yendar_Starpyre.pl, which now calls 56172 instead of 12032.
-- 2. Trumpy's Head, finding qcat-5621f4 (also southkarana-5de733, Lord Grimlot's Love): both Lord Grimrots (14134, 14143) move from General KOS
--    to the Bloodsabers, so a friend of the Bloodsabers can hand in the skull. He still attacks everybody the Bloodsabers hate.
--    The factions and amounts for killing him are the wiki's. The wiki has -900 Bloodsabers for the living Grimrot and -30 for the undead one;
--    both share this faction set, so both get -30.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zones steamfont, qeynos2, qey2hh1 and southkarana.

-- Before
SELECT id, name, hp, loottable_id FROM npc_types WHERE id IN (2033, 12032, 56172); -- loottable 888 on all three, 56172 has 20750 hp
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 17; -- Lord_Grimrot, 5015
SELECT faction_id, value, npc_value FROM npc_faction_entries WHERE npc_faction_id = 17; -- one row: 5015, 0, 1
SELECT id, name FROM npc_types WHERE npc_faction_id = 17; -- only 14134 and 14143, both Lord_Grimrot

-- 1. Renux Herkanor
UPDATE npc_types SET loottable_id = 0 WHERE id IN (2033, 12032) AND loottable_id = 888;
SELECT ROW_COUNT() AS renux_loot_removed; -- 2
UPDATE npc_types SET hp = 10000 WHERE id = 56172 AND hp = 20750;
SELECT ROW_COUNT() AS renux_hp; -- 1

-- 2. Lord Grimrot
UPDATE npc_faction SET primaryfaction = 221 WHERE id = 17 AND primaryfaction = 5015;
SELECT ROW_COUNT() AS grimrot_primary; -- 1
DELETE FROM npc_faction_entries WHERE npc_faction_id = 17 AND faction_id = 5015;
SELECT ROW_COUNT() AS grimrot_kos_removed; -- 1
INSERT IGNORE INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES
	(17, 221, -30, 1, 0),	-- Bloodsabers
	(17, 296, -30, 1, 0),	-- Opal Darkbriar
	(17, 262, 10, 0, 0),	-- Guards of Qeynos
	(17, 280, 10, 0, 0),	-- Knights of Thunder
	(17, 341, 10, 0, 0);	-- Priests of Life
SELECT ROW_COUNT() AS grimrot_factions; -- 5

-- After
SELECT id, name, hp, loottable_id FROM npc_types WHERE id IN (2033, 12032, 56172); -- loottable 0, 0 and 888; 56172 has 10000 hp
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 17; -- 221
SELECT faction_id, value, npc_value FROM npc_faction_entries WHERE npc_faction_id = 17 ORDER BY faction_id; -- five rows

-- To undo (put quest::spawn2(12032 back in Yendar_Starpyre.pl too)
-- UPDATE npc_types SET loottable_id = 888 WHERE id IN (2033, 12032);
-- UPDATE npc_types SET hp = 20750 WHERE id = 56172;
-- UPDATE npc_faction SET primaryfaction = 5015 WHERE id = 17;
-- DELETE FROM npc_faction_entries WHERE npc_faction_id = 17;
-- INSERT INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES (17, 5015, 0, 1, 0);
