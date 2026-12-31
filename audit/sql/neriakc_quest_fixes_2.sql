-- Neriak - 3rd Gate (neriakc), second part: the quests that had open questions. Run on the live database on 2026-12-31.
-- The first part, neriakc_quest_fixes.sql, ran on the live database on 2026-12-31. Values: suggested, accepted by the user the same day.
--
-- 1. Honeybugger Assassin, finding neriakc-790aba: both versions of Lil Honeybugger (33081, 33129) always drop the Halfling Head 13890
--    (lore: Lil Honeybugger's Head; P2002 has the same rate) and a Bandage 13009 (wiki, no rate given). They have no loot now.
-- 2. Innoruuk Symbol Quests, findings neriakc-da5e83 and neriakc-2a2568: NPC 41104, an unused copy of the vengeful spirit, becomes the
--    leatherfoot spy, who always drops the Head of a Halfling Spy 12497. Level, class, HP, AC, damage and See Hide are from the wiki;
--    resists, stats, attack delay and aggro radius are those of the other level 20 rogues here; faction set 17600 is Master Whoopal's,
--    with the same hits as on the wiki. His HP regeneration (30) isn't changed. Draxiz spawns him; he has no spawn point.
--    The spirit of The Visiting Priestess is another NPC (41106) and stays as it is.
-- 3. The Rogue Take, finding neriakc-0d9694: the Locked Chest 13891 on the sea floor of the Freeport harbor. Place from P2002, next to
--    the wiki's /loc; the zone map has the sea floor at -112. It comes back after 5 minutes, like the other ground spawn there.
-- 4. Beta Neutral, finding neriakc-db3ae4: the shop of Mizr N`Mar (500615) no longer sells the Top Rune of Fortune 10530 for nothing. Enynti in
--    Mistmoore drops it.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the first
-- run shows another number than the comment behind it, look at the live row first. ground_spawns and merchantlist are MyISAM and can't
-- be rolled back, so they come last; use the undo part.
--
-- Afterwards: restart the zones misty, neriakb, neriakc and freporte. Run this before anyone gives Draxiz the Leatherfoot Raider Orders:
-- without it he spawns the invisible spirit.

-- Before
SELECT id, name, level, race, loottable_id FROM npc_types WHERE id IN (33081, 33129, 41104); -- loottable_id 0; 41104 vengeful_spirit, 30, 127
SELECT COUNT(*) AS spy_spawns FROM spawnentry WHERE npcID = 41104; -- 0
SELECT COUNT(*) AS chests FROM ground_spawns WHERE item = 13891; -- 0
SELECT merchantid, slot, item FROM merchantlist WHERE merchantid = 500615 ORDER BY slot; -- 6 rows, slot 6 is 10530

-- 1. Lil Honeybugger
INSERT INTO loottable (name)
SELECT 'Lil_Honeybugger' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'Lil_Honeybugger');
SELECT ROW_COUNT() AS lil_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'Lil_Honeybugger');
INSERT INTO lootdrop (name)
SELECT 'Lil_Honeybugger_head' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'Lil_Honeybugger_head');
SET @head = (SELECT MIN(id) FROM lootdrop WHERE name = 'Lil_Honeybugger_head');
INSERT INTO lootdrop (name)
SELECT 'Lil_Honeybugger_bandage' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'Lil_Honeybugger_bandage');
SET @band = (SELECT MIN(id) FROM lootdrop WHERE name = 'Lil_Honeybugger_bandage');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES
  (@head, 13890, 1, 0, 100), (@band, 13009, 1, 0, 100);
SELECT ROW_COUNT() AS lil_items; -- 2
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES
  (@lt, @head, 1, 1, 1, 100), (@lt, @band, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @lt WHERE id IN (33081, 33129) AND name = 'Lil_Honeybugger' AND loottable_id = 0;
SELECT ROW_COUNT() AS lil_loot; -- 2

-- 2. The leatherfoot spy
INSERT INTO loottable (name)
SELECT 'a_leatherfoot_spy' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'a_leatherfoot_spy');
SELECT ROW_COUNT() AS spy_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'a_leatherfoot_spy');
INSERT INTO lootdrop (name)
SELECT 'a_leatherfoot_spy_head' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'a_leatherfoot_spy_head');
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'a_leatherfoot_spy_head');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 12497, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET name = '#a_leatherfoot_spy', level = 20, race = 11, class = 9, bodytype = 1, gender = 0, size = 3.5, hp = 504,
  mindmg = 8, maxdmg = 42, AC = 186, MR = 60, CR = 60, DR = 60, FR = 60, PR = 60, STR = 99, STA = 99, DEX = 99, AGI = 99, _INT = 99,
  WIS = 99, CHA = 99, attack_speed = 0, attack_delay = 30, aggroradius = 70, see_invis = 0, see_hide = 1, see_improved_hide = 0,
  npc_faction_id = 17600, loottable_id = @lt
WHERE id = 41104 AND name = 'vengeful_spirit' AND NOT EXISTS (SELECT 1 FROM spawnentry WHERE npcID = 41104);
SELECT ROW_COUNT() AS spy; -- 1

-- 3. The Locked Chest
INSERT INTO ground_spawns (zoneid, version, max_x, max_y, max_z, min_x, min_y, heading, name, item, max_allowed, comment, respawn_timer, fix_z)
SELECT 10, 0, -1154, -405, -108, -1154, -405, 0, 'IT63', 13891, 1, 'The Rogue Take', 300, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM ground_spawns x WHERE x.zoneid = 10 AND x.item = 13891);
SELECT ROW_COUNT() AS chest; -- 1

-- 4. Mizr's shop
DELETE FROM merchantlist WHERE merchantid = 500615 AND slot = 6 AND item = 10530;
SELECT ROW_COUNT() AS shop_rune; -- 1

-- After
SELECT n.id, n.name, n.level, n.race, n.npc_faction_id, i.item_id, e.probability, i.chance FROM npc_types n
JOIN loottable_entries e ON e.loottable_id = n.loottable_id JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id
WHERE n.id IN (33081, 33129, 41104) ORDER BY n.id, i.item_id; -- 5 rows: 13009 and 13890 twice, 12497 once, all 100
SELECT id, max_x, max_y, max_z, item, respawn_timer FROM ground_spawns WHERE item = 13891; -- 1 row
SELECT merchantid, slot, item FROM merchantlist WHERE merchantid = 500615 ORDER BY slot; -- 5 rows

-- To undo (then restart the four zones):
-- UPDATE npc_types SET loottable_id = 0 WHERE id IN (33081, 33129) AND name = 'Lil_Honeybugger';
-- UPDATE npc_types SET name = 'vengeful_spirit', level = 30, race = 127, class = 2, bodytype = 8, gender = 0, size = 0, hp = 1551, mindmg = 39, maxdmg = 101, AC = 107, MR = 100, CR = 100, DR = 100, FR = 100, PR = 100, STR = 140, STA = 140, DEX = 140, AGI = 140, _INT = 140, WIS = 140, CHA = 140, attack_speed = 2, attack_delay = 37, aggroradius = 0, see_invis = 1, see_hide = 1, see_improved_hide = 1, npc_faction_id = 19959, loottable_id = 0 WHERE id = 41104 AND name = '#a_leatherfoot_spy';
-- DELETE e FROM loottable_entries e JOIN loottable l ON l.id = e.loottable_id WHERE l.name IN ('Lil_Honeybugger', 'a_leatherfoot_spy');
-- DELETE FROM loottable WHERE name IN ('Lil_Honeybugger', 'a_leatherfoot_spy');
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name IN ('Lil_Honeybugger_head', 'Lil_Honeybugger_bandage', 'a_leatherfoot_spy_head');
-- DELETE FROM lootdrop WHERE name IN ('Lil_Honeybugger_head', 'Lil_Honeybugger_bandage', 'a_leatherfoot_spy_head');
-- DELETE FROM ground_spawns WHERE zoneid = 10 AND item = 13891 AND comment = 'The Rogue Take';
-- INSERT INTO merchantlist (merchantid, slot, item, faction_required, level_required, min_status, max_status, alt_currency_cost, classes_required, probability, bucket_name, bucket_value, bucket_comparison, min_expansion, max_expansion) VALUES (500615, 6, 10530, -1100, 0, 0, 255, 0, 65535, 100, '', '', 0, -1, -1);
