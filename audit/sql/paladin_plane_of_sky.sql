-- Paladin Plane of Sky Tests, findings airplane-7040a1 and airplane-6ffeef. Run on the live database on 2026-12-17.
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Swords that players already have change
-- too.

-- airplane-7040a1: the procs of Zephyrwind (11681) and Thelvorn, Blade of Light (27709) are spell 6845, the one of Truvinan, The Divine
-- Wind (11682) is spell 6846. The client's spell data ends at 2010, so it shows no effect or name for them. Spells 115
-- (Dismiss Summoned) and 117 (Dismiss Undead) have the same names, damage, resist values and targets, and the client has them.
--
-- They differ only in cast time, recovery time, mana and the classes that can learn them. A proc is instant and costs no
-- mana, so its strength doesn't change. The proc level stays 45, as on the wiki. The server also sends an item's effect to
-- the client only if its spell id is below 3000, so the item window can show the effect after this.
--
-- Other weapons with the same two procs are not touched: 5403, 9961, 14367 and 29327 (6846), 11630 (6845). The audit
-- lists 5403 (Ghoulbane) and 14367 (Corrupted Ghoulbane) under other quests.

UPDATE items SET proceffect = 115 WHERE id IN (11681, 27709) AND proceffect = 6845; -- 2 rows: Zephyrwind, Thelvorn
UPDATE items SET proceffect = 117 WHERE id = 11682 AND proceffect = 6846;           -- 1 row: Truvinan

-- airplane-6ffeef: Aldryn, Blade of the Ocean (27708) is for Human and Erudite only, as on the wiki (decided 2026-12-17).
-- Race bits: Human 1 + Erudite 4 = 5. The old value 17621 also has High Elf, Half Elf, Dwarf, Halfling and Froglok.
-- Paladins and bots of those races can still do the Test of Sacrifice, but can't use the sword.

UPDATE items SET races = 5 WHERE id = 27708 AND races = 17621; -- 1 row: Aldryn

-- To undo:
-- UPDATE items SET proceffect = 6845 WHERE id IN (11681, 27709) AND proceffect = 115;
-- UPDATE items SET proceffect = 6846 WHERE id = 11682 AND proceffect = 117;
-- UPDATE items SET races = 17621 WHERE id = 27708 AND races = 5;
