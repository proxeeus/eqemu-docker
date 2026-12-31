-- Oggok (oggok): the database half of the quest fixes. Run on the live database on 2026-12-31 (1 row).
--
-- The Slayer Captain's necklace, finding oggok-21b8bc (The Emissary)
--    The Slayer Captain in Innothule (46034) always drops a Frog Eye Necklace, but the ordinary one (13369, "Troll Slayer
--    Necklace"). The wiki gives him the captain's (13370, "Troll Slayer Capt. Necklace"), which Emissary Glib asks for.
--    The common slayers (46040, lootdrop 21905) drop both kinds, as the wiki says they can. They are not touched.
--    Loot drop 88809 holds only this necklace, and only the captain's loot table 88176 uses it.
--
-- Checked against the live database on 2026-12-31. The change only touches the row that still has the old item, so it is safe to
-- run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, look at the live row first.
--
-- Afterwards: restart the zone innothule. A captain who is already up keeps his old necklace.

-- Before
SELECT lootdrop_id, item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 88809; -- 1 row: 13369, 80
SELECT n.id, n.name FROM loottable_entries l JOIN npc_types n ON n.loottable_id = l.loottable_id WHERE l.lootdrop_id = 88809; -- 1 row: 46034, Slayer_Captain
SELECT id, Name, lore FROM items WHERE id IN (13369, 13370); -- Troll Slayer Necklace, Troll Slayer Capt. Necklace

-- The captain's own necklace
UPDATE lootdrop_entries SET item_id = 13370 WHERE lootdrop_id = 88809 AND item_id = 13369;
SELECT ROW_COUNT() AS captain_necklace; -- 1

-- After
SELECT lootdrop_id, item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 88809; -- 1 row: 13370, 80

-- To undo:
-- UPDATE lootdrop_entries SET item_id = 13369 WHERE lootdrop_id = 88809 AND item_id = 13370;
