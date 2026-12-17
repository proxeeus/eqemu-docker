-- Staffs of Elemental Mastery: Fire (11566), Water (11569) and Earth (11567): the focus effects Servant of Fire, Water
-- and Earth, which the wiki lists. Run on the live database on 2026-12-17. The same fix as magician_staff_of_air_focus.sql; they belong to no finding.
--
-- With the staff equipped, a summoned pet of its element gets pet power 10: 1 level, 10% health and armor, 5% damage
-- and size.
--
-- Afterwards: ./eqctl shared-memory (reloads items and spells and restarts the zones). Staffs that players already
-- have get the effect too. A pet that is already out keeps its stats until it is summoned again.

-- 1. The focus on each staff.
UPDATE items SET focuseffect = 4401, focustype = 6 WHERE id = 11566 AND focuseffect = -1; -- Servant of Fire
UPDATE items SET focuseffect = 4402, focustype = 6 WHERE id = 11569 AND focuseffect = -1; -- Servant of Water
UPDATE items SET focuseffect = 4403, focustype = 6 WHERE id = 11567 AND focuseffect = -1; -- Servant of Earth

-- 2. Each focus only accepts spells with the resist type of its element. The 13 pet spells of each element have 0, so
--    it would never apply. The spells land on the caster and are never resisted, so nothing else changes.
UPDATE spells_new SET resisttype = 2 -- fire
WHERE id IN (316, 399, 403, 395, 498, 571, 575, 622, 626, 630, 634, 1673, 1677) AND resisttype = 0;
UPDATE spells_new SET resisttype = 3 -- water (cold)
WHERE id IN (315, 398, 402, 336, 497, 570, 574, 621, 625, 629, 633, 1672, 1676) AND resisttype = 0;
UPDATE spells_new SET resisttype = 5 -- earth (disease)
WHERE id IN (58, 397, 401, 335, 496, 569, 573, 620, 624, 628, 632, 1671, 1675) AND resisttype = 0;

-- 3. Each focus starts at spell level 49. The wiki (Magician Focus Items) says the staffs work on pets of levels 4 to 60.
UPDATE spells_new SET effect_base_value3 = 4 WHERE id IN (4401, 4402, 4403) AND effectid3 = 142 AND effect_base_value3 = 49;

-- 4. The level 4 spells have a second pet for power 5 and up, npcs 770, 769 and 767, which don't exist: with the staff
--    the spell would fail. Without those rows the normal pets (582, 599, 567) get the bonus.
DELETE FROM pets WHERE petpower = 5 AND (
    (type = 'SumFireR2' AND npcID = 770) OR (type = 'SumWaterR2' AND npcID = 769) OR (type = 'SumEarthR2' AND npcID = 767));

-- To undo:
-- UPDATE items SET focuseffect = -1 WHERE id IN (11566, 11567, 11569);
-- UPDATE spells_new SET resisttype = 0 WHERE id IN (316, 399, 403, 395, 498, 571, 575, 622, 626, 630, 634, 1673, 1677,
--     315, 398, 402, 336, 497, 570, 574, 621, 625, 629, 633, 1672, 1676,
--     58, 397, 401, 335, 496, 569, 573, 620, 624, 628, 632, 1671, 1675);
-- UPDATE spells_new SET effect_base_value3 = 49 WHERE id IN (4401, 4402, 4403) AND effectid3 = 142;
-- INSERT INTO pets (type, petpower, npcID, temp, petcontrol, petnaming, monsterflag, equipmentset)
-- VALUES ('SumFireR2', 5, 770, 0, 2, 3, 0, -1), ('SumWaterR2', 5, 769, 0, 2, 3, 0, -1), ('SumEarthR2', 5, 767, 0, 2, 3, 0, -1);
