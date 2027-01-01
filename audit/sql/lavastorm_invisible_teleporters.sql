-- The Lavastorm Mountains (lavastorm): two invisible teleporters. Finding lavastorm-5a6fc3. Run on the live database on 2027-01-01.
--
-- Two invisible NPCs under the ground teleport any player who crosses a 40 x 40 area above them, because their scripts set no height
-- limit. Each part below stands on its own, so either one can be left out.
--
-- 1. _27_ (27033), spawn2 223223, at (857, -7). The ground there is at z 110, the NPC at z 4. It sends players to the Najena entrance.
--    Its spot has the coordinates of the exit inside Najena, so it was meant for the zone najena. Najena's own zone line
--    (zone_points 396) does that job already.
--
-- 2. _1_ (27114), spawn2 223218, at (460, 460). The ground there is at z 33, the NPC at z -85. It sends players to (1399, 1014), the
--    landing spot of Ring of Lavastorm, Circle of Lavastorm and Succor: Lavastorm. Probably a rescue for players who fell under the
--    ground, but that is a guess: nothing in the database or the scripts says so.
--
-- The NPCs, their spawn groups and their scripts stay, so the undo lines are enough to bring them back.
-- The file is safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zone lavastorm.

-- Before
SELECT id, spawngroupID, zone, x, y, z FROM spawn2 WHERE id IN (223218, 223223); -- 2 rows, both lavastorm

-- 1. The misplaced Najena exit
DELETE FROM spawn2 WHERE id = 223223 AND spawngroupID = 241593 AND zone = 'lavastorm';
SELECT ROW_COUNT() AS najena_teleporter; -- 1

-- 2. The teleporter to the druid ring
DELETE FROM spawn2 WHERE id = 223218 AND spawngroupID = 241591 AND zone = 'lavastorm';
SELECT ROW_COUNT() AS ring_teleporter; -- 1

-- After
SELECT id, spawngroupID, zone, x, y, z FROM spawn2 WHERE id IN (223218, 223223); -- no rows

-- To undo, the rows as they were:
-- INSERT INTO `spawn2` VALUES (223223,241593,'lavastorm',0,856.599976,-6.500000,3.800000,118.199997,50,0,0,1,0,1,0,-1,-1,NULL,NULL);
-- INSERT INTO `spawn2` VALUES (223218,241591,'lavastorm',0,460.000000,460.000000,-85.199997,0.000000,50,0,0,1,0,1,0,-1,-1,NULL,NULL);
