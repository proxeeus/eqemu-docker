-- Monk Shackle Quests (Rock), finding cabeast-80f246: the Iksar Left Hand combine (recipe 10101) can fail. Run on the live database on 2026-12-20.
--
-- It is the only shackle combine without nofail: 8434 (first rite pack), 10083 (right hand), 10102 (pebble filled
-- box) and 10103 (coppernickel key) all have nofail 1. With trivial 0 a skilled player still has 95%
-- (zone/tradeskills.cpp:1088, rule Skills:TrivialTradeskillCombinesNoFail is false), and quest combines
-- (tradeskill 75) never salvage (zone/tradeskills.cpp:1224), so a failure destroys all four fingers
-- (12817-12820), which drop at 4.4% each from one spawn.
--
-- The recipe is read from the database at each combine (zone/tradeskills.cpp:1525), so no reload is needed.

UPDATE tradeskill_recipe SET nofail = 1 WHERE id = 10101 AND nofail = 0;
