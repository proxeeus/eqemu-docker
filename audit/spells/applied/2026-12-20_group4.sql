-- Spell audit, group 4 (decided 2026-12-20). Backups: bak_npc_spells_entries_20261220_group4,
-- bak_npc_spells_20261220_group4, bak_spawnentry_20261220_group4.

-- A. Later spells in class and pet default lists: the NPCs keep their other spells.
DELETE FROM npc_spells_entries WHERE id = 187;  -- Default Necromancer List: 3571 Torbas' Poison Blast (cast, type 1, levels 49-53)
DELETE FROM npc_spells_entries WHERE id = 188;  -- Default Necromancer List: 3572 Torbas' Venom Blast (cast, type 1, levels 54-255)
DELETE FROM npc_spells_entries WHERE id = 292;  -- Default Magician List: 1394 Maelstrom of Electricity (cast, type 1, levels 60-63)
DELETE FROM npc_spells_entries WHERE id = 769;  -- Default Paladin List: 2581 Cease (cast, type 1, levels 9-14)
DELETE FROM npc_spells_entries WHERE id = 770;  -- Default Paladin List: 2582 Desist (cast, type 1, levels 15-29)
DELETE FROM npc_spells_entries WHERE id = 1028;  -- Default Beastlord List: 2068 Blast of Frost (cast, type 1, levels 15-57)
DELETE FROM npc_spells_entries WHERE id = 1040;  -- Default Beastlord List: 3689 Malaria (cast, type 256, levels 44-64)
DELETE FROM npc_spells_entries WHERE id = 1801;  -- Default  Pet  Necromancer List: 3571 Torbas' Poison Blast (cast, type 1, levels 49-53)
DELETE FROM npc_spells_entries WHERE id = 1802;  -- Default  Pet  Necromancer List: 3572 Torbas' Venom Blast (cast, type 1, levels 54-255)
DELETE FROM npc_spells_entries WHERE id = 1906;  -- Default  Pet  Magician List: 1394 Maelstrom of Electricity (cast, type 1, levels 60-63)
DELETE FROM npc_spells_entries WHERE id = 2380;  -- Default  Pet  Druid List: 2520 Nature's Recovery (cast, type 2, levels 60-255)
DELETE FROM npc_spells_entries WHERE id = 2298;  -- Default  Pet  Druid List: 2877 Moonfire (cast, type 1, levels 60-64)
DELETE FROM npc_spells_entries WHERE id = 2438;  -- Default  Pet  Paladin List: 3683 Ethereal Cleansing (cast, type 2, levels 44-58)
DELETE FROM npc_spells_entries WHERE id = 2434;  -- Default  Pet  Paladin List: 3684 Light of Life (cast, type 2, levels 52-56)
DELETE FROM npc_spells_entries WHERE id = 2654;  -- Default  Pet  Beastlord List: 3689 Malaria (cast, type 256, levels 44-64)

-- B. What the P99 wiki says they cast.
UPDATE npc_spells_entries SET spellid = 976 WHERE id = 1452 AND spellid = 2252;  -- A Mature Chromadrac: Incinerating Spirit -> Phobocancel ("casts Boiling Blood and Phobocancel (dispel)")
UPDATE npc_spells SET attack_proc = 1697 WHERE id = 3041 AND attack_proc = 2098;  -- a_glare_lord: Nulling Void -> Recant Magic ("proc an AoE Recant Magic on melee")

-- D. NPCs that aren't era content keep no later spell.
DELETE FROM npc_spells_entries WHERE id = 1447;  -- Queen Nhyalia: 2262 Annulling Spirit
DELETE FROM npc_spells_entries WHERE id = 1448;  -- Mistress of the Darkwater: 3784 Drowning Panic

-- E. Out of era (no P99 page; Megalodon and Guardian are level 70): they no longer spawn.
-- Undo: DELETE FROM spawn2_disabled WHERE spawn2_id IN (223345, 9866, 1005) AND instance_id = 0;
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (223345, 0, 1);  -- #Ancient_Megalodon, lakerathe
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (9866, 0, 1);  -- Praklion_of_the_Cauldron, cauldron
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (1005, 0, 1);  -- The_Chilling_Terror, permafrost
-- #Guardian_of_the_Seal shares spawn group 38388 (hole) 50/50 with Master_Yael: chance 0 leaves Yael every time.
-- Undo: UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 38388 AND npcID = 39115;
UPDATE spawnentry SET chance = 0 WHERE spawngroupID = 38388 AND npcID = 39115;
