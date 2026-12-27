-- Icewell Keep (thurgadinb): the royal court meets again, from 8:00 to 18:00 game time. Prepared on 2026-12-27.
-- NOT RUN on the live database yet.
--
-- Before this, the zone's four events waited for the year 6058, and the game is in 3239. So the councillors never went to
-- the throne room and Chamberlain Krystorf never announced the court. It also blocked the 9th Coldain ring: Seneschal
-- Aldikar only takes ring 8 when one of the two invisible trigger NPCs is up, and neither ever spawned.
--
--   spawn_events                                before               after
--   431  condition 1 (court) off                21:01, year 6058     18:01, 1 January 3239
--   432  condition 1 (court) on                 7:00, year 6058      8:00, 1 January 3239
--   433  condition 2 (night) off                7:01, year 6058      8:01, 1 January 3239
--   434  condition 2 (night) on                 21:00, year 6058     18:00, 1 January 3239
--
-- The hours are those of the P99 wiki (Coldain Ring Quests, Seneschal Aldikar) and of P2002. The court lasts 30 minutes of
-- real time, the night 42. The date only has to lie in the past: the zone moves all four forward when it starts. Never use all
-- zeros, which gives the four events the same time.
--
-- FIRST: the running server needs proxeeus/Server pull request 176 (2026-12-27). Without it, the catch-up from a past date
-- leaves court and night both on. This prints "ok" when the running image has it:
--   git -C server merge-base --is-ancestor b8166a990 $(docker compose exec -T zones cat /opt/eqemu/SERVER_COMMIT | sed 's/.*-g//; s/-dirty//') && echo ok
--
-- The updates only touch rows that still have the old values, so they are safe to run twice, and 0 rows changed means that the
-- live row differs: look at it first.
--
-- Afterwards: restart the thurgadinb zone, because a running zone keeps the events it has loaded.

-- Before
SELECT id, cond_id, argument, next_hour, next_minute, next_day, next_month, next_year, enabled
FROM spawn_events WHERE zone = 'thurgadinb' ORDER BY id; -- 4 rows, 431 to 434, all in year 6058

UPDATE spawn_events SET next_hour = 18, next_minute = 1, next_day = 1, next_month = 1, next_year = 3239
WHERE id = 431 AND zone = 'thurgadinb' AND cond_id = 1 AND argument = 0 AND next_year = 6058; -- 1 row

UPDATE spawn_events SET next_hour = 8, next_minute = 0, next_day = 1, next_month = 1, next_year = 3239
WHERE id = 432 AND zone = 'thurgadinb' AND cond_id = 1 AND argument = 1 AND next_year = 6058; -- 1 row

UPDATE spawn_events SET next_hour = 8, next_minute = 1, next_day = 1, next_month = 1, next_year = 3239
WHERE id = 433 AND zone = 'thurgadinb' AND cond_id = 2 AND argument = 0 AND next_year = 6058; -- 1 row

UPDATE spawn_events SET next_hour = 18, next_minute = 0, next_day = 1, next_month = 1, next_year = 3239
WHERE id = 434 AND zone = 'thurgadinb' AND cond_id = 2 AND argument = 1 AND next_year = 6058; -- 1 row

-- After
SELECT id, cond_id, argument, next_hour, next_minute, next_day, next_month, next_year, enabled
FROM spawn_events WHERE zone = 'thurgadinb' ORDER BY id; -- the four new times, year 3239

-- To undo (then restart the zone)
-- UPDATE spawn_events SET next_hour = 21, next_minute = 1, next_day = 10, next_month = 12, next_year = 6058 WHERE id = 431 AND zone = 'thurgadinb';
-- UPDATE spawn_events SET next_hour = 7,  next_minute = 0, next_day = 11, next_month = 12, next_year = 6058 WHERE id = 432 AND zone = 'thurgadinb';
-- UPDATE spawn_events SET next_hour = 7,  next_minute = 1, next_day = 11, next_month = 12, next_year = 6058 WHERE id = 433 AND zone = 'thurgadinb';
-- UPDATE spawn_events SET next_hour = 21, next_minute = 0, next_day = 10, next_month = 12, next_year = 6058 WHERE id = 434 AND zone = 'thurgadinb';
-- UPDATE spawn_condition_values SET value = 0 WHERE zone = 'thurgadinb' AND id IN (1, 2) AND instance_id = 0;
