-- Coldain Ring Quests (eastwastes), respawn times, finding eastwastes-6bb034. Run on the live database on 2026-12-24 (4 rows).
--
-- Garadain gives rings 1 to 8, Boridain is ring 2, Tain is ring 4, Gloradin starts the ring 8 battle.
--
--   spawn2  NPC                                  before    now, from the wiki
--   26612   Garadain_Glacierbane (116084)        24 hours  ~30 minutes  wiki:Garadain_Glacierbane
--   26434   Boridain_Glacierbane (116149)        24 hours  3 hours      wiki:Boridain_Glacierbane
--   26430   Tain_Hammerfrost (116005)            24 hours  3 hours      wiki:Tain_Hammerfrost
--   26531   Gloradin_Coldheart (116055, 116169)  10 min    24 hours     wiki:Coldain_Ring_Quests, ring 8
--
-- Gloradin: with 10 minutes a second ring 8 can start while the first one still runs (its battle lasts about 17 minutes).
-- The cost of 24 hours: one ring 8 attempt per day, and a killed Gloradin is gone for a day as well. The undo
-- below puts her back at 10 minutes on its own; the rest doesn't depend on it.
--
-- The current values come from the audit's copy of the database. Each statement only changes a row that still has the
-- old value, so 0 rows changed means that the live row differs: look at it first.
--
-- Afterwards: a running eastwastes zone keeps the old times until it restarts.

-- Before
SELECT id, respawntime FROM spawn2 WHERE id IN (26430, 26434, 26531, 26612);

UPDATE spawn2 SET respawntime = 1800 WHERE id = 26612 AND respawntime = 86400; -- 1 row
UPDATE spawn2 SET respawntime = 10800 WHERE id IN (26430, 26434) AND respawntime = 86400; -- 2 rows
UPDATE spawn2 SET respawntime = 86400 WHERE id = 26531 AND respawntime = 600; -- 1 row

-- Undo:
-- UPDATE spawn2 SET respawntime = 86400 WHERE id IN (26612, 26430, 26434);
-- UPDATE spawn2 SET respawntime = 600 WHERE id = 26531;
