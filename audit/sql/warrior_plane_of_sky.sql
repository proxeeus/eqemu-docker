-- Warrior Plane of Sky Tests, finding airplane-a3442a. Run on the live database on 2026-12-17.
--
-- The click on the Aerated Pauldrons (4321), the reward of the Test of Force, is spell 7256, which isn't in spells_new,
-- so it does nothing. The wiki says Spirit of Cheetah, which is spell 220. The upgrade, Pauldrons of the Blue Sky
-- (27701), already has 220 with the same click type, level (45) and charges (3), so only the spell id changes.
--
-- Three other items have the same missing spell and are not touched: 6773, 8394 and 27608.
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Pauldrons that players already have
-- change too.

UPDATE items SET clickeffect = 220 WHERE id = 4321 AND clickeffect = 7256; -- 1 row: Aerated Pauldrons

-- To undo:
-- UPDATE items SET clickeffect = 7256 WHERE id = 4321 AND clickeffect = 220;
