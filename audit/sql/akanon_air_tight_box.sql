-- Air Tight Box Quest (akanon), finding akanon-a07835. Run on the live database on 2026-12-19 (recipe id 10115).
--
-- Afterwards: no restart needed; each combine queries the recipe tables (server/zone/tradeskills.cpp:1291).
--
-- akanon-a07835: Fodin Frugrin (steamfont) gives the empty Air Tight Box 17923 (10 slots, bagtype 13),
-- and Larkon Theardor takes the filled Air Tight Box 13271 (content/quests/akanon/Larkon_Theardor.lua:40).
-- Nothing makes 13271: no recipe uses 17923 as its container. This adds it:
--
--   ten Infected Rat Livers 13270 in box 17923 -> Air Tight Box 13271
--
-- Settings as the other quest containers (356 recipes): tradeskill 75, skill 0, trivial 0, no fail,
-- and the box is used up (replace_container), so the filled box takes its place.

INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
VALUES ('Air Tight Box', 75, 0, 0, 1, 1, 1);
SET @r = LAST_INSERT_ID();

INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer) VALUES
  (@r, 13271, 1, 0,  0, 0, 0), -- result: Air Tight Box (filled)
  (@r, 13270, 0, 0, 10, 0, 0), -- 10 Infected Rat Livers
  (@r, 17923, 0, 0,  0, 0, 1); -- container: Air Tight Box (empty)
