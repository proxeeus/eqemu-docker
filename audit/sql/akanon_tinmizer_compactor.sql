-- Tinmizer's Fabulous Compactor (Quest) (akanon), finding akanon-f37aed. Run on the live database on 2026-12-19.
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Until this runs, the two
-- 17980 entries in Sanfyrd Featherhead's Scrap Metal reward (content/quests/akanon/Sanfyrd_Featherhead.lua:26)
-- summon nothing, and Kozyn Gigglephizz (content/quests/akanon/Kozyn_Gigglephizz.lua) has nothing to take.
--
-- akanon-f37aed: no item is called Tinmizer's Fabulous Compactor. This adds it as 17980 (free in the
-- audit snapshot and in the live database on 2026-12-19).
--
-- What is known (P99 wiki, Scrap_Metal_Quest): a container with 0 slots and a combine button, given at
-- random for four Scrap Metal. The P99 wiki has no item box for it, so the original id, icon, weight, size
-- and flags are unknown: everything except the id, name and slots is copied from Tinmizer's Stupendous
-- Contraption 17033 (NO DROP, weight 25.5, icon 1112, bagtype 30). 17033 itself is left as it is.
-- (Allakhazam's present-day item 149338 is LORE, NO TRADE, weight 5.0, 4 slots, icon 1144; not used.)
--
-- 0 slots: the server sends a container with 0 slots to this client as one with 1 slot
-- (server/zone/trilogy_client.cpp:8209), so the client shows one slot.
--
-- The whole 17033 row is copied through a temporary table, so every one of the 285 columns is set.

CREATE TEMPORARY TABLE tmp_compactor SELECT * FROM items WHERE id = 17033;
UPDATE tmp_compactor SET
  id       = 17980,
  Name     = 'Tinmizer\'s Fabulous Compactor',
  lore     = 'Tinmizer\'s Fabulous Compactor',
  bagslots = 0;
INSERT INTO items SELECT * FROM tmp_compactor;
DROP TEMPORARY TABLE tmp_compactor;

-- Check: one row, 0 slots, container.
SELECT id, Name, itemclass, bagtype, bagslots, bagsize, nodrop, weight, icon, idfile FROM items WHERE id IN (17033, 17980);
