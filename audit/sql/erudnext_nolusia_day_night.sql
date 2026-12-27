-- Vasty Deep Water (erudnext): Nolusia Finharn is in Erudin Palace by day and at the Vasty Inn by night, as on the
-- wiki, finding erudnext-0047fc. Run on the live database on 2026-12-27 (2 rows).
--
-- Before this, both stood there all day. The spawn conditions of both zones exist already, with events at 7:00 and 21:00 game
-- time. Their names say the opposite of what they do: condition 1 is on by day, condition 2 by night.
--
--   spawn2                          before          after
--   6247  erudnint, npc 23000       0 (always)      1 (7:00 to 21:00)
--   6319  erudnext, npc 24003       0 (always)      2 (21:00 to 7:00)
--
-- She takes the quest's hand-ins at the inn, so they only work at night afterwards. 14 hours of day are 42 minutes of
-- real time.
--
-- The current values come from the audit's copy of the database. The updates only touch rows that still have the old
-- values, so they are safe to run twice, and 0 rows changed means that the live row differs: look at it first.
--
-- Afterwards: restart the erudnext and erudnint zones, because a running zone keeps the spawn data it has loaded.

-- Before
SELECT s.id, s.zone, s._condition, s.cond_value, e.npcID, n.name
FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID JOIN npc_types n ON n.id = e.npcID
WHERE s.id IN (6247, 6319); -- 2 rows, both Nolusia_Finharn with _condition 0 and cond_value 1

-- The events that switch the conditions: 1 on at 7 and off at 21, 2 on at 21 and off at 7
SELECT zone, cond_id, name, next_hour, enabled, action, argument
FROM spawn_events WHERE zone IN ('erudnext', 'erudnint') ORDER BY zone, cond_id, next_hour; -- 8 rows, all enabled

UPDATE spawn2 SET _condition = 1, cond_value = 1
WHERE id = 6247 AND zone = 'erudnint' AND _condition = 0; -- 1 row

UPDATE spawn2 SET _condition = 2, cond_value = 1
WHERE id = 6319 AND zone = 'erudnext' AND _condition = 0; -- 1 row

-- After
SELECT id, zone, _condition, cond_value FROM spawn2 WHERE id IN (6247, 6319); -- 1 and 2

-- To undo
-- UPDATE spawn2 SET _condition = 0 WHERE id IN (6247, 6319);
