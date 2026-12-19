-- Bugglegupp (Quest) (akanon), finding akanon-f39370. Run on the live database on 2026-12-19.
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8), so restart steamfont. Shared memory has no loot.
-- A Bugglegupp already up keeps the loot he spawned with.
--
-- akanon-f39370: the wiki says Bugglegupp always drops the Iron Pellet 13333, which Tergon Brenclog takes for the quest.
-- His loot table 2548 rolls each of its entries on its own probability (server/zone/loot.cpp:111):
--
--   lootdrop 10189 at 88%: one of 7005, 7007, 13346 (unchanged)
--   lootdrop 10192 at 88%: Iron Pellet 13333 alone, chance 100  -> made 100%, so the pellet drops on every kill
--
-- Only Bugglegupp (npc 56157) uses loot table 2548, and lootdrop 10192 holds only the pellet.

UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 2548 AND lootdrop_id = 10192; -- 1 row
