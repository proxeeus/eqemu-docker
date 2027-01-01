-- The Qeynos Hills (qeytoqrg): the database half of the quest fixes. RUN on the live database 2027-01-01.
--
-- Rat Ear Pie Quest, finding qeytoqrg-8e82ed: there are two items named Cup of Flour. All 93 recipe entries with flour use 13193; no recipe and
-- no script uses 13089. 46 shop lists have 13089, among them Karn and Voleen Tassen in South Qeynos, where the wiki sends the player. After
-- this every shop that sells flour sells the one the recipes use.
--   23 lists have only 13089: they get 13193 in the same slot.
--   23 lists already have both: they lose 13089. (The audit's single UPDATE stops at the first of these with a duplicate key error,
--   because a shop can't have the same item twice, and the rest stays undone.)
-- This is all over the world, not only in Qeynos. The base price of 13193 is 1 copper, that of 13089 is 5. No player had a 13089 in the
-- inventory on 2027-01-01.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: type #reload merchants in the game (it works for all zones), or restart the zones.

-- Before
SELECT item, COUNT(*) AS shops FROM merchantlist WHERE item IN (13089, 13193) GROUP BY item; -- 13089: 46, 13193: 35
SELECT COUNT(*) AS shops_with_both FROM merchantlist a JOIN merchantlist b ON b.merchantid = a.merchantid AND b.item = 13193 WHERE a.item = 13089; -- 23

-- 1. Shops that sell both lose the useless one
DELETE a FROM merchantlist a JOIN merchantlist b ON b.merchantid = a.merchantid AND b.item = 13193 WHERE a.item = 13089;
SELECT ROW_COUNT() AS duplicates_removed; -- 23

-- 2. All others sell the right one
UPDATE merchantlist SET item = 13193 WHERE item = 13089;
SELECT ROW_COUNT() AS flour_replaced; -- 23

-- After
SELECT item, COUNT(*) AS shops FROM merchantlist WHERE item IN (13089, 13193) GROUP BY item; -- only 13193: 58
SELECT merchantid, slot, item FROM merchantlist WHERE merchantid IN (500044, 500045) AND item = 13193; -- Karn slot 2, Voleen slot 1

-- To undo
-- UPDATE merchantlist SET item = 13089 WHERE item = 13193 AND merchantid IN (
-- 	115030, 182122, 500044, 500045, 500193, 500263, 500316, 500363, 500472, 500508, 500529, 500605,
-- 	500667, 500807, 500817, 500934, 501054, 501073, 501079, 501127, 501128, 501144, 501157);
-- INSERT INTO merchantlist (merchantid, slot, item, faction_required) VALUES
-- 	(1036, 7, 13089, -1100), (1037, 7, 13089, -1100), (9028, 4, 13089, -1100), (12000, 2, 13089, -1100),
-- 	(19012, 4, 13089, -1100), (22001, 2, 13089, -1100), (33004, 2, 13089, -1100), (38002, 2, 13089, -1100),
-- 	(41042, 4, 13089, -1100), (47000, 4, 13089, -1100), (61010, 4, 13089, -1100), (68004, 2, 13089, -1100),
-- 	(93006, 7, 13089, -1100), (100003, 11, 13089, -1100), (106002, 2, 13089, -1100), (181624, 2, 13089, -1100),
-- 	(181692, 2, 13089, -1100), (181780, 7, 13089, -1100), (182032, 4, 13089, -1100), (182135, 3, 13089, -1100),
-- 	(182141, 4, 13089, -1100), (182157, 20, 13089, -1100), (182183, 2, 13089, -1100);
