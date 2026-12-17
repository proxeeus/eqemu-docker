-- The lesser magician focus items from the Temple of Solusek Ro: Broom of Trilon (6360), Shovel of Ponz (6361), Torch of
-- Alna (6362) and Stein of Ulissa (6363). Run on the live database on 2026-12-17.
--
-- The wiki lists the focus effects Minion of Air, Earth, Fire and Water on them. They belong to no finding.
-- Needs magician_staff_of_air_focus.sql and magician_staffs_fire_water_earth_focus.sql, which made the pet spells ready.
--
-- With the item equipped, a summoned pet of its element from a spell of level 4 to 49 gets pet power 5: 1 level, 5%
-- health and armor, 2.5% damage and size.
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Items that players already have get
-- the effect too. A pet that is already out keeps its stats until it is summoned again.

UPDATE items SET focuseffect = 4396, focustype = 6 WHERE id = 6360 AND focuseffect = -1; -- Broom: Minion of Air
UPDATE items SET focuseffect = 4399, focustype = 6 WHERE id = 6361 AND focuseffect = -1; -- Shovel: Minion of Earth
UPDATE items SET focuseffect = 4397, focustype = 6 WHERE id = 6362 AND focuseffect = -1; -- Torch: Minion of Fire
UPDATE items SET focuseffect = 4398, focustype = 6 WHERE id = 6363 AND focuseffect = -1; -- Stein: Minion of Water

-- To undo:
-- UPDATE items SET focuseffect = -1 WHERE id IN (6360, 6361, 6362, 6363);
