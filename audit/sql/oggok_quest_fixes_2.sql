-- Oggok (oggok): the database half of Marda's Secret Mission and Noble Hunters. Run on the live database on 2026-12-31.
--
-- 1. Zimbittle's Pouch, finding oggok-4f44a3 (Marda's Secret Mission)
--    Zimbittle in Innothule (46044) always drops her pouch 17929 now, next to her old loot. Nothing else gives it. The wiki names no rate.
-- 2. Three new items, finding oggok-59ad58 (Noble Hunters)
--    13362 Human Scalp (Sven Drinn's Scalp), 13363 Human Scalp (Philicia Drinn's Scalp), 18888 Tattered Parchment.
--    The original ids are unknown. These three are free in the live database, and no script uses them. Name, lore, weight and size of the
--    scalps are from the wiki, the icon is the Orc Scalp's. The parchment opens the letter that is already in the books table
--    (208, DrinnsInn); it looks like the Tattered Cloth Note, and its lore text is made up.
-- 3. Their drops
--    The parchment: 10% from the eight Innothule nobles on loot table 87752 (Fandl Arathin, Gwynn Marthank, Hogus Durmas, Jars Legola,
--    Peltin Funter, Rell Ostodl, Tal Godin, Tann Cellus). The wiki only says "sometimes"; 10% was chosen.
--    The scalps: always from Sven Drinn (loot table 5093) and Philicia Drinn (5092) in the Rathe Mountains. Only the Drinns use those tables.
--
-- Every statement checks for itself whether it still has something to do, so the file is safe to run twice: a second run changes 0 rows.
-- If the first run shows another number than the comment behind it, stop and look at the live rows first.
--
-- Afterwards: ./eqctl shared-memory (new items; it restarts the zones too).

-- Before
SELECT id, Name FROM items WHERE id IN (13362, 13363, 18888); -- no rows
SELECT id, name FROM lootdrop WHERE name IN ('oggok_zimbittles_pouch', 'oggok_drinns_inn_parchment', 'oggok_sven_drinn_scalp', 'oggok_philicia_drinn_scalp'); -- no rows
SELECT loottable_id, id, name FROM npc_types WHERE loottable_id IN (11663, 87752, 5092, 5093) ORDER BY 1, 2; -- 13 rows
SELECT id, name, txtfile FROM books WHERE name = 'DrinnsInn'; -- 1 row

-- 1. The pouch
INSERT INTO lootdrop (name) SELECT 'oggok_zimbittles_pouch' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'oggok_zimbittles_pouch');
SELECT ROW_COUNT() AS pouch_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'oggok_zimbittles_pouch');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 17929, 1, 0, 100);
SELECT ROW_COUNT() AS pouch_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (11663, @d, 1, 1, 1, 100);
SELECT ROW_COUNT() AS pouch_table; -- 1

-- 2. The items
INSERT INTO items (id, Name, lore, idfile, icon, weight, size, classes, races, itemclass, itemtype, stackable, stacksize, loregroup, nodrop, norent, book, booktype, filename, sellrate, color, clickeffect, proceffect, worneffect, scrolleffect, focuseffect, bardeffect, skillmodtype)
SELECT 13362, 'Human Scalp', 'Sven Drinn''s Scalp', idfile, icon, 10, 1, classes, races, itemclass, 11, 0, 1, -1, 1, 1, 0, 0, '', sellrate, color, -1, -1, -1, -1, -1, -1, -1
FROM items i WHERE i.id = 13791 AND NOT EXISTS (SELECT 1 FROM items x WHERE x.id = 13362);
SELECT ROW_COUNT() AS scalp_13362; -- 1
INSERT INTO items (id, Name, lore, idfile, icon, weight, size, classes, races, itemclass, itemtype, stackable, stacksize, loregroup, nodrop, norent, book, booktype, filename, sellrate, color, clickeffect, proceffect, worneffect, scrolleffect, focuseffect, bardeffect, skillmodtype)
SELECT 13363, 'Human Scalp', 'Philicia Drinn''s Scalp', idfile, icon, 10, 1, classes, races, itemclass, 11, 0, 1, -1, 1, 1, 0, 0, '', sellrate, color, -1, -1, -1, -1, -1, -1, -1
FROM items i WHERE i.id = 13791 AND NOT EXISTS (SELECT 1 FROM items x WHERE x.id = 13363);
SELECT ROW_COUNT() AS scalp_13363; -- 1
INSERT INTO items (id, Name, lore, idfile, icon, weight, size, classes, races, itemclass, itemtype, stackable, stacksize, loregroup, nodrop, norent, book, booktype, filename, sellrate, color, clickeffect, proceffect, worneffect, scrolleffect, focuseffect, bardeffect, skillmodtype)
SELECT 18888, 'Tattered Parchment', 'Letter from Drinn''s Inn', idfile, icon, weight, size, classes, races, itemclass, itemtype, 0, 1, loregroup, nodrop, norent, book, booktype, 'DrinnsInn', sellrate, color, -1, -1, -1, -1, -1, -1, -1
FROM items i WHERE i.id = 18885 AND NOT EXISTS (SELECT 1 FROM items x WHERE x.id = 18888);
SELECT ROW_COUNT() AS parchment_18888; -- 1

