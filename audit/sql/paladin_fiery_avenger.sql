-- The Fiery Avenger, findings airplane-bc03e2, airplane-7e3990 and airplane-90b63a. Run on the live database on 2026-12-18.
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Swords that players already have change
-- too.

-- airplane-bc03e2: the Lich of Miragul (30145, race 60 skeleton, necromancer) has body type 1 (humanoid). Charm spells for
-- undead check the body type (server/zone/spells.cpp:2251), so a necromancer can't charm him for the hand-in; only an
-- enchanter or bard can. 763 of the 802 skeleton NPCs have body type 3 (undead). The wiki doesn't give his body type, so
-- this is inferred.
--
-- Side effects, all as for any other undead: undead-only spells (Dismiss Undead, Ghoulbane's proc after the change below)
-- and undead bane damage now hit him.

UPDATE npc_types SET bodytype = 3 WHERE id = 30145 AND bodytype = 1; -- 1 row: Lich_of_Miragul

-- airplane-7e3990: the proc of Fiery Avenger (11050) is spell 6862 (Flame Shock), the one of Ghoulbane (5403) is spell 6846
-- (Dismiss Undead). The client's spell data ends at 2010, so it shows no effect or name for them. Spells 657 (Flame Shock)
-- and 117 (Dismiss Undead) have the same names, damage, resist type, resist adjustment and target type, and the client has
-- them.
--
-- As in paladin_plane_of_sky.sql: they differ only in cast time, mana and the classes that can learn them, which don't
-- matter for a proc. Proc levels stay (45 and 20).
--
-- Other weapons with the same procs are not touched: 6862 is also on 3551, 21865, 28935, 29596, 31830, 40024 and 55224;
-- 6846 on 9961, 14367 and 29327.

UPDATE items SET proceffect = 657 WHERE id = 11050 AND proceffect = 6862; -- 1 row: Fiery Avenger
UPDATE items SET proceffect = 117 WHERE id = 5403 AND proceffect = 6846;  -- 1 row: Ghoulbane

-- airplane-90b63a: the Lich of Miragul respawns in 20 minutes (spawn2 224068, everfrost). The wiki gives about a week
-- ("Respawn Time: 1 week?", with its own question mark), decided 2026-12-18 to follow it. The Lich is the only entry of
-- spawn group 241961, and this is his only spawn point. A Lich already killed keeps the timer he died with.

UPDATE spawn2 SET respawntime = 604800 WHERE id = 224068 AND respawntime = 1200; -- 1 row: 7 days

-- To undo:
-- UPDATE spawn2 SET respawntime = 1200 WHERE id = 224068 AND respawntime = 604800;
-- UPDATE npc_types SET bodytype = 1 WHERE id = 30145 AND bodytype = 3;
-- UPDATE items SET proceffect = 6862 WHERE id = 11050 AND proceffect = 657;
-- UPDATE items SET proceffect = 6846 WHERE id = 5403 AND proceffect = 117;
