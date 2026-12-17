-- Staff of Elemental Mastery: Air (11568), finding airplane-66da9b: the focus effect Servant of Air. Run on the live database on 2026-12-17.
--
-- With the staff equipped, a summoned air pet gets pet power 10: 1 level, 10% health and armor, 5% damage and size.
-- The item alone isn't enough: steps 2 to 4 are needed for the focus to work on this server's pet spells.
--
-- Afterwards: ./eqctl shared-memory (reloads items and spells and restarts the zones). Staffs that players already
-- have get the effect too. A pet that is already out keeps its stats until it is summoned again.

-- 1. Servant of Air (spell 4400) on the staff.
UPDATE items SET focuseffect = 4400, focustype = 6 WHERE id = 11568 AND focuseffect = -1;

-- 2. The focus only accepts spells with resist type 1. The 13 air pet spells of levels 4 to 59 have 0, so it would
--    never apply. Their later copies (8471, 8623, 8627) have 1 already. The spells land on the caster and are never
--    resisted, so nothing else changes.
UPDATE spells_new SET resisttype = 1
WHERE id IN (317, 400, 404, 396, 499, 572, 576, 623, 627, 631, 635, 1674, 1678) AND resisttype = 0;

-- 3. The focus starts at spell level 49. The wiki (Magician Focus Items) says the staffs work on pets of levels 4 to 60.
UPDATE spells_new SET effect_base_value3 = 4 WHERE id = 4400 AND effectid3 = 142 AND effect_base_value3 = 49;

-- 4. Elementalkin: Air (level 4) has a second pet for power 5 and up, npc 768, which doesn't exist: with the staff the
--    spell would fail. Without that row the normal pet 552 gets the bonus, like every other air pet.
DELETE FROM pets WHERE type = 'SumAirR2' AND petpower = 5 AND npcID = 768;

-- To undo:
-- UPDATE items SET focuseffect = -1 WHERE id = 11568 AND focuseffect = 4400;
-- UPDATE spells_new SET resisttype = 0 WHERE id IN (317, 400, 404, 396, 499, 572, 576, 623, 627, 631, 635, 1674, 1678);
-- UPDATE spells_new SET effect_base_value3 = 49 WHERE id = 4400 AND effectid3 = 142;
-- INSERT INTO pets (type, petpower, npcID, temp, petcontrol, petnaming, monsterflag, equipmentset)
-- VALUES ('SumAirR2', 5, 768, 0, 2, 3, 0, -1);
