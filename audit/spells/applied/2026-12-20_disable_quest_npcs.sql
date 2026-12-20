-- Spell audit: quest NPCs that exist only for a later-era quest no longer spawn (2026-12-20). None has a P99 page.
-- Backup of the froglok's spawn group: bak_spawnentry_20261220_questnpcs.
-- Undo: DELETE FROM spawn2_disabled WHERE spawn2_id IN (23320, 7294, 21576, 12299, 22397) AND instance_id = 0;
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (23320, 0, 1);  -- Cedric_Trallus, stonebrunt (Broken Skull Rock)
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (7294, 0, 1);   -- Metallurgist_Mirakzin, steamfont (Broken Skull Rock)
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (21576, 0, 1);  -- Lingering_Axefall, lakeofillomen (later epic chain)
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (12299, 0, 1);  -- Assistant_Jeyular, oot (Phylactery quest)
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (22397, 0, 1);  -- Ixpacan, overthere (Demi Lich Skullcap)
-- an_old_froglok (guktop, Crown of Deceit) shares spawn group 64014 with two froglok ton shamans, who keep the spot.
-- Undo: UPDATE spawnentry SET chance = 34 WHERE spawngroupID = 64014 AND npcID = 65089;
UPDATE spawnentry SET chance = 0 WHERE spawngroupID = 64014 AND npcID = 65089;
