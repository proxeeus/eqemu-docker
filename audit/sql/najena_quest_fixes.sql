-- Najena (najena): the database half of The Visiting Priestess. Run on the live database on 2026-12-31 (NPC 41106).
--
-- 1. Findings najena-3b676e and najena-188f0e: the vengeful spirit that gives the Blued Two-Handed Hammer 6403.
--    New NPC 41106, a free id and the one P2002 uses. Zanotix Ixtaz calls it (content/quests/neriakb/Zanotix_Ixtaz.pl) and
--    content/quests/neriakb/vengeful_spirit.pl does the rest. It is a copy of 41104, with P2002's special abilities so that
--    nobody can kill it: 19 no melee damage, 20 no magic damage, 24 never attacks, 35 no harm from players.
--    It stays invisible (race 127), as on the wiki. If the client can't target it, see the line at the end.
--    41104 itself stays as it is. Draxiz still spawns it for the Innoruuk Disciple quest, where the Neriak audit needs a spy.
--
-- 2. Finding najena-54d0cf: a visiting priestess (44107) belongs to Priests of Innoruuk (340) instead of Najena (372), as her
--    hits and the wiki say. Only she uses faction set 19958. Her script now accepts apprehensive.
--
-- Safe to run twice: a second run stops at the NPC with a duplicate key error and changes nothing.
--
-- Afterwards: restart the zones neriakb and najena. Run this before anyone gives Zanotix a vial: without NPC 41106 he takes it
-- and no spirit comes.

-- Before: only 41104, and primaryfaction 372
SELECT id, name, race, special_abilities FROM npc_types WHERE id IN (41104, 41106);
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 19958;

-- 1. The spirit
INSERT INTO npc_types
  (id, special_abilities,
   name, level, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id,
   mindmg, maxdmg, attack_count, aggroradius, assistradius, face, luclin_hairstyle, luclin_haircolor, luclin_eyecolor,
   luclin_eyecolor2, luclin_beardcolor, ammo_idfile, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR,
   see_invis, AC, attack_speed, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA, see_hide, see_improved_hide, spawn_limit,
   trackable, exclude, flymode, exp_mod, show_name)
SELECT
   41106, '19,1^20,1^24,1^35,1',
   name, level, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id,
   mindmg, maxdmg, attack_count, aggroradius, assistradius, face, luclin_hairstyle, luclin_haircolor, luclin_eyecolor,
   luclin_eyecolor2, luclin_beardcolor, ammo_idfile, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR,
   see_invis, AC, attack_speed, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA, see_hide, see_improved_hide, spawn_limit,
   trackable, exclude, flymode, exp_mod, show_name
FROM npc_types WHERE id = 41104 AND name = 'vengeful_spirit';
SELECT ROW_COUNT() AS new_npc; -- 1

-- 2. The priestess. This table is MyISAM and can't be rolled back, so it comes last
UPDATE npc_faction SET primaryfaction = 340 WHERE id = 19958 AND primaryfaction = 372;
SELECT ROW_COUNT() AS priestess_faction; -- 1

-- After: 41104 and 41106, only 41106 with special abilities; primaryfaction 340
SELECT id, name, race, special_abilities FROM npc_types WHERE id IN (41104, 41106);
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 19958;

-- Only if the spirit can't be targeted in game: make it a visible ghost. Choose the race then; it isn't part of this file.

-- To undo (then restart neriakb and najena):
-- DELETE FROM npc_types WHERE id = 41106 AND name = 'vengeful_spirit';
-- UPDATE npc_faction SET primaryfaction = 372 WHERE id = 19958 AND primaryfaction = 340;
