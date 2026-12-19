-- Bertoxxulous Symbol Quests (akanon), finding akanon-4cb4ef. Run on the live database on 2026-12-19 (recipe id 10116).
--
-- Afterwards: no restart needed; each combine queries the recipe tables (server/zone/tradeskills.cpp:1291).
--
-- akanon-4cb4ef: Evah Xokez gives the Airtight Metal Box 17357 (4 slots, bagtype 13) for the empty vial
-- and takes the Container of Infectious Reagents 10266 (content/quests/akanon/Evah_Xokez.lua:53).
-- Nothing makes 10266: no recipe uses 17357 as its container. This adds the combine from the wiki:
--
--   2 Diseased Bone Marrow 10264 + Sprig of Wormwood 10265 + Gnomish Spirits 13037 in box 17357
--     -> Container of Infectious Reagents 10266
--
-- Settings as the other quest containers: tradeskill 75, skill 0, trivial 0, no fail.
-- The box is used up (replace_container 1, as 358 of the 390 quest recipes and the Air Tight Box fix),
-- so the reagents take its place; the audit's proposal kept the box (0, as recipe 9921), which would leave
-- the player a useless lore box. All components (size 0 and 1) fit the box (bagsize 1).

INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
VALUES ('Container of Infectious Reagents', 75, 0, 0, 1, 1, 1);
SET @r = LAST_INSERT_ID();

INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer) VALUES
  (@r, 10266, 1, 0, 0, 0, 0), -- result: Container of Infectious Reagents
  (@r, 10264, 0, 0, 2, 0, 0), -- 2 Diseased Bone Marrow
  (@r, 10265, 0, 0, 1, 0, 0), -- Sprig of Wormwood
  (@r, 13037, 0, 0, 1, 0, 0), -- Gnomish Spirits
  (@r, 17357, 0, 0, 0, 0, 1); -- container: Airtight Metal Box
