-- Monk Epic Quest (lakeofillomen): the Astral Projection moves to the shore, finding erudnext-d845b1. Run on the live database on 2026-12-26 (1 row).
--
-- wiki:Astral_Projection_(LOIO) and wiki:Lake_of_Ill_Omen place him at loc -1913, -952 (y, x), on the shore. Here he
-- stands on the platform in the lake, at loc -807, -542.
--
--   spawn2 21725   x      y       z
--   before         -542   -807    79.13
--   now            -952   -1913   75.3
--
-- The z is calculated: the ground there is at 71.7 in content/maps/base/lakeofillomen.map, and he stands 3.6 above the
-- floor on the platform too. The spot is dry (the water ends below 70) and nothing stands within 25 units of it.
--
-- The fight stays on the platform, as on wiki:Vorash: content/quests/lakeofillomen/Astral_Projection.pl spawns Vorash and
-- Deep there by coordinates, and Vorash.pl does the same with Xenevorash. The bots' monk epic contract has the platform
-- in its own table (bot_epic_bosses), so it doesn't change either.
--
-- The current values come from the audit's copy of the database. The statement only touches the row if it still has the
-- old position, so it is safe to run twice, and 0 rows changed means that the live row differs: look at it first.
--
-- Afterwards: restart the lakeofillomen zone, because a running zone keeps the spawn points it has already loaded.

-- Before
SELECT id, spawngroupID, zone, x, y, z FROM spawn2 WHERE id = 21725; -- 84353, lakeofillomen, -542, -807, 79.13

UPDATE spawn2 SET x = -952, y = -1913, z = 75.3
WHERE id = 21725 AND spawngroupID = 84353 AND zone = 'lakeofillomen'
  AND ABS(x + 542) < 1 AND ABS(y + 807) < 1; -- 1 row

-- After
SELECT id, spawngroupID, zone, x, y, z FROM spawn2 WHERE id = 21725; -- -952, -1913, 75.3

-- To undo:
-- UPDATE spawn2 SET x = -542, y = -807, z = 79.13 WHERE id = 21725;
