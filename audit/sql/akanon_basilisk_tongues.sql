-- Basilisk Tongues (akanon), finding akanon-845452. Run on the live database on 2026-12-19.
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8), so restart the zones that have these basilisks
-- (butcher, rathemtn, gukbottom). Shared memory has no loot. Corpses that already exist keep their loot.

-- akanon-845452: every basilisk tongue drop picks one entry by weight (droplimit 1, mindrop 1; server/zone/loot.cpp:125)
-- between Basilisk Tongue 12160 and a stackable copy, 66187. The client never sees an item id above 65535
-- (server/zone/trilogy_client.cpp:8173), and Larkon Theardor only takes 12160, so the copy is lost loot. No script or recipe
-- uses 66187. The tongue gets the copy's weight, so each drop gives the real tongue as often as it gave either one before:
--
--   lootdrop 19512 (a_lowland_basilisk, butcher, table 4878 at 88%): tongue 50 -> 100, i.e. 44% -> 88% a kill
--   lootdrop 19516 (a_basilisk, table 4879 at 19%):                  tongue 34 -> 67, beside Rune of Substance 11739 at 33
--   lootdrop 19520 (a_basilisk, table 4880 at 22%):                  tongue 50 -> 100
--   lootdrop 19524 (table 4881 at 19%, no NPC uses it):              tongue 34 -> 67, beside Basilisk Hide 66186 at 33
--
-- Not changed here: Basilisk Hide 66186 in 19524 is above 65535 too, so the client can't see it either; it has no other
-- copy below 65536 and no quest uses it.

DELETE FROM lootdrop_entries WHERE item_id = 66187 AND lootdrop_id IN (19512, 19516, 19520, 19524); -- 4 rows

UPDATE lootdrop_entries SET chance = 100 WHERE item_id = 12160 AND lootdrop_id IN (19512, 19520);   -- 2 rows
UPDATE lootdrop_entries SET chance = 67  WHERE item_id = 12160 AND lootdrop_id IN (19516, 19524);   -- 2 rows