-- 3. The drops
INSERT INTO lootdrop (name) SELECT 'oggok_drinns_inn_parchment' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'oggok_drinns_inn_parchment');
SELECT ROW_COUNT() AS parchment_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'oggok_drinns_inn_parchment');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 18888, 1, 0, 100);
SELECT ROW_COUNT() AS parchment_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (87752, @d, 1, 1, 1, 10);
SELECT ROW_COUNT() AS parchment_table; -- 1
INSERT INTO lootdrop (name) SELECT 'oggok_sven_drinn_scalp' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'oggok_sven_drinn_scalp');
SELECT ROW_COUNT() AS sven_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'oggok_sven_drinn_scalp');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 13362, 1, 0, 100);
SELECT ROW_COUNT() AS sven_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (5093, @d, 1, 1, 1, 100);
SELECT ROW_COUNT() AS sven_table; -- 1
INSERT INTO lootdrop (name) SELECT 'oggok_philicia_drinn_scalp' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'oggok_philicia_drinn_scalp');
SELECT ROW_COUNT() AS philicia_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'oggok_philicia_drinn_scalp');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 13363, 1, 0, 100);
SELECT ROW_COUNT() AS philicia_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (5092, @d, 1, 1, 1, 100);
SELECT ROW_COUNT() AS philicia_table; -- 1

-- After
SELECT id, Name, lore, icon, weight, size, itemclass, itemtype, loregroup, nodrop, filename FROM items WHERE id IN (13362, 13363, 18888) ORDER BY id; -- 3 rows
SELECT t.loottable_id, d.id, d.name, e.item_id, i.lore, e.chance, t.probability FROM lootdrop d JOIN lootdrop_entries e ON e.lootdrop_id = d.id
JOIN loottable_entries t ON t.lootdrop_id = d.id JOIN items i ON i.id = e.item_id
WHERE d.name IN ('oggok_zimbittles_pouch', 'oggok_drinns_inn_parchment', 'oggok_sven_drinn_scalp', 'oggok_philicia_drinn_scalp') ORDER BY t.loottable_id; -- 4 rows: 5092/13363, 5093/13362, 11663/17929 at 100, 87752/18888 at 10

-- To undo (then ./eqctl shared-memory again):
-- DELETE t FROM loottable_entries t JOIN lootdrop d ON d.id = t.lootdrop_id WHERE d.name IN ('oggok_zimbittles_pouch', 'oggok_drinns_inn_parchment', 'oggok_sven_drinn_scalp', 'oggok_philicia_drinn_scalp');
-- DELETE e FROM lootdrop_entries e JOIN lootdrop d ON d.id = e.lootdrop_id WHERE d.name IN ('oggok_zimbittles_pouch', 'oggok_drinns_inn_parchment', 'oggok_sven_drinn_scalp', 'oggok_philicia_drinn_scalp');
-- DELETE FROM lootdrop WHERE name IN ('oggok_zimbittles_pouch', 'oggok_drinns_inn_parchment', 'oggok_sven_drinn_scalp', 'oggok_philicia_drinn_scalp');
-- DELETE FROM items WHERE id IN (13362, 13363, 18888);
