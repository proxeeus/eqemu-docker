-- The Northern Plains of Karana (northkarana): SQL for the open quest findings. RUN on the live database 2027-01-01, faction chosen by the user that day.
--
-- Research Aid, finding northkarana-418cd2: Mrysila (13067) gets a primary faction, Guards of Qeynos (262). Faction set 20155 is hers alone.
--    Her script then refuses players at dubious or worse, as the wiki says. Without this SQL everyone counts as indifferent to her.
--    The wiki doesn't name her faction; 262 is inferred. With its modifiers the wiki's refused players (Iksar, agnostic dwarf rogue: -125)
--    are dubious, and the races and classes it lists as served stay at apprehensive (-100) or better.
--    Also refused at the start: dark elves, trolls, ogres, all necromancers and shadow knights, all followers of Bertoxxulous, Cazic-Thule
--    and Innoruuk, nearly all followers of Bristlebane (-100, so most halflings), and barbarian and dwarf rogues of most gods.
--    Her shop refuses the same players. She attacks nobody: the server never lets a merchant go below dubious.
--    The set has no hit entries, so killing her still changes no faction.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zone northkarana.

-- Before
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 20155; -- Mrysila, 0
SELECT id, name FROM npc_types WHERE npc_faction_id = 20155; -- only 13067 Mrysila

UPDATE npc_faction SET primaryfaction = 262 WHERE id = 20155 AND primaryfaction = 0;
SELECT ROW_COUNT() AS mrysila; -- 1

-- After
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 20155; -- 262

-- To undo
-- UPDATE npc_faction SET primaryfaction = 0 WHERE id = 20155;
